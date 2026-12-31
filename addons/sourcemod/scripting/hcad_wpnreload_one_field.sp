#pragma newdecls required
#pragma semicolon 1

#include <sourcemod>
#include <sdkhooks>
#include <sdktools>
#include <sdktools_functions>
#include <dhooks>

ConVar skill;

DynamicHook hkBaseCombatFinishReload;

enum AmmoType_t
{
	AMMO_INVALID = 0,
	AMMO_9MM = 1,
	AMMO_357 = 2,
	AMMO_BOLTS = 3,
	AMMO_SHELLS = 4,
	AMMO_ENERGY = 5,
	AMMO_MP5NADE = 6,
	AMMO_ROCKETS = 7,
	AMMO_NADES = 8,
	AMMO_SATCHELS = 9,
	AMMO_TRIPMINES = 10,
	AMMO_HIVEGUN = 11,
	AMMO_SNARKS = 12,
	// non-equippable ammo types:
	AMMO_50CAL = 13,
	AMMO_SENTRY = 14,
	AMMO_SNIPERROUND = 15,
	AMMO_SNIPERPENETRATEDROUND = 16,
	//HCADR
	AMMO_M4 = 17
}

public Plugin myinfo = {
    name = "[HCAD] New Clip Reload",
    author = "MyGamepedia",
    description = "New reload machanics.",
    version = "1.1-single-field-test",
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
	LoadDHookVirtual(pGameConfig, hkBaseCombatFinishReload, "CBaseCombatWeapon::FinishReload");
	
	//Check if is valid 
	if (pGameConfig == null)
		SetFailState("Couldn't load one of the configs!!!");
	
	//free memory
	g_hGameConf.Close();
		
	//get skill var ref
	skill = FindConVar("skill");
}

public void OnEntityCreated(int iEntIndex, const char[] classname) 
{
	//hook one if these as they have clip ammo
	//as we don't handle entity restore here, we should
	//run logic on next frame when they are replace
    if (StrEqual(classname, "weapon_glock"))
    {
		SDKHook(iEntIndex, SDKHook_Reload, Hook_GlockReload);
		DHookEntity(hkBaseCombatFinishReload, true, iEntIndex, _, Hook_FinishReloadGlockPost);
    }
	else if (StrEqual(classname, "weapon_mp5"))
	{
		SDKHook(iEntIndex, SDKHook_Reload, Hook_Mp5Reload);
		DHookEntity(hkBaseCombatFinishReload, true, iEntIndex, _, Hook_FinishReloadMp5Post);
	}
	else if (StrEqual(classname, "weapon_357"))
	{
		SDKHook(iEntIndex, SDKHook_Reload, Hook_357Reload);
		DHookEntity(hkBaseCombatFinishReload, true, iEntIndex, _, Hook_FinishReload357Post);
	}
	else if (StrEqual(classname, "weapon_crossbow"))
	{
		SDKHook(iEntIndex, SDKHook_Reload, Hook_CrossbowReload);
		DHookEntity(hkBaseCombatFinishReload, true, iEntIndex, _, Hook_FinishReloadCrossbowPost);
	}
	else if (StrEqual(classname, "weapon_m4"))
	{
		SDKHook(iEntIndex, SDKHook_Reload, Hook_M4Reload);
		DHookEntity(hkBaseCombatFinishReload, true, iEntIndex, _, Hook_FinishReloadM4Post);
	}
	else if (StrEqual(classname, "weapon_eagle"))
	{
		SDKHook(iEntIndex, SDKHook_Reload, Hook_EagleReload);
		DHookEntity(hkBaseCombatFinishReload, true, iEntIndex, _, Hook_FinishReloadEaglePost);
	}
	else if (StrEqual(classname, "weapon_sec_glock"))
	{
		SDKHook(iEntIndex, SDKHook_Reload, Hook_SecGlockReload);
		DHookEntity(hkBaseCombatFinishReload, true, iEntIndex, _, Hook_FinishReloadSecGlockPost);
	}
}


public MRESReturn Hook_FinishReloadMp5Post(int iEntIndex, DHookParam hParams)
{
	UTIL_ChangeClipAmmo(iEntIndex, 45, AMMO_9MM, true);
	return MRES_Ignored;
}

public MRESReturn Hook_FinishReloadM4Post(int iEntIndex, DHookParam hParams)
{
	UTIL_ChangeClipAmmo(iEntIndex, 30, AMMO_M4, true);
	return MRES_Ignored;
}

public MRESReturn Hook_FinishReloadGlockPost(int iEntIndex, DHookParam hParams)
{
	UTIL_ChangeClipAmmo(iEntIndex, 15, AMMO_9MM, true);
	return MRES_Ignored;
}

public MRESReturn Hook_FinishReloadSecGlockPost(int iEntIndex, DHookParam hParams)
{
	UTIL_ChangeClipAmmo(iEntIndex, 17, AMMO_9MM, true);
	return MRES_Ignored;
}

public MRESReturn Hook_FinishReload357Post(int iEntIndex, DHookParam hParams)
{
	UTIL_ChangeClipAmmo(iEntIndex, 6, AMMO_357, false);
	return MRES_Ignored;
}

public MRESReturn Hook_FinishReloadEaglePost(int iEntIndex, DHookParam hParams)
{
	UTIL_ChangeClipAmmo(iEntIndex, 7, AMMO_357, true);
	return MRES_Ignored;
}

