#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <dhooks>

enum Disposition_t 
{
	D_ER,		// Undefined - error
	D_HT,		// Hate
	D_FR,		// Fear
	D_LI,		// Like
	D_NU		// Neutral
};

DynamicHook hkBaseCombatCharacterIRelationType;
DynamicHook hkBaseColleagueDoCustomSpeechAI;
DynamicHook hkBaseEntityClassify;
DynamicHook hkBaseEntityUse;
DynamicHook hkBaseEntityThink;
DynamicHook hkBaseEntityIsPlayer;
DynamicHook hkPlayerAllyIsValidSpeechTarget;
//DynamicHook hkPlayerAllyPrescheduleThink;
//DynamicHook hkPlayerAllySelectIdleSpeech;

DynamicDetour hkPlayerAllyIsAllowedToSpeak;

bool g_bClassifyPlayerAsMarine = false;

public Plugin myinfo =
{
    name = "[HCAD] Evil BMRF",
    author = "MyGamepedia",
    description = "Colleague classes are now evil, because I'M NOT GORDON FREEMAN!",
    version = "1.1",
    url = ""
};

//from sourcecoop, quick way to load vtable hook
stock void LoadDHookVirtual(GameData pGameConfig, DynamicHook& pHandle, const char[] szFuncName)
{
	pHandle = DynamicHook.FromConf(pGameConfig, szFuncName);
	if (pHandle == null)
		SetFailState("Couldn't create hook %s", szFuncName);
}

stock void LoadDHookDetour(GameData pGameConfig, DynamicDetour& pHandle, const char[] szFuncName, DHookCallback pCallbackPre = null, DHookCallback pCallbackPost = null)
{
	pHandle = DynamicDetour.FromConf(pGameConfig, szFuncName);
	if (!pHandle)
		SetFailState("Couldn't create hook %s", szFuncName);
	if (pCallbackPre && !pHandle.Enable(Hook_Pre, pCallbackPre))
		SetFailState("Couldn't enable pre detour hook %s", szFuncName);
	if (pCallbackPost && !pHandle.Enable(Hook_Post, pCallbackPost))
		SetFailState("Couldn't enable post detour hook %s", szFuncName);
}

public void OnPluginStart()
{
    GameData pGameConfig = new GameData("xenbase.games");
    if (pGameConfig == null)
    {
        SetFailState("Cannot load xenbase.games.txt");
    }
	
	LoadDHookVirtual(pGameConfig, hkBaseColleagueDoCustomSpeechAI, "CAI_BaseColleague::DoCustomSpeechAI");
	LoadDHookVirtual(pGameConfig, hkBaseCombatCharacterIRelationType, "CBaseCombatCharacter::IRelationType");
	LoadDHookVirtual(pGameConfig, hkBaseEntityUse, "CBaseEntity::Use");
	LoadDHookVirtual(pGameConfig, hkBaseEntityClassify, "CBaseEntity::Classify");
	LoadDHookVirtual(pGameConfig, hkBaseEntityThink, "CBaseEntity::Think");
	LoadDHookVirtual(pGameConfig, hkBaseEntityIsPlayer, "CBaseEntity::IsPlayer");
	LoadDHookVirtual(pGameConfig, hkPlayerAllyIsValidSpeechTarget, "CAI_PlayerAlly::IsValidSpeechTarget");
	//LoadDHookVirtual(pGameConfig, hkPlayerAllyPrescheduleThink, "CAI_PlayerAlly::PrescheduleThink");
	//LoadDHookVirtual(pGameConfig, hkPlayerAllySelectIdleSpeech, "CAI_PlayerAlly::SelectIdleSpeech");
	
	LoadDHookDetour(pGameConfig, hkPlayerAllyIsAllowedToSpeak, "CAI_PlayerAlly::IsAllowedToSpeak", Hook_PlayerAllyIsAllowedToSpeak);
}

