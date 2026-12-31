#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <dhooks>

public Plugin myinfo =
{
    name        = "[HCAD] Landing Sound Fix",
    author      = "MyGamepedia (actually ChatGPT for 99%)",
    description = "Restores the surface landing sound for rough, non-damaging landings.",
    version     = "1.0.0",
    url         = ""
};

#define GAMEDATA_FILE "xenbase.games"

GameData g_GameData;

Address g_pGameMovement;

Handle g_hPlayJumpSound = null;

DynamicHook g_hCheckFalling = null;
DynamicHook g_hFlPlayerFallDamage = null;
DynamicHook g_hPlayStepSound = null;

int g_iGameRulesHookId = INVALID_HOOK_ID;
bool g_bPlayerHooked[MAXPLAYERS + 1];

// CGameMovement is a singleton and movement is processed synchronously.
bool g_bInsideCheckFalling;
bool g_bDamagingLanding;

public void OnPluginStart()
{
    g_GameData = new GameData(GAMEDATA_FILE);
    if (g_GameData == null)
    {
        SetFailState("Could not load gamedata file: %s.txt", GAMEDATA_FILE);
        return;
    }

    int iCheckFalling = GetRequiredOffset("CBlackMesaGameMovement::CheckFalling");
    int iPlayJumpSound = GetRequiredOffset("CBlackMesaGameMovement::PlayJumpSound");
    int iFlPlayerFallDamage = GetRequiredOffset("CGameRules::FlPlayerFallDamage");
    int iPlayStepSound = GetRequiredOffset("CBasePlayer::PlayStepSound");

    g_pGameMovement = GetGameMovementInterface();
    if (g_pGameMovement == Address_Null)
    {
        SetFailState("CreateInterface did not return GameMovement001");
        return;
    }

    g_hPlayJumpSound = PreparePlayJumpSoundCall(iPlayJumpSound);
    if (g_hPlayJumpSound == null)
    {
        SetFailState("Could not prepare CBlackMesaGameMovement::PlayJumpSound SDKCall");
        return;
    }

    // void CBlackMesaGameMovement::CheckFalling()
    g_hCheckFalling = new DynamicHook(
        iCheckFalling,
        HookType_Raw,
        ReturnType_Void,
        ThisPointer_Address
    );

    if (g_hCheckFalling == null
        || g_hCheckFalling.HookRaw(Hook_Pre, g_pGameMovement, Hook_CheckFallingPre) == INVALID_HOOK_ID
        || g_hCheckFalling.HookRaw(Hook_Post, g_pGameMovement, Hook_CheckFallingPost) == INVALID_HOOK_ID)
    {
        SetFailState("Could not hook CBlackMesaGameMovement::CheckFalling");
        return;
    }

    // float CGameRules::FlPlayerFallDamage(CBasePlayer *player)
    g_hFlPlayerFallDamage = new DynamicHook(
        iFlPlayerFallDamage,
        HookType_GameRules,
        ReturnType_Float,
        ThisPointer_Ignore
    );
    g_hFlPlayerFallDamage.AddParam(HookParamType_CBaseEntity);

    // void CBasePlayer::PlayStepSound(Vector&, surfacedata_t*, float, bool)
    g_hPlayStepSound = new DynamicHook(
        iPlayStepSound,
        HookType_Entity,
        ReturnType_Void,
        ThisPointer_CBaseEntity
    );
    g_hPlayStepSound.AddParam(HookParamType_VectorPtr);
    g_hPlayStepSound.AddParam(HookParamType_ObjectPtr);
    g_hPlayStepSound.AddParam(HookParamType_Float);
    g_hPlayStepSound.AddParam(HookParamType_Bool);

    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsClientInGame(client))
        {
            HookPlayer(client);
        }
    }

    // GameRules is recreated on every map. Hook it once the current frame finishes.
    RequestFrame(Frame_HookGameRules);
}

public void OnMapStart()
{
    g_iGameRulesHookId = INVALID_HOOK_ID;
    g_bInsideCheckFalling = false;
    g_bDamagingLanding = false;

    // Entity hooks are removed with the old player entities on a map change.
    for (int client = 1; client <= MaxClients; client++)
    {
        g_bPlayerHooked[client] = false;
    }

    RequestFrame(Frame_HookGameRules);
}

