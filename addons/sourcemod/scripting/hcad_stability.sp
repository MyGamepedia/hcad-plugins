#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <dhooks>

DynamicHook khBaseCombatWeaponDeploy;

public Plugin myinfo =  
{  
    name        = "[HCAD] Crash fixes",  
    author      = "MyGamepedia",  
    description = "Random crash fixes.",  
    version     = "1.0.0",  
    url         = ""  
};

public void OnPluginStart()
{
    GameData g_hGameConf = LoadGameConfigFile("hcad_custom_gamedata");
    if (g_hGameConf == null)
	{
        SetFailState("Failed to load gamedata: hcad_custom_gamedata.txt");
		
		delete g_hGameConf;
	}

    int altfireOffset = GameConfGetOffset(g_hGameConf, "CBaseCombatWeapon::Deploy");
    if (altfireOffset == -1)
	{
        SetFailState("Failed to get offset for CBaseCombatWeapon::Deploy");
		delete g_hGameConf;
	}

    khBaseCombatWeaponDeploy = DHookCreate(altfireOffset, HookType_Entity, ReturnType_Bool, ThisPointer_CBaseEntity, Hook_CrossbowDeploy);
    if (khBaseCombatWeaponDeploy == null)
	{
        SetFailState("Failed to create DHooks hook for CBaseCombatWeapon::Deploy");
		delete g_hGameConf;
	}
	
	delete g_hGameConf;
}

public void OnEntityCreated(int entity, const char[] classname)
{
    if (StrEqual(classname, "weapon_crossbow"))
    {
        DHookEntity(khBaseCombatWeaponDeploy, false, entity);
    }
}

public MRESReturn Hook_CrossbowDeploy(int _this, DHookReturn hReturn)
{
	int owner = GetEntPropEnt(_this, Prop_Data, "m_hOwner");
	
	if (owner < 1 || owner > MaxClients || !IsPlayerAlive(owner))
	{
		hReturn.Value = 0;
		return MRES_Supercede;
	}
	
	int ivm = GetEntPropEnt(owner, Prop_Data, "m_hViewModel", 0);
		
	if (ivm < 0)
	{
		hReturn.Value = 0;
		return MRES_Supercede;
	}
		
    return MRES_Ignored;
}