public void OnEntityCreated(int iEntIndex, const char[] szClassname)
{
	bool bSci = strncmp(szClassname, "npc_human_scientist", 19) == 0;
	bool bSec = strcmp(szClassname, "npc_human_security") == 0;
	if (bSci || bSec)
	{
		DHookEntity(hkBaseColleagueDoCustomSpeechAI, false, iEntIndex, _, Hook_BaseColleagueDoCustomSpeechAI);
		DHookEntity(hkBaseColleagueDoCustomSpeechAI, true, iEntIndex, _, Hook_BaseColleagueDoCustomSpeechAIPost);
		DHookEntity(hkBaseEntityUse, false, iEntIndex, _, Hook_BaseColleagueUse);
		DHookEntity(hkBaseEntityThink, false, iEntIndex, _, Hook_BaseColleagueThink);
		DHookEntity(hkBaseEntityThink, true, iEntIndex, _, Hook_BaseColleagueThinkPost);
		DHookEntity(hkPlayerAllyIsValidSpeechTarget, false, iEntIndex,  _, Hook_PlayerAllyIsValidSpeechTarget);
		//DHookEntity(hkPlayerAllyPrescheduleThink, false, iEntIndex,  _, Hook_PlayerAllyPrescheduleThink);
		//DHookEntity(hkPlayerAllyPrescheduleThink, true, iEntIndex,  _, Hook_PlayerAllyPrescheduleThinkPost);
		//DHookEntity(hkPlayerAllySelectIdleSpeech, false, iEntIndex,  _, Hook_PlayerAllySelectIdleSpeech);
		//DHookEntity(hkPlayerAllySelectIdleSpeech, true, iEntIndex,  _, Hook_PlayerAllySelectIdleSpeechPost);
		
		SDKHook(iEntIndex, SDKHook_OnTakeDamage, Hook_BaseColleagueOnTakeDamage);
		SDKHook(iEntIndex, SDKHook_OnTakeDamagePost, Hook_BaseColleagueOnTakeDamagePost);
	}
	
	if (bSci)
	{
		DHookEntity(hkBaseCombatCharacterIRelationType, false, iEntIndex, _, Hook_ScieIRelationType);
	}
	else if (bSec)
	{
		DHookEntity(hkBaseCombatCharacterIRelationType, false, iEntIndex, _, Hook_SecurityIRelationType);
	}
}

public void OnClientPutInServer(int iClient)
{
	DHookEntity(hkBaseEntityClassify, false, iClient, _, Hook_BasePlayerClassify);
	DHookEntity(hkBaseEntityIsPlayer, false, iClient, _, Hook_BasePlayerIsPlayer);
}

public MRESReturn Hook_PlayerAllyIsAllowedToSpeak(int _this, DHookReturn hReturn, DHookParam hParams)
{
    char szConcept[64];
    hParams.GetString(1, szConcept, sizeof(szConcept));
	
	/*bool bRespondingToPlayer = hParams.Get(2);

    PrintToServer(
        "[EvilBMRF] (%d) entity %d: IsAllowedToSpeak(%s)",
		bRespondingToPlayer,
        _this,
        szConcept
    );*/

    if (StrEqual(szConcept, "TLK_HELLO") ||
        //StrEqual(szConcept, "TLK_VITALIDLE") ||
        StrEqual(szConcept, "TLK_STARE") ||
		StrEqual(szConcept, "TLK_MORTAL") //||
        //StrEqual(szConcept, "TLK_IDLE")
		)
    {
        hReturn.Value = false;
        return MRES_Supercede;
    }

    return MRES_Ignored;
}

public MRESReturn Hook_PlayerAllyPrescheduleThink(int iEntIndex)
{
	g_bClassifyPlayerAsMarine = true;
	DispatchKeyValue(1, "classname", "npc_human_grunt");
	return MRES_Ignored;
}

public MRESReturn Hook_PlayerAllyPrescheduleThinkPost(int iEntIndex)
{
	g_bClassifyPlayerAsMarine = false;
	DispatchKeyValue(1, "classname", "player");
	return MRES_Ignored;
}

public MRESReturn Hook_PlayerAllySelectIdleSpeech(int iEntIndex)
{
	g_bClassifyPlayerAsMarine = true;
	DispatchKeyValue(1, "classname", "npc_human_grunt");
	return MRES_Ignored;
}

