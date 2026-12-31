#pragma newdecls required
#pragma semicolon 1

#include <sourcemod>
#include <sdkhooks>
#include <sdktools>
#include <sdktools_functions>
#include <dhooks>

DynamicHook hkBaseCombatItemPostFrame;
DynamicHook hkBaseCombatWeaponHolster;
DynamicHook hkBaseCombatWeaponDeploy;
DynamicHook hkBlackMesaBaseWeaponOnSprintEntered;
DynamicHook hkBlackMesaBaseWeaponOnSprintLeaved;
DynamicHook hkBaseCombatSecondaryAttack;

public Plugin myinfo = {
    name = "[HCAD] Charged By Radiation Gluon Gun",
    author = "MyGamepedia",
    description = "Endless ammo for gluon gun.",
    version = "1.0",
    url = ""
};

//from sourcecoop, quick way to load vtable hook
stock void LoadDHookVirtual(GameData pGameConfig, DynamicHook& pHandle, const char[] szFuncName)
{
	pHandle = DynamicHook.FromConf(pGameConfig, szFuncName);
	if (pHandle == null)
		SetFailState("Couldn't create hook %s", szFuncName);
}

public void OnPluginStart()
{
	//load config and check if is valid
    GameData g_hGameConf = LoadGameConfigFile("hcad_custom_gamedata");
    if (g_hGameConf == null)
        SetFailState("Failed to load gamedata: hcad_custom_gamedata.txt");
		
	//Load our main game config file
	GameData pGameConfig = LoadGameConfigFile("hcad_custom_gamedata");
	
	//load hook
	LoadDHookVirtual(pGameConfig, hkBaseCombatItemPostFrame, "CBaseCombatWeapon::ItemPostFrame");
	LoadDHookVirtual(pGameConfig, hkBaseCombatWeaponHolster, "CBaseCombatWeapon::Holster");
	LoadDHookVirtual(pGameConfig, hkBaseCombatWeaponDeploy, "CBaseCombatWeapon::Deploy");
	LoadDHookVirtual(pGameConfig, hkBlackMesaBaseWeaponOnSprintEntered, "CBlackMesaBaseWeapon::OnSprintEntered");
	LoadDHookVirtual(pGameConfig, hkBlackMesaBaseWeaponOnSprintLeaved, "CBlackMesaBaseWeapon::OnSprintLeaved");
	LoadDHookVirtual(pGameConfig, hkBaseCombatSecondaryAttack, "CBaseCombatWeapon::SecondaryAttack");
	
	//Check if is valid 
	if (pGameConfig == null)
		SetFailState("Couldn't load one of the configs!!!");
	
	//free memory
	g_hGameConf.Close();
}

//-----------------------------------------------------------------------------
// Purpose: Hook gluon.
//-----------------------------------------------------------------------------
public void OnEntityCreated(int iEntIndex, const char[] classname) 
{
	//hook gluon logic
    if (StrEqual(classname, "weapon_gluon"))
    {
		DHookEntity(hkBaseCombatItemPostFrame, false, iEntIndex, _, Hook_GluonItemPostFrame);
		DHookEntity(hkBaseCombatItemPostFrame, true, iEntIndex, _, Hook_GluonItemPostFramePost);
		DHookEntity(hkBaseCombatWeaponHolster, false, iEntIndex, _, Hook_GluonHolster);
		DHookEntity(hkBaseCombatWeaponDeploy, false, iEntIndex, _, Hook_GluonDeploy);
		DHookEntity(hkBaseCombatSecondaryAttack, false, iEntIndex, _, Hook_GluonSecondaryAttack);
		
		//their code is shit for whatever reason, i can't hook and cencel shouldsprint, so i just do this
		DHookEntity(hkBlackMesaBaseWeaponOnSprintEntered, false, iEntIndex, _, Hook_GluonOnSprintEntered);
		DHookEntity(hkBlackMesaBaseWeaponOnSprintLeaved, false, iEntIndex, _, Hook_GluonOnSprintLeaved);
    }
}

//-----------------------------------------------------------------------------
// Purpose: Hook player's pre think func.
//-----------------------------------------------------------------------------
public void OnClientPutInServer(int iClient)
{
	SDKHook(iClient, SDKHook_PreThinkPost, Hook_PlayerPreThinkPost);
}

