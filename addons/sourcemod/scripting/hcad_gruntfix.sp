#pragma newdecls required
#pragma semicolon 1

#include <sourcemod>
#include <sdkhooks>
#include <sdktools>
#include <sdktools_functions>
#include <dhooks>

enum EntityEffectFlags
{
	EF_BONEMERGE			= 0x001,	// Performs bone merge on client side
	EF_BRIGHTLIGHT 			= 0x002,	// DLIGHT centered at entity origin
	EF_DIMLIGHT 			= 0x004,	// player flashlight
	EF_NOINTERP				= 0x008,	// don't interpolate the next frame
	EF_NOSHADOW				= 0x010,	// Don't cast no shadow
	EF_NODRAW				= 0x020,	// don't draw entity
	EF_NORECEIVESHADOW		= 0x040,	// Don't receive no shadow
	EF_BONEMERGE_FASTCULL	= 0x080,	// For use with EF_BONEMERGE. If this is set, then it places this ent's origin at its
										// parent and uses the parent's bbox + the max extents of the aiment.
										// Otherwise, it sets up the parent's bones every frame to figure out where to place
										// the aiment, which is inefficient because it'll setup the parent's bones even if
										// the parent is not in the PVS.
	EF_ITEM_BLINK			= 0x100,	// blink an item so that the user notices it.
	EF_PARENT_ANIMATES		= 0x200,	// always assume that the parent entity is animating
}

enum CAI_BaseNPC_DesiredWeaponState_t
{
	DESIREDWEAPONSTATE_IGNORE = 0,
	DESIREDWEAPONSTATE_HOLSTERED,
	DESIREDWEAPONSTATE_HOLSTERED_DESTROYED, // Put the weapon away, then destroy it.
	DESIREDWEAPONSTATE_UNHOLSTERED,
	DESIREDWEAPONSTATE_CHANGING,
	DESIREDWEAPONSTATE_CHANGING_DESTROY,	// Destroy the weapon when this change is complete.
};

bool g_bChooseWeaponByKeyvalueCommander = false;
bool g_bChooseWeaponByKeyvalueGrenadier = false;
bool g_bChooseWeaponByKeyvalueMedic = false;

DynamicHook hkAIBaseMarineChooseWeapon;
DynamicHook hkAIBaseMarineIsCommander;
DynamicHook hkAIBaseMarineIsGrenadier;
DynamicHook hkAIBaseMarineIsMedic;

public Plugin myinfo = {
    name = "[HCAD] Grunt Fix",
    author = "MyGamepedia",
    description = "Marine's weapon fixes.",
    version = "1.0",
    url = ""
};

//-----------------------------------------------------------------------------
// Purpose: Copy from SourceCoop, used to hook virtual methods.
//-----------------------------------------------------------------------------
stock void LoadDHookVirtual(GameData gameConfig, DynamicHook &hook, const char[] functionName)
{
    hook = DynamicHook.FromConf(gameConfig, functionName);
    if (hook == null)
    {
        SetFailState("Couldn't create hook %s", functionName);
    }
}

public void OnPluginStart()
{
    GameData gameConfig = LoadGameConfigFile("xenbase.games");
    if (gameConfig == null)
    {
        SetFailState("Failed to load gamedata: xenbase.games.txt");
    }
	
	LoadDHookVirtual(gameConfig, hkAIBaseMarineChooseWeapon, "CAI_BaseMarine::ChooseWeapon");
	LoadDHookVirtual(gameConfig, hkAIBaseMarineIsCommander, "CAI_BaseMarine::IsCommander");
	LoadDHookVirtual(gameConfig, hkAIBaseMarineIsGrenadier, "CAI_BaseMarine::IsGrenadier");
	LoadDHookVirtual(gameConfig, hkAIBaseMarineIsMedic, "CAI_BaseMarine::IsMedic");
	
	//restore wpn
	HookEntityOutput("func_50cal", "OnLostController", Hook_BaseTank_OnLostController);
	HookEntityOutput("func_tank", "OnLostController", Hook_BaseTank_OnLostController);
	HookEntityOutput("func_tank_combine_cannon", "OnLostController", Hook_BaseTank_OnLostController);
	HookEntityOutput("func_tankairboatgun", "OnLostController", Hook_BaseTank_OnLostController);
	HookEntityOutput("func_tanklaser", "OnLostController", Hook_BaseTank_OnLostController);
	HookEntityOutput("func_tankmortar", "OnLostController", Hook_BaseTank_OnLostController);
	HookEntityOutput("func_tankphyscannister", "OnLostController", Hook_BaseTank_OnLostController);
	HookEntityOutput("func_tow", "OnLostController", Hook_BaseTank_OnLostController);
	HookEntityOutput("func_tow_mp", "OnLostController", Hook_BaseTank_OnLostController);
}