public MRESReturn Hook_PlayerAllySelectIdleSpeechPost(int iEntIndex)
{
	g_bClassifyPlayerAsMarine = false;
	DispatchKeyValue(1, "classname", "player");
	return MRES_Ignored;
}

public MRESReturn Hook_PlayerAllyIsValidSpeechTarget(int iEntIndex, DHookReturn hReturn, DHookParam hParams)
{
    int iTarget = hParams.Get(2);

    if (iTarget == 1)
    {
        hReturn.Value = false;
        return MRES_Supercede;
    }

    return MRES_Ignored;
}

public Action Hook_BaseColleagueOnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damagetype, int &weapon, float damageForceNPC[3], float damagePosition[3])
{
	int iHealth = GetEntProp(victim, Prop_Data, "m_iHealth");
	
	if (iHealth == 0 || attacker != 1)
		return Plugin_Continue;
		
	FireEntityOutput(victim, "OnDamagedByPlayer", attacker); //we do manual work to workaround not working code cuz we do hacks
		
	g_bClassifyPlayerAsMarine = true;
	return Plugin_Continue;
}

public Action Hook_BaseColleagueOnTakeDamagePost(int victim, int &attacker, int &inflictor, float &damage, int &damagetype, int &weapon, float damageForceNPC[3], float damagePosition[3])
{
	g_bClassifyPlayerAsMarine = false;
	return Plugin_Continue;
}

//just like with evil npcs
public MRESReturn Hook_BaseColleagueUse(int iEntIndex)
{
	return MRES_Supercede;
}

public MRESReturn Hook_BaseColleagueThink(int iEntIndex)
{
	g_bClassifyPlayerAsMarine = true;
	return MRES_Ignored;
}

public MRESReturn Hook_BaseColleagueThinkPost(int iEntIndex)
{
	g_bClassifyPlayerAsMarine = false;
	return MRES_Ignored;
}

public MRESReturn Hook_BaseColleagueDoCustomSpeechAI(int iEntIndex)
{
	DispatchKeyValue(1, "classname", "npc_human_grunt");
	return MRES_Ignored;
}

public MRESReturn Hook_BaseColleagueDoCustomSpeechAIPost(int iEntIndex)
{
	DispatchKeyValue(1, "classname", "player");
	return MRES_Ignored;
}

public MRESReturn Hook_BasePlayerClassify(int iEntIndex, DHookReturn hReturn)
{
	if (g_bClassifyPlayerAsMarine)
	{
		hReturn.Value = 8;
		return MRES_Supercede;
	}
	
	return MRES_Ignored;
}

public MRESReturn Hook_BasePlayerIsPlayer(int iEntIndex, DHookReturn hReturn)
{
	if (g_bClassifyPlayerAsMarine)
	{
		hReturn.Value = 0;
		return MRES_Supercede;
	}
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Keep team 2 guards neutral until map I/O changes their team.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SecurityIRelationType( int iEntIndex, DHookReturn hReturn, DHookParam hParams )
{
	int iTarget = hParams.Get( 1 );
	if ( iTarget < 1 || iTarget > MaxClients )
	{
		return MRES_Ignored;
	}

	// During Think the engine sees a marine, so its default can be hostile even on team 2.
	int iGuardTeam = GetEntProp( iEntIndex, Prop_Data, "m_iTeamNum" );
	hReturn.Value = ( iGuardTeam == 2 ) ? D_NU : D_HT;
	return MRES_Supercede;
}

public MRESReturn Hook_ScieIRelationType(int iEntIndex, DHookReturn hReturn, DHookParam hParams)
{
    int iTarget = hParams.Get(1);

    if (iTarget >= 1 && iTarget <= MaxClients) 
    {
		int iStupidHack = GetEntProp(iEntIndex, Prop_Data, "m_iTeamNum");
		
		if (iStupidHack != 2)
		{
			hReturn.Value = D_FR;
			return MRES_Supercede;
		}
    }

    return MRES_Ignored;
}