//-----------------------------------------------------------------------------
// Purpose: No fire effects in zoom.
//-----------------------------------------------------------------------------
public void Hook_PlayerPreThinkPost(int iClient)
{
	if (!GetEntProp(iClient, Prop_Data, "m_bZooming")) //smh this can be true only in pre think player's func
	{
		return;
	}
	
	int iWeapon = GetEntPropEnt(iClient, Prop_Data, "m_hActiveWeapon");
	
	if (iWeapon == -1)
		return;
		
	char szClassname[64];
	GetEntityClassname(iWeapon, szClassname, sizeof(szClassname));
	
	if (strcmp(szClassname, "weapon_gluon") == 0)
	{
		int iFiringState = GetEntProp(iWeapon, Prop_Send, "m_iFiringState");
		
		if (iFiringState != 0)
		{
			SetEntProp(iWeapon, Prop_Send, "m_iFiringState", 0);
			StopSound(iClient, SNDCHAN_WEAPON, ")weapons/gluon/special1.wav"); //stop the snd loop
		}
	}	
}

//-----------------------------------------------------------------------------
// Purpose: Don't play anim when firing.
//-----------------------------------------------------------------------------
public MRESReturn Hook_GluonSecondaryAttack(int iEntIndex)
{
	if (GetEntProp(iEntIndex, Prop_Send, "m_iFiringState") > 0) //0 - no fire, 1 - preper, 2 - firing
	{
		return MRES_Supercede;
	}
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Don't play anim when firing.
//-----------------------------------------------------------------------------
public MRESReturn Hook_GluonOnSprintEntered(int iEntIndex)
{
	if (GetEntProp(iEntIndex, Prop_Send, "m_iFiringState") > 0)
	{
		return MRES_Supercede;
	}
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Don't play anim when firing.
//-----------------------------------------------------------------------------
public MRESReturn Hook_GluonOnSprintLeaved(int iEntIndex)
{
	if (GetEntProp(iEntIndex, Prop_Send, "m_iFiringState") > 0)
	{
		return MRES_Supercede;
	}
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: No fire effects underwater.
//-----------------------------------------------------------------------------
public MRESReturn Hook_GluonItemPostFrame(int iEntIndex)
{	
	int iPlayer = GetEntPropEnt(iEntIndex, Prop_Data, "m_hOwner");
	
	if (iPlayer < 1 || iPlayer > MaxClients)
		return MRES_Ignored;
		
	int iWaterLevel = GetEntProp(iPlayer, Prop_Data, "m_nWaterLevel");
	
	if (iWaterLevel != 3)
	{
		return MRES_Ignored;
	}
	
    int iButtons = GetEntProp(iPlayer, Prop_Data, "m_nButtons");

    if (!(iButtons & IN_ATTACK))
        return MRES_Ignored;

    SetEntProp(iPlayer, Prop_Data, "m_nButtons", iButtons & ~IN_ATTACK);
	
	SetEntProp(iEntIndex, Prop_Send, "m_iFiringState", 0);
	StopSound(iPlayer, SNDCHAN_WEAPON, ")weapons/gluon/special1.wav"); //stop the snd loop
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Set charged state (charged by radiation/uranium crystals).
//-----------------------------------------------------------------------------
public MRESReturn Hook_GluonItemPostFramePost(int iEntIndex)
{
	SetEntProp(iEntIndex, Prop_Send, "m_bIsChargedByRadiation", 1);
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Reset back to 0 so particles can appear again.
//-----------------------------------------------------------------------------
public MRESReturn Hook_GluonHolster(int iEntIndex)
{  
	SetEntProp(iEntIndex, Prop_Send, "m_bIsChargedByRadiation", 0);
    return MRES_Ignored;  
}

//-----------------------------------------------------------------------------
// Purpose: Reset back to 0 so particles can appear again.
//-----------------------------------------------------------------------------
public MRESReturn Hook_GluonDeploy(int iEntIndex)
{  
	SetEntProp(iEntIndex, Prop_Send, "m_bIsChargedByRadiation", 0);
    return MRES_Ignored;  
}