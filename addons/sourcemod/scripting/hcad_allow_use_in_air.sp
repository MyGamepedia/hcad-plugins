#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>

#define PLUGIN_VERSION "1.0.0"

ConVar g_AllowUseInAir;
ConVar g_EngineUseDampenAllow;

bool g_ApplyingPolicy;
bool g_OriginalUseDampenAllow;

public Plugin myinfo =
{
    name        = "[HCAD] Allow Use In Air",
    author      = "OpenAI",
    description = "Restores normal +USE handling while players are airborne.",
    version     = PLUGIN_VERSION,
    url         = ""
};

public void OnPluginStart()
{
    g_EngineUseDampenAllow = FindConVar("sv_speed_usedampen_allow");
    if (g_EngineUseDampenAllow == null)
    {
        SetFailState("Black Mesa ConVar sv_speed_usedampen_allow was not found");
        return;
    }

    g_OriginalUseDampenAllow = g_EngineUseDampenAllow.BoolValue;

    g_AllowUseInAir = CreateConVar(
        "sv_hcad_allow_use_in_air",
        "0",
        "Allow players to use +USE normally while airborne.",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        1.0
    );

    g_AllowUseInAir.AddChangeHook(OnPolicyConVarChanged);
    g_EngineUseDampenAllow.AddChangeHook(OnEngineConVarChanged);

    AutoExecConfig(true, "hcad_allow_use_in_air");
    ApplyUsePolicy();
}

public void OnConfigsExecuted()
{
    ApplyUsePolicy();
}

public void OnPluginEnd()
{
    if (g_EngineUseDampenAllow == null)
    {
        return;
    }

    g_ApplyingPolicy = true;
    g_EngineUseDampenAllow.BoolValue = g_OriginalUseDampenAllow;
    g_ApplyingPolicy = false;
}

public void OnPolicyConVarChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
    ApplyUsePolicy();
}

public void OnEngineConVarChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
    if (!g_ApplyingPolicy)
    {
        ApplyUsePolicy();
    }
}

void ApplyUsePolicy()
{
    if (g_AllowUseInAir == null || g_EngineUseDampenAllow == null)
    {
        return;
    }

    // CBlackMesaPlayer::PlayerUse() exits through the air-speed damping path
    // when this engine ConVar is true. Turning it off reaches normal +USE.
    bool enableEngineDampen = !g_AllowUseInAir.BoolValue;
    if (g_EngineUseDampenAllow.BoolValue == enableEngineDampen)
    {
        return;
    }

    g_ApplyingPolicy = true;
    g_EngineUseDampenAllow.BoolValue = enableEngineDampen;
    g_ApplyingPolicy = false;
}