public MRESReturn Hook_FinishReloadCrossbowPost(int iEntIndex, DHookParam hParams)
{
	UTIL_ChangeClipAmmo(iEntIndex, 5, AMMO_BOLTS, true);
	return MRES_Ignored;
}

public void Hook_Mp5Reload(int iEntIndex, const int iMaxClip)
{
	UTIL_SaveOldClip(iEntIndex, 45);
}

public void Hook_M4Reload(int iEntIndex, const int iMaxClip)
{
	UTIL_SaveOldClip(iEntIndex, 30);
}

public void Hook_357Reload(int iEntIndex, const int iMaxClip)
{
	UTIL_SaveOldClip(iEntIndex, 6);
}

public void Hook_EagleReload(int iEntIndex, const int iMaxClip)
{
	UTIL_SaveOldClip(iEntIndex, 7);
}

public void Hook_GlockReload(int iEntIndex, const int iMaxClip)
{
	UTIL_SaveOldClip(iEntIndex, 15);
}

public void Hook_SecGlockReload(int iEntIndex, const int iMaxClip)
{
	UTIL_SaveOldClip(iEntIndex, 17);
}

public void Hook_CrossbowReload(int iEntIndex, const int iMaxClip)
{
	UTIL_SaveOldClip(iEntIndex, 5);
}

// Single-field experiment: ONLY m_flGravity stores reload state.
// 1.0 means "no captured reload" (matches the original plugin's idle value).
// During a reload, m_flGravity = float(oldClip) + 0.5.
// The .5 marker distinguishes oldClip == 1 from the idle 1.0 and also
// represents an empty clip (0.5) without introducing any second field.
// Once a real integer field is available, store oldClip directly and use
// -1 as its "no captured reload" sentinel instead.
static const float RELOAD_IDLE_GRAVITY = 1.0;
static const float RELOAD_CLIP_MARKER = 0.5;

public void UTIL_SaveOldClip(const int iEntIndex, const int iMaxClip1)
{
    int iClip = GetEntProp(iEntIndex, Prop_Send, "m_iClip1");
    int iMyOwner = GetEntPropEnt(iEntIndex, Prop_Send, "m_hOwner");

    // Same early-exit rule as in the original plugin.
    if (iClip >= iMaxClip1 + 1 || iMyOwner == -1)
    {
        SetEntPropFloat(iEntIndex, Prop_Data, "m_flGravity", RELOAD_IDLE_GRAVITY);
        return;
    }

    SetEntPropFloat(iEntIndex, Prop_Data, "m_flGravity", float(iClip) + RELOAD_CLIP_MARKER);
}

public void UTIL_ChangeClipAmmo(const int iEntIndex, const int iMaxWeaponClip, const AmmoType_t eAmmoType, bool bExtraAmmo)
{
    int iMyOwner = GetEntPropEnt(iEntIndex, Prop_Send, "m_hOwner");

    if (iMyOwner == -1)
        return;

    // Decode the only saved property. A whole value (normally 1.0) means
    // that SDKHook_Reload did not capture a valid reload.
    float fStoredClip = GetEntPropFloat(iEntIndex, Prop_Data, "m_flGravity");
    int iOldClip = RoundToFloor(fStoredClip);
    if (fStoredClip != float(iOldClip) + RELOAD_CLIP_MARKER)
        return;

    bool bHard = skill.IntValue == 3;
    bool bHadChamberedRound = iOldClip > 0;

    int iCurrentAmmo  = GetEntProp(iMyOwner, Prop_Send, "m_iAmmo", _, view_as<int>(eAmmoType));
    int iCurrentClip1 = GetEntProp(iEntIndex, Prop_Send, "m_iClip1");

    int iLoaded = (iCurrentClip1 > iOldClip) ? (iCurrentClip1 - iOldClip) : 0;

    // The old saved reserve-ammo value was always overwritten with this.
    int iSavedAmmoOwner = iCurrentAmmo + iLoaded;
    int iWasted = iLoaded;

    int iPrimaryAmmo;
    int iAmmoCount;

    if (bHard)
    {
        int iNewMagazineAmmo;

        if (iSavedAmmoOwner > iMaxWeaponClip)
            iNewMagazineAmmo = iMaxWeaponClip;
        else
            iNewMagazineAmmo = iSavedAmmoOwner;

        iPrimaryAmmo = iNewMagazineAmmo;

        if (bHadChamberedRound && bExtraAmmo)
            iPrimaryAmmo++;

        iAmmoCount = iSavedAmmoOwner - iNewMagazineAmmo;
    }
    else if (iWasted == iMaxWeaponClip + 1)
    {
        iPrimaryAmmo = iMaxWeaponClip;
        iAmmoCount = iCurrentAmmo + 1;
    }
    else if (iWasted <= iMaxWeaponClip && iWasted != 0)
    {
        iPrimaryAmmo = iCurrentClip1;
        iAmmoCount = iCurrentAmmo;
    }
    else
    {
        PrintToServer("The king under the cliff returned!");

        SetEntPropFloat(iEntIndex, Prop_Data, "m_flGravity", RELOAD_IDLE_GRAVITY);
        return;
    }

    SetEntProp(iMyOwner, Prop_Send, "m_iAmmo", iAmmoCount, _, view_as<int>(eAmmoType));
    SetEntProp(iEntIndex, Prop_Send, "m_iClip1", iPrimaryAmmo);

    SetEntPropFloat(iEntIndex, Prop_Data, "m_flGravity", RELOAD_IDLE_GRAVITY);
}