public void OnEntityCreated(int entity, const char[] classname)
{
    if (StrEqual(classname, "npc_human_commander") || StrEqual(classname, "npc_human_medic") || StrEqual(classname, "npc_human_grenadier"))
    {
		DHookEntity(hkAIBaseMarineIsGrenadier, false, entity, _, Hook_BaseMarineIsGrenadier);
		DHookEntity(hkAIBaseMarineIsMedic, false, entity, _, Hook_BaseMarineIsMedic);
		DHookEntity(hkAIBaseMarineIsCommander, false, entity, _, Hook_BaseMarineIsCommander);
		DHookEntity(hkAIBaseMarineChooseWeapon, false, entity, _, Hook_BaseMarineChooseWeapon);
		DHookEntity(hkAIBaseMarineChooseWeapon, true, entity, _, Hook_BaseMarineChooseWeaponPost);
		
		if (StrEqual(classname, "npc_human_medic"))
		{
			SDKHook(entity, SDKHook_SpawnPost, Hook_MedicSpawnPost);
		}
    }
}

public void Hook_MedicSpawnPost(int iEntIndex)
{
	char name[64];
	GetEntPropString(iEntIndex, Prop_Data, "m_iName", name, 64);
	
	if (StrEqual(name, "OAR_civilian_hgrunt1_spawn"))
	{
		SetEntProp(iEntIndex, Prop_Data, "m_iNumGrenades", 0);
	}
}

public MRESReturn Hook_BaseMarineIsCommander(int iEntIndex, DHookReturn hReturn)
{
	char name[64];
	GetEntPropString(iEntIndex, Prop_Data, "m_iName", name, 64);
	
	if (StrEqual(name, "OAR_civilian_hgrunt1_spawn"))
	{
		return MRES_Ignored;
	}
	
	if (!g_bChooseWeaponByKeyvalueCommander)
	{
		DHookSetReturn(hReturn, true);
	}
	else
	{
		DHookSetReturn(hReturn, false);
	}
	
    return MRES_Supercede;
}

public MRESReturn Hook_BaseMarineIsMedic(int iEntIndex, DHookReturn hReturn)
{	
	if (!g_bChooseWeaponByKeyvalueMedic)
	{
		DHookSetReturn(hReturn, true);
	}
	else
	{
		DHookSetReturn(hReturn, false);
	}
	
    return MRES_Supercede;
}

public MRESReturn Hook_BaseMarineIsGrenadier(int iEntIndex, DHookReturn hReturn)
{
	if (!g_bChooseWeaponByKeyvalueGrenadier)
	{
		DHookSetReturn(hReturn, true);
	}
	else
	{
		DHookSetReturn(hReturn, false);
	}
	
    return MRES_Supercede;
}

public MRESReturn Hook_BaseMarineChooseWeapon(int iEntIndex)
{	
	g_bChooseWeaponByKeyvalueCommander = true;
	g_bChooseWeaponByKeyvalueGrenadier = true;
	g_bChooseWeaponByKeyvalueMedic = true;
    return MRES_Ignored;
}

public MRESReturn Hook_BaseMarineChooseWeaponPost(int iEntIndex)
{
	g_bChooseWeaponByKeyvalueCommander = false;
	g_bChooseWeaponByKeyvalueGrenadier = false;
	g_bChooseWeaponByKeyvalueMedic = false;
    return MRES_Ignored;
}

public void Hook_BaseTank_OnLostController(const char[] szOutput, const int iCaller, const int iActivator, const float flDelay)
{
	int iController = GetEntPropEnt(iCaller, Prop_Data, "m_hController");  
  
	//no controller or controller is not an npc
    if (iController == -1)  
        return;  
		
    int iWeapon = GetEntPropEnt(iController, Prop_Send, "m_hActiveWeapon");  
  
	//we don't have a weapon
    if (iWeapon == -1)  
        return;

	SetEntProp(iController, Prop_Data, "m_iDesiredWeaponState", DESIREDWEAPONSTATE_IGNORE); //restores shooting ability
	
	//restores weapon visibility
	int iEffects = GetEntProp(iWeapon, Prop_Send, "m_fEffects");  
	iEffects &= ~view_as<int>(EF_NODRAW);
    SetEntProp(iWeapon, Prop_Send, "m_fEffects", iEffects);
}