public void OnMapEnd()
{
    g_iGameRulesHookId = INVALID_HOOK_ID;
    g_bInsideCheckFalling = false;
    g_bDamagingLanding = false;

    for (int client = 1; client <= MaxClients; client++)
    {
        g_bPlayerHooked[client] = false;
    }
}

public void OnClientPutInServer(int client)
{
    HookPlayer(client);
}

public void OnClientDisconnect(int client)
{
    g_bPlayerHooked[client] = false;
}

void Frame_HookGameRules(any data)
{
    if (g_iGameRulesHookId != INVALID_HOOK_ID)
    {
        return;
    }

    g_iGameRulesHookId = g_hFlPlayerFallDamage.HookGamerules(
        Hook_Post,
        Hook_FlPlayerFallDamagePost
    );

    if (g_iGameRulesHookId == INVALID_HOOK_ID)
    {
        SetFailState("Could not hook CGameRules::FlPlayerFallDamage");
    }
}

void HookPlayer(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client) || g_bPlayerHooked[client])
    {
        return;
    }

    int hookId = g_hPlayStepSound.HookEntity(
        Hook_Pre,
        client,
        Hook_PlayStepSoundPre
    );

    if (hookId == INVALID_HOOK_ID)
    {
        LogError("Could not hook CBasePlayer::PlayStepSound for client %d", client);
        return;
    }

    g_bPlayerHooked[client] = true;
}

public MRESReturn Hook_CheckFallingPre(Address pThis)
{
    g_bInsideCheckFalling = true;
    g_bDamagingLanding = false;
    return MRES_Ignored;
}

public MRESReturn Hook_CheckFallingPost(Address pThis)
{
    g_bInsideCheckFalling = false;
    g_bDamagingLanding = false;
    return MRES_Ignored;
}

public MRESReturn Hook_FlPlayerFallDamagePost(DHookReturn hReturn, DHookParam hParams)
{
    if (g_bInsideCheckFalling)
    {
        // This virtual is called only after CheckFalling has exceeded
        // CalcMaxSafeFallSpeed(). Preserve the original rough/damage sound
        // only when the rules actually calculated positive fall damage.
        float damage = view_as<float>(hReturn.Value);
        g_bDamagingLanding = (damage > 0.0);
    }

    return MRES_Ignored;
}

public MRESReturn Hook_PlayStepSoundPre(int client, DHookParam hParams)
{
    if (!g_bInsideCheckFalling || g_bDamagingLanding)
    {
        return MRES_Ignored;
    }

    // In CBlackMesaGameMovement::CheckFalling(), every fall velocity at or
    // above 350 would have produced a clamped landing volume of exactly 1.0.
    // true selects the surface landing sound rather than the jump sound.
    SDKCall(g_hPlayJumpSound, g_pGameMovement, true, 1.0);

    // Suppress only the ordinary footstep emitted by PlayerRoughLandingEffects().
    return MRES_Supercede;
}

int GetRequiredOffset(const char[] name)
{
    int offset = g_GameData.GetOffset(name);
    if (offset == -1)
    {
        SetFailState("Missing vtable index in gamedata: %s", name);
        return -1;
    }

    return offset;
}

Address GetGameMovementInterface()
{
    StartPrepSDKCall(SDKCall_Static);

    if (!PrepSDKCall_SetSignature(
        SDKLibrary_Server,
        "@CreateInterface",
        0
    ))
    {
        SetFailState("Could not resolve exported CreateInterface symbol");
        return Address_Null;
    }

    PrepSDKCall_SetReturnInfo(
        SDKType_PlainOldData,
        SDKPass_Plain
    );

    PrepSDKCall_AddParameter(
        SDKType_String,
        SDKPass_Pointer
    );

    PrepSDKCall_AddParameter(
        SDKType_PlainOldData,
        SDKPass_Plain
    );

    Handle call = EndPrepSDKCall();

    if (call == null)
    {
        SetFailState("Could not prepare CreateInterface SDKCall");
        return Address_Null;
    }

    int rawResult = SDKCall(
        call,
        "GameMovement001",
        0
    );

    delete call;

    return view_as<Address>(rawResult);
}

Handle PreparePlayJumpSoundCall(int vtableIndex)
{
    StartPrepSDKCall(SDKCall_Raw);
    PrepSDKCall_SetVirtual(vtableIndex);
    PrepSDKCall_AddParameter(SDKType_Bool, SDKPass_Plain);
    PrepSDKCall_AddParameter(SDKType_Float, SDKPass_Plain);
    return EndPrepSDKCall();
}
