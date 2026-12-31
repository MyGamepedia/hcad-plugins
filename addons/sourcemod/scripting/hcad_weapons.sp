#pragma semicolon 1
#pragma newdecls required
#define CBASENPC_BLACKMESA

#include <sourcemod>
#include <sdkhooks>
#include <sdktools>
#include <dhooks>
#include <cbasenpc>
#include <cbasenpc/bms/cliententity>
#include <pickups_schema>

ConVar sk_m4_plr_dmg;
ConVar sk_m4_npc_dmg;
ConVar sk_m4_max;

ConVar sk_item_ammo_m4_pickup;
ConVar sk_item_weapon_spas12_pickup;
ConVar sk_item_weapon_m4_pickup;
ConVar sk_item_weapon_eagle_pickup;
ConVar sk_item_weapon_beretta_pickup;

ConVar sv_hcad_wrench_multiplier_limit;
ConVar sv_hcad_wrench_charge_time;
ConVar sv_hcad_wrench_recovery_time;
ConVar sv_hcad_wrench_release_delay;
ConVar sv_hcad_wrench_basic_attack_damage;
ConVar sv_hcad_wrench_basic_attack_force;
ConVar sv_hcad_wrench_basic_attack_range;
ConVar sv_hcad_wrench_anim_num_hit;
ConVar sv_hcad_wrench_anim_num_miss;
ConVar sv_hcad_wrench_hit_debris;

ConVar sv_hcad_knife_basic_attack_range;
ConVar sv_hcad_knife_basic_attack_damage;
ConVar sv_hcad_knife_basic_attack_damage_multiplier;

ConVar skill;
ConVar sv_hcad_game_hd;

CEntityFactory g_SpasFactory;
CEntityFactoryClient g_SpasClientFactory;
CEntityFactory g_WrenchFactory;
CEntityFactoryClient g_WrenchClientFactory;
CEntityFactory g_EagleFactory;
CEntityFactoryClient g_EagleClientFactory;
CEntityFactory g_MFourFactory;
CEntityFactoryClient g_MFourClientFactory;
CEntityFactory g_KnifeFactory;
CEntityFactoryClient g_KnifeClientFactory;
CEntityFactory g_SyringeScientistFactory;
CEntityFactoryClient g_SyringeScientistClientFactory;
CEntityFactory g_ItemAmmoMFourFactory;
CEntityFactoryClient g_ItemAmmoMFourClientFactory;
CEntityFactory g_ItemWeaponMFourFactory;
CEntityFactoryClient g_ItemWeaponMFourClientFactory;
CEntityFactory g_ItemWeaponBeretta;
CEntityFactoryClient g_ItemWeaponBerettaClientFactory;
CEntityFactory g_BerettaFactory;
CEntityFactoryClient g_BerettaClientFactory;
CEntityFactory g_ItemWeaponEagleFactory;
CEntityFactoryClient g_ItemWeaponEagleClientFactory;
CEntityFactory g_ItemWeaponWrenchFactory;
CEntityFactoryClient g_ItemWeaponWrenchClientFactory;
CEntityFactory g_ItemWeaponSpasFactory;
CEntityFactoryClient g_ItemWeaponSpasClientFactory;

DynamicHook hkBlackMesaBaseWeaponWeaponIdle;
DynamicHook hkBaseCombatWeaponItemPostFrame;
DynamicHook hkBaseCombatWeaponSendWeaponAnim;
DynamicHook hkBlackMesaBaseWeaponMeleeGetMeleeDamage;
DynamicHook hkBlackMesaBaseWeaponMeleeGetMeleeForce;
DynamicHook hkBaseCombatWeaponHolster;
DynamicHook hkBlackMesaBaseWeaponMeleeSwing;
DynamicHook hkBaseCombatFinishReload;
DynamicHook hkBaseCombatWeaponSecondaryAttack;
DynamicHook hkBaseCombatWeaponPrimaryAttack;
DynamicHook hkBaseCombatWeaponDeploy;
DynamicHook hkBlackMesaBaseWeaponOnSprintEntered;
DynamicHook hkBlackMesaBaseWeaponOnSprintLeaved;
DynamicHook hkBaseCombatWeaponReloadActivity;
DynamicHook hkBaseCombatWeaponFireRate;
DynamicHook hkBaseEntityUpdateOnRemove;
DynamicHook hkBaseEntityOnRestore;
DynamicHook hkBaseCombatWeaponItemBusyFrame;

// Eagle ballistics: scoped shared-parameter override on each engine side.
#define EAGLE_SERVER 0
#define EAGLE_CLIENT 1
#define EAGLE_PRIMARY_SPREAD_OFFSET 0x78C
DynamicDetour hkEagleBallistics[2];
Handle g_hEagleWeaponInfo[2];
ArrayList g_EagleSpreadFrames[2];
ConVar g_cvEagleSpreadPatch;
ConVar g_cvEagleSpreadDebug;
bool g_bEagleClientSide;
DynamicHook hkEagleClientFireRate;
DynamicHook hkEagleClientBulletSpread;
StringMap g_EagleInstalledClientHooks;

enum struct EagleSpreadFrame
{
    Address address;
    int saved[3];
}

enum struct EagleClientHooks
{
    int fireRate;
    int bulletSpread;
}

DynamicDetour hkImpactTrace;

bool g_bKnifeDecal = false;

#define WRENCH_CLASSNAME "weapon_wrench"

//Sequence indices in v_wrench.mdl.
#define SEQ_ATTACK3_MISS       9
#define SEQ_ATTACK3_HIT       10
#define SEQ_ATTACKBIG_HIT     11
#define SEQ_ATTACKBIG_LOOP    12
#define SEQ_ATTACKBIG_MISS    13
#define SEQ_ATTACKBIG_WIND    14

//Activities used by CBlackMesaBaseWeaponMelee::Swing(0).
#define ACT_VM_HITCENTER      190 // 0xBE
#define ACT_VM_MISSCENTER     196 // 0xC4

#define SWING_ATTACK_MODE_PRIMARY 0
#define ANIMATION_PARITY_MASK     7
#define ATTACK_BLOCK_STEP         0.10

enum eSwingMode
{
    SWING_NONE = 0,
    SWING_START,
    SWING_DOING,
    SWING_RELEASE_PENDING
};

#define WRENCH_TRACE_MASK 				0x0200400B
#define WRENCH_TRACE_MASK_WITH_DEBRIS 	0x0600400B

#define COLLISION_GROUP_DEBRIS          1
#define COLLISION_GROUP_INTERACTIVE_DEBRIS 3

static const float WRENCH_HULL_MINS[3] =
{
    -16.0,
    -16.0,
    -16.0
};

static const float WRENCH_HULL_MAXS[3] =
{
    16.0,
    16.0,
    16.0
};

#define EAGLE_RELOAD_ACT 0xB6
#define EAGLE_RELOAD_LONG_ACT 0x6F3
#define EAGLE_BEAM_MODEL "sprites/laserbeam_eagle.vmt"

#define EAGLE_LASER_TRACE_MASK   0x46004001
#define EAGLE_LASER_TRACE_RANGE  56755.84

Handle g_hSwing = null;
Handle g_hSendViewModelMatchingSequence  = null;
Handle g_hBaseAnimatingLookupAttachment = null;
Handle g_hBeamBeamCreate = null;
Handle g_hBeamEntsInit = null;
Handle g_hLaserDotCreate = null;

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

#define	BERETTA_FASTEST_REFIRE_TIME	0.1
#define SHOTGUN_MARKER       		42.0


public Plugin myinfo =
{
    name = "[HCAD] Weapons",
    author = "MyGamepedia",
    description = "New weapons in Black Mesa: Hazard Course After Disaster - Restored.",
    version = "1.0.0",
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

//-----------------------------------------------------------------------------
// Purpose: Copy from SourceCoop, used to prepar methods for SDK calls.
//-----------------------------------------------------------------------------
void InitSDKCalls(GameData config)
{
    char szSwing[] = "CBlackMesaBaseWeaponMelee::Swing";

    StartPrepSDKCall(SDKCall_Entity);
    if (!PrepSDKCall_SetFromConf(config, SDKConf_Virtual, szSwing))
    {
        SetFailState("Could not obtain gamedata offset %s", szSwing);
    }
	else
	{
		PrepSDKCall_AddParameter(SDKType_PlainOldData, SDKPass_Plain);
		if (!(g_hSwing = EndPrepSDKCall())) SetFailState("Could not prep SDK call %s", szSwing);
	}
	
	char szSendViewModelMatchingSequence[] = "CBaseViewModel::SendViewModelMatchingSequence";
	
	StartPrepSDKCall(SDKCall_Entity);
	if (!PrepSDKCall_SetFromConf(config, SDKConf_Virtual, szSendViewModelMatchingSequence))
    {
        SetFailState("Could not obtain gamedata offset %s", szSendViewModelMatchingSequence);
    }
	else
	{
		PrepSDKCall_AddParameter(SDKType_PlainOldData, SDKPass_Plain); 
		if (!(g_hSendViewModelMatchingSequence = EndPrepSDKCall())) SetFailState("Could not prep SDK call %s", szSendViewModelMatchingSequence);
	}
	
    StartPrepSDKCall(SDKCall_Entity);
    if (!PrepSDKCall_SetFromConf(config, SDKConf_Signature, "CBaseAnimating::LookupAttachment"))
        SetFailState("Missing CBaseAnimating::LookupAttachment signature");
    PrepSDKCall_AddParameter(SDKType_String, SDKPass_Pointer);
    PrepSDKCall_SetReturnInfo(SDKType_PlainOldData, SDKPass_Plain);
    g_hBaseAnimatingLookupAttachment = EndPrepSDKCall();
    if (g_hBaseAnimatingLookupAttachment == null)
        SetFailState("Failed to create CBaseAnimating::LookupAttachment SDKCall");
	
	StartPrepSDKCall(SDKCall_Static);
    if (!PrepSDKCall_SetFromConf(config, SDKConf_Signature, "CBeam::BeamCreate"))
        SetFailState("Missing CBeam::BeamCreate signature");
    PrepSDKCall_AddParameter(SDKType_String, SDKPass_Pointer);
    PrepSDKCall_AddParameter(SDKType_Float, SDKPass_Plain);
    PrepSDKCall_SetReturnInfo(SDKType_CBaseEntity, SDKPass_Pointer);
    g_hBeamBeamCreate = EndPrepSDKCall();
    if (g_hBeamBeamCreate == null)
        SetFailState("Failed to create CBeam::BeamCreate SDKCall");
		
    StartPrepSDKCall(SDKCall_Entity);
    if (!PrepSDKCall_SetFromConf(config, SDKConf_Signature, "CBeam::EntsInit"))
        SetFailState("Missing CBeam::EntsInit signature");
    PrepSDKCall_AddParameter(SDKType_CBaseEntity, SDKPass_Pointer);
    PrepSDKCall_AddParameter(SDKType_CBaseEntity, SDKPass_Pointer);
    g_hBeamEntsInit = EndPrepSDKCall();
    if (g_hBeamEntsInit == null)
        SetFailState("Failed to create CBeam::EntsInit SDKCall");
		
    StartPrepSDKCall(SDKCall_Static);
    if (!PrepSDKCall_SetFromConf(config, SDKConf_Signature, "CEnvLaserDot::Create"))
        SetFailState("Missing CEnvLaserDot::Create signature");
    PrepSDKCall_AddParameter(SDKType_Vector, SDKPass_ByRef);
    PrepSDKCall_AddParameter(SDKType_CBaseEntity, SDKPass_Pointer);
    PrepSDKCall_SetReturnInfo(SDKType_CBaseEntity, SDKPass_Pointer);
    g_hLaserDotCreate = EndPrepSDKCall();
    if (g_hLaserDotCreate == null)
        SetFailState("Failed to create CEnvLaserDot::Create SDKCall");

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
	//shared (client/server)
	sk_m4_plr_dmg = CreateConVar("sk_m4_plr_dmg", "14", "M4 bullet damage by player.");
	sk_m4_npc_dmg = CreateConVar("sk_m4_npc_dmg", "6", "M4 bullet damage by NPC.");
	sk_m4_max = CreateConVar("sk_m4_max", "120", "M4 bullet in inventory.");
	sk_item_ammo_m4_pickup = CreateConVar("sk_item_ammo_m4_pickup", "30", "The amount of ammo to give.");
	sk_item_weapon_spas12_pickup = CreateConVar("sk_item_weapon_spas12_pickup", "8", "The amount of ammo to give.");
	sk_item_weapon_m4_pickup = CreateConVar("sk_item_weapon_m4_pickup", "30", "The amount of ammo to give.");
	sk_item_weapon_eagle_pickup = CreateConVar("sk_item_weapon_eagle_pickup", "7", "The amount of ammo to give.");
	sk_item_weapon_beretta_pickup = CreateConVar("sk_item_weapon_beretta_pickup", "15", "The amount of ammo to give.");
	
    sv_hcad_wrench_multiplier_limit = CreateConVar("sv_hcad_wrench_multiplier_limit", "5.0",
												   "Maximum damage and force multiplier of the charged attack.",
												   FCVAR_NOTIFY, true, 1.0, true, 100.0);

    sv_hcad_wrench_charge_time = CreateConVar("sv_hcad_wrench_charge_time", "2.0",
											  "Seconds in attackbig_loop required to reach the multiplier limit.",
											  FCVAR_NOTIFY, true, 0.01, true, 30.0);

    sv_hcad_wrench_release_delay = CreateConVar("sv_hcad_wrench_release_delay", "0.25",
												"Seconds between releasing secondary attack and performing the charged swing.",
												FCVAR_NOTIFY, true, 0.0, true, 10.0);

    sv_hcad_wrench_recovery_time = CreateConVar("sv_hcad_wrench_recovery_time", "0.75",
												"Minimum delay after releasing the charged attack. Swing's own delay is preserved if longer.",
												FCVAR_NOTIFY, true, 0.0, true, 10.0);
	
	sv_hcad_wrench_basic_attack_damage = CreateConVar("sv_hcad_wrench_basic_attack_damage", "20.0",
													  "Basic attack damage value to multiply secondary attack by.",
													  FCVAR_NOTIFY, true, 0.0, true, 9999.0);
	
	sv_hcad_wrench_basic_attack_force = CreateConVar("sv_hcad_wrench_basic_attack_force", "13.0",
													 "Basic attack force value to multiply secondary attack by.",
													 FCVAR_NOTIFY, true, 0.0, true, 9999.0);
	
	sv_hcad_wrench_anim_num_hit = CreateConVar("sv_hcad_wrench_anim_num_hit", "11.0", "Number for hit animation index.",
											   FCVAR_NOTIFY, true, 0.0, true, 9999.0);
	
	sv_hcad_wrench_anim_num_miss = CreateConVar("sv_hcad_wrench_anim_num_miss", "13.0", "Number for miss animation index.",
												FCVAR_NOTIFY, true, 0.0, true, 9999.0);
	
	sv_hcad_wrench_basic_attack_range = CreateConVar("sv_hcad_wrench_basic_attack_range", "38.0", "Basic attack range value to use for trace.",
													 FCVAR_NOTIFY, true, 0.0, true, 9999.0);
	
	sv_hcad_wrench_hit_debris = CreateConVar("sv_hcad_wrench_hit_debris", "1", "Make wrench able hit debris.", 
											 FCVAR_NOTIFY, true, 0.0, true, 1.0);
											 
	sv_hcad_knife_basic_attack_range = CreateConVar("sv_hcad_knife_basic_attack_range", "38.0", "Basic attack range value to use for trace.",
													 FCVAR_NOTIFY, true, 0.0, true, 9999.0);
													 
	sv_hcad_knife_basic_attack_damage = CreateConVar("sv_hcad_knife_basic_attack_damage", "5.0",
													  "Basic attack damage value to enemies with no armor.",
													  FCVAR_NOTIFY, true, 0.0, true, 9999.0);
													  
	sv_hcad_knife_basic_attack_damage_multiplier = CreateConVar("sv_hcad_knife_basic_attack_damage_multiplier", "2.54",
													  "Basic attack damage value to enemies with no armor.",
													  FCVAR_NOTIFY, true, 0.0, true, 9999.0);
	
	//new ammo type name
	BindAmmoType("m4", 2, 5, "sk_m4_plr_dmg", "sk_m4_npc_dmg", "sk_m4_max", BULLET_IMPULSE(400, 1425), 0);

	//new weapon classname in ''classname to id and vice versa'' system + certain settings
	BindWeaponToClassname("weapon_eagle", PS_WEAPON_ICON|PS_WEAPON_RELOADPOINT|PS_WEAPON_IMPULSEGIVE);
	
	BindWeaponToClassname("weapon_wrench", PS_WEAPON_ICON|PS_WEAPON_IMPULSEGIVE);
	BindWeaponToClassname("weapon_spas12", PS_WEAPON_ICON|PS_WEAPON_IMPULSEGIVE|PS_WEAPON_SHOTGUN);
	BindWeaponToClassname("weapon_m4", PS_WEAPON_ICON|PS_WEAPON_RELOADPOINT|PS_WEAPON_IMPULSEGIVE);
	BindWeaponToClassname("weapon_beretta", PS_WEAPON_ICON|PS_WEAPON_GLOCK|PS_WEAPON_RELOADPOINT|PS_WEAPON_IMPULSEGIVE);
	BindWeaponToClassname("weapon_cubemap", PS_WEAPON_ICON|PS_WEAPON_IMPULSEGIVE);
	BindWeaponToClassname("weapon_knife", PS_WEAPON_ICON|PS_WEAPON_IMPULSEGIVE);
	
	//classname, ammo type to give, convar to take ammo count from
	BindPickupAmmoToClassname("item_ammo_m4", "m4", "sk_item_ammo_m4_pickup");
	
	//classname, flags
	BindItemToClassname("item_syringe_scientist", PS_ITEM_ICON|PS_ITEM_HEALTHKIT);
	
	//classname, weapon to give, ammo to give, convar for ammo count, ammo stuff is optional (usefual for melee weapons)
	BindPickupWeaponToClassname("item_weapon_wrench", "weapon_wrench", "", "");
	
	BindPickupWeaponToClassname("item_weapon_spas12", "weapon_spas12", "buckshot", "sk_item_weapon_spas12_pickup");
	BindPickupWeaponToClassname("item_weapon_m4", "weapon_m4", "m4", "sk_item_weapon_m4_pickup");
	BindPickupWeaponToClassname("item_weapon_eagle", "weapon_eagle", "357", "sk_item_weapon_eagle_pickup");
	BindPickupWeaponToClassname("item_weapon_beretta", "weapon_beretta", "9mm", "sk_item_weapon_beretta_pickup");

	//server
	
    GameData gameConfig = LoadGameConfigFile("xenbase.games");
    if (gameConfig == null)
    {
        SetFailState("Failed to load gamedata: xenbase.games.txt");
    }
	
    g_cvEagleSpreadPatch = CreateConVar("sm_eagle_spread_patch", "1",
        "Enable Eagle spread override for bullets and the local crosshair.", 0, true, 0.0, true, 1.0);
    g_cvEagleSpreadDebug = CreateConVar("sm_eagle_spread_debug", "0",
        "Log Eagle spread overrides and restoration (0=server, 1=local client).", 0, true, 0.0, true, 1.0);
    InitEagleBallistics(gameConfig);
    InitSDKCalls(gameConfig);

    LoadDHookVirtual(gameConfig, hkBlackMesaBaseWeaponWeaponIdle,"CBlackMesaBaseWeapon::WeaponIdle");
    LoadDHookVirtual(gameConfig, hkBaseCombatWeaponItemPostFrame, "CBlackMesaBaseWeaponMelee::ItemPostFrame");
    LoadDHookVirtual(gameConfig, hkBaseCombatWeaponSendWeaponAnim, "CBaseCombatWeapon::SendWeaponAnim");
    LoadDHookVirtual(gameConfig, hkBlackMesaBaseWeaponMeleeGetMeleeDamage, "CBlackMesaBaseWeaponMelee::GetMeleeDamage");
    LoadDHookVirtual(gameConfig, hkBlackMesaBaseWeaponMeleeGetMeleeForce, "CBlackMesaBaseWeaponMelee::GetMeleeForce");
	LoadDHookVirtual(gameConfig, hkBaseCombatWeaponHolster, "CBaseCombatWeapon::Holster");
	LoadDHookVirtual(gameConfig, hkBlackMesaBaseWeaponMeleeSwing, "CBlackMesaBaseWeaponMelee::Swing");
	LoadDHookVirtual(gameConfig, hkBaseCombatFinishReload, "CBaseCombatWeapon::FinishReload");
	LoadDHookVirtual(gameConfig, hkBaseCombatWeaponSecondaryAttack, "CBaseCombatWeapon::SecondaryAttack");
	LoadDHookVirtual(gameConfig, hkBaseCombatWeaponPrimaryAttack, "CBaseCombatWeapon::PrimaryAttack");
	LoadDHookVirtual(gameConfig, hkBaseCombatWeaponDeploy, "CBaseCombatWeapon::Deploy");
	LoadDHookVirtual(gameConfig, hkBlackMesaBaseWeaponOnSprintEntered, "CBlackMesaBaseWeapon::OnSprintEntered");
	LoadDHookVirtual(gameConfig, hkBlackMesaBaseWeaponOnSprintLeaved, "CBlackMesaBaseWeapon::OnSprintLeaved");
	LoadDHookVirtual(gameConfig, hkBaseCombatWeaponReloadActivity, "CBaseCombatWeapon::GetReloadActivity");
    LoadDHookVirtual(gameConfig, hkBaseCombatWeaponFireRate, "CBlackMesaBaseWeapon::GetFireRate");
	LoadDHookVirtual(gameConfig, hkBaseEntityUpdateOnRemove, "CBaseEntity::UpdateOnRemove");
    LoadDHookVirtual(gameConfig, hkBaseEntityOnRestore, "CBaseEntity::OnRestore");
	LoadDHookVirtual(gameConfig, hkBaseCombatWeaponItemBusyFrame, "CBaseCombatWeapon::ItemBusyFrame");
	
	LoadDHookDetour(gameConfig, hkImpactTrace, "UTIL_ImpactTrace", Hook_ImpactTrace);
	
	delete gameConfig;
	
	//get convar ref from memory
	skill = FindConVar("skill");
	sv_hcad_game_hd = FindConVar("sv_hcad_game_hd");
	
	//existing weapon_357, weapon_glock, weapon_mp5, weapon_crossbow
	//added m_iPreservedAmmo
	CEntityFactory magnum = new CEntityFactory("weapon_357", Hook_357_PreservedReloadConstructor);
    magnum.DeriveFromClass("weapon_357");
    magnum.BeginDataMapDesc("CWeapon_357PreservedReload");
    magnum.DefineIntField("m_iPreservedAmmo", 1);
    magnum.EndDataMapDesc();
    magnum.Install();
	
	CEntityFactory glock = new CEntityFactory("weapon_glock", Hook_Glock_PreservedReloadConstructor);
    glock.DeriveFromClass("weapon_glock");
    glock.BeginDataMapDesc("CWeapon_GlockPreservedReload");
    glock.DefineIntField("m_iPreservedAmmo", 1);
    glock.EndDataMapDesc();
    glock.Install();
	
	CEntityFactory mpfive = new CEntityFactory("weapon_mp5", Hook_Mp5_PreservedReloadConstructor);
    mpfive.DeriveFromClass("weapon_mp5");
    mpfive.BeginDataMapDesc("CWeapon_Mp5PreservedReload");
    mpfive.DefineIntField("m_iPreservedAmmo", 1);
    mpfive.EndDataMapDesc();
    mpfive.Install();
	
	CEntityFactory crossbow = new CEntityFactory("weapon_crossbow", Hook_Crossbow_PreservedReloadConstructor);
    crossbow.DeriveFromClass("weapon_crossbow");
    crossbow.BeginDataMapDesc("CWeapon_CrossbowPreservedReload");
    crossbow.DefineIntField("m_iPreservedAmmo", 1);
    crossbow.EndDataMapDesc();
    crossbow.Install();
	
	CEntityFactory shotgun = new CEntityFactory("weapon_shotgun", Hook_ShotgunConstructor);
    shotgun.DeriveFromClass("weapon_shotgun");
	shotgun.BeginDataMapDesc("CWeapon_ShotgunLastButton");
	shotgun.DefineIntField("m_iLastFiredButton", 1);
    shotgun.EndDataMapDesc();
	shotgun.Install();
	
	CEntityFactory gluon = new CEntityFactory("weapon_gluon", Hook_GluonConstructor);
    gluon.DeriveFromClass("weapon_gluon");
    gluon.Install();
	
	//weapon_eagle
	
	g_EagleFactory = new CEntityFactory("weapon_eagle", Hook_Eagle_Constructor); //new classname our factory bind to on server
	
	//classname we want to derive from
	g_EagleFactory.DeriveFromClass("weapon_357");
	
	//new network class type, new DataTable name to sent data from, existing network class to derive from
	g_EagleFactory.DefineServerClass("CWeapon_Eagle", "DT_Weapon_Eagle", "CWeapon_357");
	
	//new datamap name we store things in for save restore
    g_EagleFactory.BeginDataMapDesc("CWeapon_Eagle");
	
	//new saved field type name, num of elements (for arrays), keyvalue name or NULL_STRING for no kv, is sent to client
	g_EagleFactory
	.DefineBoolField("m_bLaserOn", 1, NULL_STRING, true)		//bool type
	.DefineBoolField("m_bHolstered", 1, NULL_STRING, true)
	//.DefineBoolField("m_bSprintActive", 1, NULL_STRING, true)		
	.DefineEntityField("m_hLaserDot", 1, true)					//entity handle type
	.DefineEntityField("m_hLaserBeam", 1, true)
	.DefineIntField("m_iWeaponID", 1, NULL_STRING, true)		//int type, this one is for pickups_schema to store new wpn id
	.DefineFloatField("m_flNextLaserDotToggle", 1, NULL_STRING, true)
	.EndDataMapDesc();
	
	//add new factory/entity classname
	g_EagleFactory.Install();

	//weapon_wrench

	g_WrenchFactory = new CEntityFactory("weapon_wrench", Hook_Wrench_Constructor); 
	g_WrenchFactory.DeriveFromClass("weapon_crowbar"); 
	g_WrenchFactory.DefineServerClass("CWeapon_Wrench", "DT_Weapon_Wrench", "CWeapon_Crowbar"); 
    g_WrenchFactory.BeginDataMapDesc("CWeapon_Wrench");
	g_WrenchFactory
	.DefineIntField("m_iWeaponID", 1, NULL_STRING, true)
	.DefineIntField("m_iWrenchSwingMode", 1, NULL_STRING, true)
	.DefineFloatField("m_flWrenchChargeStart", 1, NULL_STRING, true)
	.DefineFloatField("m_flWrenchChargeEnd", 1, NULL_STRING, true)
	.DefineBoolField("m_bWrenchChargedSwing", 1, NULL_STRING, true)
	.EndDataMapDesc();
	g_WrenchFactory.Install(); 
	
	//orig bm spas 12, M500 still replaces orig shotguns for legacy reasons
	
	g_SpasFactory = new CEntityFactory("weapon_spas12", Hook_Spas_Constructor);
	g_SpasFactory.DeriveFromClass("weapon_shotgun");
	g_SpasFactory.DefineServerClass("CWeapon_Spas12", "DT_Weapon_Spas12", "CWeapon_Shotgun");
    g_SpasFactory.BeginDataMapDesc("CWeapon_Spas12");
	g_SpasFactory
	.DefineIntField("m_iWeaponID", 1, NULL_STRING, true)
	.EndDataMapDesc();
	
	g_SpasFactory.Install();
	
	//weapon_m4
	
	g_MFourFactory = new CEntityFactory("weapon_m4", Hook_M4_Constructor); 
	g_MFourFactory.DeriveFromClass("weapon_mp5");
	g_MFourFactory.DefineServerClass("CWeapon_M4", "DT_Weapon_M4", "CWeapon_Mp5");
    g_MFourFactory.BeginDataMapDesc("CWeapon_M4");
	g_MFourFactory
	.DefineIntField("m_iWeaponID", 1, NULL_STRING, true)
	.EndDataMapDesc();
	g_MFourFactory.Install();
	
	//weapon_knife
	g_KnifeFactory = new CEntityFactory("weapon_knife", Hook_WeaponKnife_Constructor); 
	g_KnifeFactory.DeriveFromClass("weapon_crowbar"); 
	g_KnifeFactory.DefineServerClass("CWeapon_Knife", "DT_Weapon_Knife", "CWeapon_Crowbar"); 
    g_KnifeFactory.BeginDataMapDesc("CWeapon_Knife");
	g_KnifeFactory
	.DefineIntField("m_iWeaponID", 1, NULL_STRING, true)
	.EndDataMapDesc();
	g_KnifeFactory.Install(); 
	
	//item_syringe_scientist
	g_SyringeScientistFactory = new CEntityFactory("item_syringe_scientist", ItemSyringeScientist_Constructor); 
	g_SyringeScientistFactory.DeriveFromClass("item_syringe"); 
	g_SyringeScientistFactory.DefineServerClass("CItem_SyringeScientist", "DT_Item_SyringeScientist", "CBasePickup"); 
    g_SyringeScientistFactory.BeginDataMapDesc("CItem_SyringeScientist");
	g_SyringeScientistFactory
	.DefineIntField("m_iItemID", 1, NULL_STRING, true)
	.EndDataMapDesc();
	g_SyringeScientistFactory.Install(); 
	
	HookEntityOutput("item_syringe_scientist", "OnPlayerPickup", Hook_SyringeScientist_OnPlayerPickup);
	
	//weapon_beretta
	g_BerettaFactory = new CEntityFactory("weapon_beretta", Hook_Beretta_Constructor); 
	g_BerettaFactory.DeriveFromClass("weapon_glock"); 
	g_BerettaFactory.DefineServerClass("CWeapon_Beretta", "DT_Weapon_Beretta", "CWeapon_Glock"); 
    g_BerettaFactory.BeginDataMapDesc("CWeapon_Beretta");
	g_BerettaFactory
	.DefineIntField("m_iWeaponID", 1, NULL_STRING, true)
	.DefineFloatField("m_flSoonestAttack", 1, NULL_STRING, true)
	.EndDataMapDesc();
	g_BerettaFactory.Install(); 
	
	//weapon_cubemap
	CEntityFactory cubemap = new CEntityFactory("weapon_cubemap"); 
	cubemap.DeriveFromClass("weapon_hivehand"); 
	cubemap.DefineServerClass("CWeapon_Cubemap", "DT_Weapon_Cubemap", "CWeapon_Hivehand"); 
    cubemap.BeginDataMapDesc("CWeapon_Cubemap");
	cubemap
	.DefineIntField("m_iWeaponID", 1, NULL_STRING, true)
	.EndDataMapDesc();
	cubemap.Install();
	
	//weapon_crowbar
	CEntityFactory crowbar = new CEntityFactory("weapon_crowbar", Hook_Crowbar_Constructor); 
	crowbar.DeriveFromClass("weapon_crowbar");
	crowbar.Install();
	
	//item_ammo_m4
	
	g_ItemAmmoMFourFactory = new CEntityFactory("item_ammo_m4"); 
	g_ItemAmmoMFourFactory.DeriveFromClass("item_ammo_glock"); 									//it only needs to be a CAmmoPickup class, classname doesn't matter otherwise
	
	g_ItemAmmoMFourFactory.DefineServerClass("CItem_AmmoM4", "DT_Item_AmmoM4", "CBasePickup"); 
    g_ItemAmmoMFourFactory.BeginDataMapDesc("CItem_AmmoM4");
	g_ItemAmmoMFourFactory
	.DefineIntField("m_iItemID", 1, NULL_STRING, true)
	.DefineIntField("m_iAmmoID", 1, NULL_STRING, true)
	.EndDataMapDesc();
	g_ItemAmmoMFourFactory.Install(); 
	
	//item_weapon_wrench
	g_ItemWeaponWrenchFactory = new CEntityFactory("item_weapon_wrench"); 
	g_ItemWeaponWrenchFactory.DeriveFromClass("item_weapon_glock"); 						//it only needs to be a CWeaponPickup class, classname doesn't matter otherwise
	
	g_ItemWeaponWrenchFactory.DefineServerClass("CItem_WeaponWrench", "DT_Item_WeaponWrench", "CBasePickup"); 
    g_ItemWeaponWrenchFactory.BeginDataMapDesc("CItem_WeaponWrench");
	g_ItemWeaponWrenchFactory
	.DefineIntField("m_iItemID", 1, NULL_STRING, true)
	.DefineIntField("m_iWeaponID", 1, NULL_STRING, true)
	.DefineIntField("m_iAmmoID", 1, NULL_STRING, true)
	.EndDataMapDesc();
	g_ItemWeaponWrenchFactory.Install(); 
	
	//item_weapon_eagle
	g_ItemWeaponEagleFactory = new CEntityFactory("item_weapon_eagle"); 
	g_ItemWeaponEagleFactory.DeriveFromClass("item_weapon_glock"); 
	g_ItemWeaponEagleFactory.DefineServerClass("CItem_WeaponEagle", "DT_Item_WeaponEagle", "CBasePickup"); 
    g_ItemWeaponEagleFactory.BeginDataMapDesc("CItem_WeaponEagle");
	g_ItemWeaponEagleFactory
	.DefineIntField("m_iItemID", 1, NULL_STRING, true)
	.DefineIntField("m_iWeaponID", 1, NULL_STRING, true)
	.DefineIntField("m_iAmmoID", 1, NULL_STRING, true)
	.EndDataMapDesc();
	g_ItemWeaponEagleFactory.Install(); 
	
	//item_weapon_m4
	g_ItemWeaponMFourFactory = new CEntityFactory("item_weapon_m4"); 
	g_ItemWeaponMFourFactory.DeriveFromClass("item_weapon_glock"); 
	g_ItemWeaponMFourFactory.DefineServerClass("CItem_WeaponM4", "DT_Item_WeaponM4", "CBasePickup"); 
    g_ItemWeaponMFourFactory.BeginDataMapDesc("CItem_WeaponM4");
	g_ItemWeaponMFourFactory
	.DefineIntField("m_iItemID", 1, NULL_STRING, true)
	.DefineIntField("m_iWeaponID", 1, NULL_STRING, true)
	.DefineIntField("m_iAmmoID", 1, NULL_STRING, true)
	.EndDataMapDesc();
	g_ItemWeaponMFourFactory.Install(); 
	
	//item_weapon_beretta
	g_ItemWeaponBeretta = new CEntityFactory("item_weapon_beretta"); 
	g_ItemWeaponBeretta.DeriveFromClass("item_weapon_glock"); 
	g_ItemWeaponBeretta.DefineServerClass("CItem_WeaponBeretta", "DT_Item_WeaponBeretta", "CBasePickup"); 
    g_ItemWeaponBeretta.BeginDataMapDesc("CItem_WeaponBeretta");
	g_ItemWeaponBeretta
	.DefineIntField("m_iItemID", 1, NULL_STRING, true)
	.DefineIntField("m_iWeaponID", 1, NULL_STRING, true)
	.DefineIntField("m_iAmmoID", 1, NULL_STRING, true)
	.EndDataMapDesc();
	g_ItemWeaponBeretta.Install();
	
	//item_weapon_spas12
	g_ItemWeaponSpasFactory = new CEntityFactory("item_weapon_spas12"); 
	g_ItemWeaponSpasFactory.DeriveFromClass("item_weapon_glock"); 
	g_ItemWeaponSpasFactory.DefineServerClass("CItem_WeaponSpas12", "DT_Item_WeaponSpas12", "CBasePickup"); 
    g_ItemWeaponSpasFactory.BeginDataMapDesc("CItem_WeaponSpas12");
	g_ItemWeaponSpasFactory
	.DefineIntField("m_iItemID", 1, NULL_STRING, true)
	.DefineIntField("m_iWeaponID", 1, NULL_STRING, true)
	.DefineIntField("m_iAmmoID", 1, NULL_STRING, true)
	.EndDataMapDesc();
	g_ItemWeaponSpasFactory.Install();
	
	//don't try to init client things on a dedicated server
	if (IsDedicatedServer())
		return;
	
	//client

	//weapon_eagle
		
	//new classname our factory bind to on client
	g_EagleClientFactory = new CEntityFactoryClient("weapon_eagle", Hook_EagleClientConstructor);
		
	//new network class type, new DataTable name to get data from, existing network class to derive from
	g_EagleClientFactory.DefineClientClass("CWeapon_Eagle", "DT_Weapon_Eagle", "CWeapon_357");
		
	//class type to derive from, ents on client don't have normal classnames normally
	g_EagleClientFactory.DeriveFromNetworkClass("CWeapon_357");
	
	//add new factory/entity classname on client	
	g_EagleClientFactory.Install(); 
		
	//weapon_wrench	
	
	InstallBasicClientFactory(g_WrenchClientFactory, "weapon_wrench", "CWeapon_Wrench", "DT_Weapon_Wrench", "CWeapon_Crowbar");

	//weapon_spas12, orig bm spas 12, M500 still replaces orig shotguns for legacy reasons
	
	InstallBasicClientFactory(g_SpasClientFactory, "weapon_spas12", "CWeapon_Spas12", "DT_Weapon_Spas12", "CWeapon_Shotgun");
	
	//weapon_m4

	InstallBasicClientFactory(g_MFourClientFactory, "weapon_m4", "CWeapon_M4", "DT_Weapon_M4", "CWeapon_Mp5");
	
	//weapon_knife
	
	InstallBasicClientFactory(g_KnifeClientFactory, "weapon_knife", "CWeapon_Knife", "DT_Weapon_Knife", "CWeapon_Crowbar");
	
	//item_syringe_scientist
	
	InstallBasicClientFactory(g_SyringeScientistClientFactory, "item_syringe_scientist", "CItem_SyringeScientist", "DT_Item_SyringeScientist", "CBasePickup");
	
	//weapon_beretta
	
	InstallBasicClientFactory(g_BerettaClientFactory, "weapon_beretta", "CWeapon_Beretta", "DT_Weapon_Beretta", "CWeapon_Glock");
	
	//weapon_cubemap
	CEntityFactoryClient cubemapClient;
	InstallBasicClientFactory(cubemapClient, "weapon_cubemap", "CWeapon_Cubemap", "DT_Weapon_Cubemap", "CWeapon_Hivehand");
	
	//item_weapon_beretta
	
	InstallBasicClientFactory(g_ItemWeaponBerettaClientFactory, "item_weapon_beretta", "CItem_WeaponBeretta", "DT_Item_WeaponBeretta", "CBasePickup");
	
	//item_ammo_m4
	
	InstallBasicClientFactory(g_ItemAmmoMFourClientFactory, "item_ammo_m4", "CItem_AmmoM4", "DT_Item_AmmoM4", "CBasePickup");
	
	//item_weapon_m4
	
	InstallBasicClientFactory(g_ItemWeaponMFourClientFactory, "item_weapon_m4", "CItem_WeaponM4", "DT_Item_WeaponM4", "CBasePickup");
	
	//item_weapon_eagle
	
	InstallBasicClientFactory(g_ItemWeaponEagleClientFactory, "item_weapon_eagle", "CItem_WeaponEagle", "DT_Item_WeaponEagle", "CBasePickup");
	
	//item_weapon_wrench
	
	InstallBasicClientFactory(g_ItemWeaponWrenchClientFactory, "item_weapon_wrench", "CItem_WeaponWrench", "DT_Item_WeaponWrench", "CBasePickup");
	
	//item_weapon_spas12
	
	InstallBasicClientFactory(g_ItemWeaponSpasClientFactory, "item_weapon_spas12", "CItem_WeaponSpas12", "DT_Item_WeaponSpas12", "CBasePickup");
}

//avoid large copy paste code
void InstallBasicClientFactory(CEntityFactoryClient pFactory, const char[] szName, const char[] szClClass, const char[] szDT, const char[] szBase)
{
	pFactory = new CEntityFactoryClient(szName);
	pFactory.DefineClientClass(szClClass, szDT, szBase);
	pFactory.DeriveFromNetworkClass(szBase);
	pFactory.Install();	
}

#define SYRINGE_PICKUP_SOUND "items/syringe_pickup.wav"

//-----------------------------------------------------------------------------
// Purpose: Preload the pickup sample even when the level sound script is unavailable.
//-----------------------------------------------------------------------------
void ItemSyringeScientist_Constructor( int iEntity )
{
	PrecacheSound( SYRINGE_PICKUP_SOUND, true );
}

//-----------------------------------------------------------------------------
// Purpose: Keep the pickup audible after the syringe entity has been removed.
//-----------------------------------------------------------------------------
public void Hook_SyringeScientist_OnPlayerPickup( const char[] szOutput, const int iCaller,
	const int iActivator, const float flDelay )
{
	// Map I/O may fire without a valid player. In that case use each listener's position.
	int iEmitter = SOUND_FROM_PLAYER;
	if ( iActivator > 0 && iActivator <= MaxClients && IsClientInGame( iActivator ) )
	{
		iEmitter = iActivator;
	}

	EmitSoundToAll( SYRINGE_PICKUP_SOUND, iEmitter, SNDCHAN_STATIC, SNDLEVEL_NORMAL, SND_NOFLAGS, 0.8 );
}

void Hook_WeaponKnife_Constructor(int iEntity)
{
	DHookEntity(hkBlackMesaBaseWeaponMeleeSwing, false, iEntity, _, Hook_KnifeSwing);
	DHookEntity(hkBlackMesaBaseWeaponMeleeGetMeleeDamage, false, iEntity, _, Hook_KnifeGetMeleeDamage);
}

void Hook_357_PreservedReloadConstructor(int iEntRef)
{
	int iEntIndex = EntRefToEntIndex(iEntRef);
	
	SetEntProp(iEntIndex, Prop_Data, "m_iPreservedAmmo", -1);
	
	char classname[64];
    GetEntityClassname(iEntIndex, classname, sizeof(classname));

    if (StrEqual(classname, "weapon_357"))
	{
		SDKHook(iEntIndex, SDKHook_Reload, Hook_357Reload);
		DHookEntity(hkBaseCombatFinishReload, true, iEntIndex, _, Hook_FinishReload357Post);
	}
}

void Hook_Mp5_PreservedReloadConstructor(int iEntRef)
{
	int iEntIndex = EntRefToEntIndex(iEntRef);
	
	SetEntProp(iEntIndex, Prop_Data, "m_iPreservedAmmo", -1);
	
	char classname[64];
    GetEntityClassname(iEntIndex, classname, sizeof(classname));

    if (StrEqual(classname, "weapon_mp5"))
	{
		SDKHook(iEntIndex, SDKHook_Reload, Hook_Mp5Reload);
		DHookEntity(hkBaseCombatFinishReload, true, iEntIndex, _, Hook_FinishReloadMp5Post);
	}
}

void Hook_Glock_PreservedReloadConstructor(int iEntRef)
{
	int iEntIndex = EntRefToEntIndex(iEntRef);
	
	SetEntProp(iEntIndex, Prop_Data, "m_iPreservedAmmo", -1);
	
	char classname[64];
    GetEntityClassname(iEntIndex, classname, sizeof(classname));

    if (StrEqual(classname, "weapon_glock"))
	{
		SDKHook(iEntIndex, SDKHook_Reload, Hook_GlockReload);
		DHookEntity(hkBaseCombatFinishReload, true, iEntIndex, _, Hook_FinishReloadGlockPost);
	}
}

void Hook_Crowbar_Constructor(int iEntRef)
{
	int iEntIndex = EntRefToEntIndex(iEntRef);
	
	char classname[64];
    GetEntityClassname(iEntIndex, classname, sizeof(classname));

    if (StrEqual(classname, "weapon_crowbar"))
	{
		DHookEntity(hkBlackMesaBaseWeaponMeleeSwing, false, iEntIndex, _, Hook_CrowbarSwing);
	}
}


void Hook_Crossbow_PreservedReloadConstructor(int iEntRef)
{
	int iEntIndex = EntRefToEntIndex(iEntRef);
	
	SetEntProp(iEntIndex, Prop_Data, "m_iPreservedAmmo", -1);
	
	SDKHook(iEntIndex, SDKHook_Reload, Hook_CrossbowReload);
	DHookEntity(hkBaseCombatFinishReload, true, iEntIndex, _, Hook_FinishReloadCrossbowPost);
	DHookEntity(hkBaseCombatWeaponDeploy, false, iEntIndex, _, Hook_CrossbowDeploy);
}

//-----------------------------------------------------------------------------
// Purpose: Fix crash I got in hc_t0a3 caused by sec guard killing the player.
//-----------------------------------------------------------------------------
public MRESReturn Hook_CrossbowDeploy(int _this, DHookReturn hReturn)
{
	int owner = GetEntPropEnt(_this, Prop_Data, "m_hOwner");
	
	if (owner < 1 || owner > MaxClients || !IsPlayerAlive(owner) || GetEntPropEnt(owner, Prop_Data, "m_hViewModel", 0) < 0)
	{
		hReturn.Value = 0;
		return MRES_Supercede;
	}
		
    return MRES_Ignored;
}

void Hook_M4_Constructor(int iEntRef)
{
	int iEntIndex = EntRefToEntIndex(iEntRef);
	
	SetEntProp(iEntIndex, Prop_Data, "m_iPreservedAmmo", -1);
	SDKHook(iEntIndex, SDKHook_Reload, Hook_M4Reload);
	DHookEntity(hkBaseCombatFinishReload, true, iEntIndex, _, Hook_FinishReloadM4Post);
}

bool EagleValid(int entity)
{
    if (entity <= MaxClients || !IsValidEntity(entity))
        return false;
    char cls[48];
    GetEntityClassname(entity, cls, sizeof(cls));
    return StrEqual(cls, "weapon_eagle");
}

bool EagleFlag(int entity, const char[] name)
{
    if (HasEntProp(entity, Prop_Send, name))
        return GetEntProp(entity, Prop_Send, name) != 0;
    if (HasEntProp(entity, Prop_Data, name))
        return GetEntProp(entity, Prop_Data, name) != 0;
    return false;
}

bool EagleAimed(int weapon)
{
    return EagleFlag(weapon, "m_bIronSights");
}

bool EagleLaser(int weapon)
{
    return EagleFlag(weapon, "m_bLaserOn");
}

void EagleDesiredSpread(bool laser, bool sight, float result[3])
{
    // DMX degrees have already been converted by weaponParams_t::ValidateParams.
    float degrees = sight ? (laser ? 0.0 : 2.0) : 1.0;
    result[0] = Sine(DegToRad(degrees * 0.5));
    result[1] = result[0];
    result[2] = 0.0;
}

Handle EaglePrepareWeaponInfo(GameData config, const char[] name)
{
    StartPrepSDKCall(SDKCall_Static);
    if (!PrepSDKCall_SetFromConf(config, SDKConf_Address, name))
        SetFailState("Missing Eagle params address %s", name);
    PrepSDKCall_AddParameter(SDKType_PlainOldData, SDKPass_Plain);
    PrepSDKCall_SetReturnInfo(SDKType_Address, SDKPass_Plain);
    Handle call = EndPrepSDKCall();
    if (call == null)
        SetFailState("Cannot prepare Eagle params getter %s", name);
    return call;
}

void InitEagleBallistics(GameData config)
{
    g_EagleSpreadFrames[EAGLE_SERVER] = new ArrayList(sizeof(EagleSpreadFrame));
    g_hEagleWeaponInfo[EAGLE_SERVER] = EaglePrepareWeaponInfo(config, "weaponParams_t::GetWeaponInfo");
    LoadDHookDetour(config, hkEagleBallistics[EAGLE_SERVER],
        "CBaseCombatCharacter::FireWeaponBullets", Hook_EagleServerBulletsPre, Hook_EagleServerBulletsPost);

    g_bEagleClientSide = !IsDedicatedServer();
    if (!g_bEagleClientSide)
        return;

    g_EagleSpreadFrames[EAGLE_CLIENT] = new ArrayList(sizeof(EagleSpreadFrame));
    g_hEagleWeaponInfo[EAGLE_CLIENT] = EaglePrepareWeaponInfo(config, "weaponParams_t::GetWeaponInfo_Client");
    LoadDHookDetour(config, hkEagleBallistics[EAGLE_CLIENT],
        "C_BaseCombatCharacter::FireWeaponBullets", Hook_EagleClientBulletsPre, Hook_EagleClientBulletsPost);

    int rateIndex = config.GetOffset("C_BlackMesaBaseWeapon::GetFireRate");
    int spreadIndex = config.GetOffset("C_BlackMesaBaseWeapon::GetBulletSpread");
    if (rateIndex < 0 || spreadIndex < 0)
        SetFailState("Missing Eagle client GetFireRate/GetBulletSpread offset");
    hkEagleClientFireRate = new DynamicHook(rateIndex, HookType_Raw, ReturnType_Float, ThisPointer_Address);
    hkEagleClientFireRate.AddParam(HookParamType_Int);
    // const Vector& is a pointer returned in EAX on this Win32 client, not a Vector by value.
    hkEagleClientBulletSpread = new DynamicHook(spreadIndex, HookType_Raw, ReturnType_VectorPtr, ThisPointer_Address);
    hkEagleClientBulletSpread.AddParam(HookParamType_Int);
    g_EagleInstalledClientHooks = new StringMap();

}

void EaglePushSpreadFrame(int side)
{
    EagleSpreadFrame frame;
    frame.address = Address_Null;
    g_EagleSpreadFrames[side].PushArray(frame);
}

void EagleApplySpread(int side, int weaponID, bool laser, bool sight)
{
    // Invoke the static entry, including PickupsSchema's existing custom-ID
    // detour. Reacquire each shot: ParamsManager can replace its instances.
    // SDKType_Address writes to an output variable before the native arguments.
    Address params = Address_Null;
    SDKCall(g_hEagleWeaponInfo[side], params, weaponID);
    if (params == Address_Null)
    {
        LogError("Eagle GetWeaponInfo returned null (side=%d id=%d)", side, weaponID);
        return;
    }

    EagleSpreadFrame frame;
    frame.address = params + view_as<Address>(EAGLE_PRIMARY_SPREAD_OFFSET);
    int desiredBits[3];
    for (int i = 0; i < 3; i++)
    {
        frame.saved[i] = LoadFromAddress(frame.address + view_as<Address>(i * 4), NumberType_Int32);
        desiredBits[i] = frame.saved[i];
    }

    int top = g_EagleSpreadFrames[side].Length - 1;
    // A nested unassisted Eagle shot must see the original DMX baseline,
    // not inherit the temporary spread of an outer assisted shot.
    for (int i = 0; i < top; i++)
    {
        EagleSpreadFrame outer;
        g_EagleSpreadFrames[side].GetArray(i, outer);
        if (outer.address == frame.address)
        {
            for (int axis = 0; axis < 3; axis++)
                desiredBits[axis] = outer.saved[axis];
            break;
        }
    }
    // Register the restoration before the first write.
    g_EagleSpreadFrames[side].SetArray(top, frame);
    if (laser || sight)
    {
        float desired[3];
        EagleDesiredSpread(laser, sight, desired);
        for (int i = 0; i < 3; i++)
            desiredBits[i] = view_as<int>(desired[i]);
    }
    for (int i = 0; i < 3; i++)
        StoreToAddress(frame.address + view_as<Address>(i * 4), desiredBits[i], NumberType_Int32);

    if (g_cvEagleSpreadDebug.BoolValue)
        LogMessage("[EAGLE-SPREAD] side=%d id=%d laser=%d sights=%d ptr=0x%08X saved=%.8f/%.8f desired=%.8f/%.8f",
            side, weaponID, laser, sight, view_as<int>(frame.address),
            view_as<float>(frame.saved[0]), view_as<float>(frame.saved[1]),
            view_as<float>(desiredBits[0]), view_as<float>(desiredBits[1]));
}

void EaglePopSpreadFrame(int side)
{
    if (g_EagleSpreadFrames[side] == null || g_EagleSpreadFrames[side].Length == 0)
        return;
    int top = g_EagleSpreadFrames[side].Length - 1;
    EagleSpreadFrame frame;
    g_EagleSpreadFrames[side].GetArray(top, frame);
    if (frame.address != Address_Null)
    {
        for (int i = 0; i < 3; i++)
            StoreToAddress(frame.address + view_as<Address>(i * 4), frame.saved[i], NumberType_Int32);
        if (g_cvEagleSpreadDebug.BoolValue)
            LogMessage("[EAGLE-SPREAD] restored side=%d ptr=0x%08X value=%.8f/%.8f",
                side, view_as<int>(frame.address), view_as<float>(frame.saved[0]), view_as<float>(frame.saved[1]));
    }
    g_EagleSpreadFrames[side].Erase(top);
}

bool EagleShotID(int weaponID)
{
    return IsPickupsSchemaReady() && weaponID == GetPickupSchemaWeaponID("weapon_eagle");
}

public MRESReturn Hook_EagleServerBulletsPre(int shooter, DHookParam hParams)
{
    // Push even for non-Eagle calls so every post hook pops its own frame.
    EaglePushSpreadFrame(EAGLE_SERVER);
    if (!g_cvEagleSpreadPatch.BoolValue || hParams.Get(4) != 0 ||
        shooter < 1 || shooter > MaxClients || !IsClientInGame(shooter))
        return MRES_Ignored;
    int weaponID = hParams.Get(3);
    if (!EagleShotID(weaponID))
        return MRES_Ignored;
    int weapon = GetEntPropEnt(shooter, Prop_Send, "m_hActiveWeapon");
    if (EagleValid(weapon))
        EagleApplySpread(EAGLE_SERVER, weaponID, EagleLaser(weapon), EagleAimed(weapon));
    return MRES_Ignored;
}

public MRESReturn Hook_EagleServerBulletsPost(int shooter, DHookParam hParams)
{
    EaglePopSpreadFrame(EAGLE_SERVER);
    return MRES_Ignored;
}

public MRESReturn Hook_EagleClientBulletsPre(Address shooterAddress, DHookParam hParams)
{
    EaglePushSpreadFrame(EAGLE_CLIENT);
    if (!g_cvEagleSpreadPatch.BoolValue || hParams.Get(4) != 0 ||
        !EagleShotID(hParams.Get(3)) || !CClientEntityManager.IsAvailable())
        return MRES_Ignored;
    CClientEntity shooter = CClientEntityManager.FromAddress(shooterAddress);
    if (!shooter.IsValid() || !shooter.HasProp(Prop_Send, "m_hActiveWeapon"))
        return MRES_Ignored;
    int index = shooter.GetEntIndex(false);
    if (index < 1 || index > MaxClients)
        return MRES_Ignored;
    CClientEntity weapon = CClientEntity(shooter.GetPropEntity(Prop_Send, "m_hActiveWeapon"));
    char networkClass[64];
    if (!weapon.IsValid() || !weapon.GetNetworkClass(networkClass, sizeof(networkClass)) ||
        !StrEqual(networkClass, "CWeapon_Eagle"))
        return MRES_Ignored;
    EagleApplySpread(EAGLE_CLIENT, hParams.Get(3),
        EagleClientFlag(weapon, "m_bLaserOn"), EagleClientFlag(weapon, "m_bIronSights"));
    return MRES_Ignored;
}

public MRESReturn Hook_EagleClientBulletsPost(Address shooterAddress, DHookParam hParams)
{
    EaglePopSpreadFrame(EAGLE_CLIENT);
    return MRES_Ignored;
}

// Client constructors may precede entity-manager registration; the creation forward retries.
bool EagleInstallClientHooks(int clientEntRef)
{
    if (!g_bEagleClientSide || g_EagleInstalledClientHooks == null || !CClientEntityManager.IsAvailable())
        return false;
    CClientEntity entity = CClientEntity(clientEntRef);
    char networkClass[64];
    if (!entity.IsValid() || !entity.GetNetworkClass(networkClass, sizeof(networkClass)) ||
        !StrEqual(networkClass, "CWeapon_Eagle"))
        return false;
    int handleRef = entity.GetHandleRef();
    Address address = entity.GetAddress();
    if (handleRef == -1 || address == Address_Null)
        return false;
    char key[16];
    IntToString(handleRef, key, sizeof(key));
    EagleClientHooks hooks;
    if (g_EagleInstalledClientHooks.GetArray(key, hooks, sizeof(hooks)))
        return true;
    hooks.fireRate = hkEagleClientFireRate.HookRaw(Hook_Post, address, Hook_EagleClientFireRatePost);
    if (hooks.fireRate == INVALID_HOOK_ID)
        return false;
    hooks.bulletSpread = hkEagleClientBulletSpread.HookRaw(Hook_Post, address, Hook_EagleClientBulletSpreadPost);
    if (hooks.bulletSpread == INVALID_HOOK_ID)
    {
        DynamicHook.RemoveHook(hooks.fireRate);
        return false;
    }
    g_EagleInstalledClientHooks.SetArray(key, hooks, sizeof(hooks));
    return true;
}

void Hook_EagleClientConstructor(int clientEntRef)
{
    EagleInstallClientHooks(clientEntRef);
}

public void OnEntityCreatedClient(int clientEntRef, const char[] classname, Address clientAddress)
{
    CClientEntity entity = CClientEntity(clientEntRef);
    char networkClass[64];
    if (entity.IsValid() && entity.GetNetworkClass(networkClass, sizeof(networkClass)) &&
        StrEqual(networkClass, "CWeapon_Eagle") && !EagleInstallClientHooks(clientEntRef))
        LogError("Eagle: cannot install client hooks (ref=%d)", clientEntRef);
}

void EagleRemoveClientHooks(const char[] key)
{
    EagleClientHooks hooks;
    if (g_EagleInstalledClientHooks.GetArray(key, hooks, sizeof(hooks)))
    {
        DynamicHook.RemoveHook(hooks.fireRate);
        DynamicHook.RemoveHook(hooks.bulletSpread);
        g_EagleInstalledClientHooks.Remove(key);
    }
}

public void OnEntityDestroyedClient(int clientEntRef)
{
    if (g_EagleInstalledClientHooks == null)
        return;
    // The client manager keeps the entity record available during this forward.
    CClientEntity entity = CClientEntity(clientEntRef);
    int handleRef = entity.IsValid() ? entity.GetHandleRef() : clientEntRef;
    char key[16];
    IntToString(handleRef, key, sizeof(key));
    EagleRemoveClientHooks(key);
}

bool EagleClientFlag(CClientEntity weapon, const char[] property)
{
    if (weapon.HasProp(Prop_Send, property))
        return weapon.GetProp(Prop_Send, property) != 0;
    if (weapon.HasProp(Prop_Data, property))
        return weapon.GetProp(Prop_Data, property) != 0;
    return false;
}

public MRESReturn Hook_EagleClientFireRatePost(Address clientAddress, DHookReturn hReturn, DHookParam hParams)
{
    if (hParams.Get(1) != 0)
        return MRES_Ignored;
    CClientEntity weapon = CClientEntityManager.FromAddress(clientAddress);
    if (!weapon.IsValid() ||
        (!EagleClientFlag(weapon, "m_bLaserOn") && !EagleClientFlag(weapon, "m_bIronSights")))
        return MRES_Ignored;
    DHookSetReturn(hReturn, 0.85);
    return MRES_Override;
}

public MRESReturn Hook_EagleClientBulletSpreadPost(Address clientAddress, DHookReturn hReturn, DHookParam hParams)
{
    if (!g_cvEagleSpreadPatch.BoolValue || hParams.Get(1) != 0)
        return MRES_Ignored;
    CClientEntity weapon = CClientEntityManager.FromAddress(clientAddress);
    if (!weapon.IsValid())
        return MRES_Ignored;
    bool laser = EagleClientFlag(weapon, "m_bLaserOn");
    bool sight = EagleClientFlag(weapon, "m_bIronSights");
    if (!laser && !sight)
        return MRES_Ignored; // Preserve the real DMX baseline without either aid.
    float desired[3];
    EagleDesiredSpread(laser, sight, desired);
    // DHooks owns a copy until its next frame action, after DrawCrosshair has
    // consumed the returned const Vector&. No stack/SourcePawn pointer escapes.
    hReturn.SetVector(desired);
    return MRES_Override;
}

void EagleHookExistingClientWeapons()
{
    if (!g_bEagleClientSide || !CClientEntityManager.IsAvailable())
        return;
    int count = CClientEntityManager.GetCount();
    for (int i = 0; i < count; i++)
        EagleInstallClientHooks(CClientEntityManager.GetByOrdinal(i));
}

public void OnAllPluginsLoaded()
{
    EagleHookExistingClientWeapons();
}

public void OnMapStart()
{
    // Old map pointers must never be restored after level teardown.
    for (int side = 0; side < 2; side++)
        if (g_EagleSpreadFrames[side] != null)
            g_EagleSpreadFrames[side].Clear();
    EagleHookExistingClientWeapons();
}

public void OnPluginEnd()
{
    if (g_EagleInstalledClientHooks != null)
    {
        StringMapSnapshot snapshot = g_EagleInstalledClientHooks.Snapshot();
        for (int i = 0; i < snapshot.Length; i++)
        {
            char key[16];
            snapshot.GetKey(i, key, sizeof(key));
            EagleRemoveClientHooks(key);
        }
        delete snapshot;
        delete g_EagleInstalledClientHooks;
    }
    delete hkEagleClientFireRate;
    delete hkEagleClientBulletSpread;
    for (int side = 0; side < 2; side++)
    {
        delete hkEagleBallistics[side];
        if (g_EagleSpreadFrames[side] != null)
            while (g_EagleSpreadFrames[side].Length > 0)
                EaglePopSpreadFrame(side);
        delete g_EagleSpreadFrames[side];
        delete g_hEagleWeaponInfo[side];
    }
}

void Hook_Eagle_Constructor(int iEntRef)
{
	int iEntIndex = EntRefToEntIndex(iEntRef);
	
	SDKHook(iEntIndex, SDKHook_Reload, Hook_EagleReload);
	DHookEntity(hkBaseCombatFinishReload, true, iEntIndex, _, Hook_FinishReloadEaglePost);
	DHookEntity(hkBaseCombatWeaponReloadActivity, false, iEntIndex, _, Hook_EagleReloadActivity);
    DHookEntity(hkBaseCombatWeaponFireRate, true, iEntIndex, _, Hook_EagleFireRatePost);
	DHookEntity(hkBaseEntityUpdateOnRemove, false, iEntIndex, _, Hook_EagleUpdateOnRemove);
    DHookEntity(hkBaseEntityOnRestore, true, iEntIndex, _, Hook_EagleOnRestorePost);
	DHookEntity(hkBaseCombatWeaponHolster, true, iEntIndex, _, Hook_EagleHolsterPost);
    DHookEntity(hkBaseCombatWeaponDeploy, true, iEntIndex, _, Hook_EagleDeployPost);
	//DHookEntity(hkBlackMesaBaseWeaponOnSprintEntered, false, iEntIndex, _, Hook_EagleOnSprintEntered);
	//DHookEntity(hkBlackMesaBaseWeaponOnSprintLeaved, false, iEntIndex, _, Hook_EagleOnSprintLeaved);
	DHookEntity(hkBaseCombatWeaponItemPostFrame, false, iEntIndex, _, Hook_EagleItemPostFrame);
	DHookEntity(hkBaseCombatWeaponItemBusyFrame, false, iEntIndex, _, Hook_EagleItemBusyFrame);

	//SetEntProp(iEntIndex, Prop_Send, "m_bSprintActive", 0);
	SetEntProp(iEntIndex, Prop_Send, "m_bLaserOn", 0);
	//SetEntProp(iEntIndex, Prop_Send, "m_bHolstered", 0);
	SetEntPropEnt(iEntIndex, Prop_Send, "m_hLaserDot", -1);
	SetEntPropEnt(iEntIndex, Prop_Send, "m_hLaserBeam", -1);
}

void Hook_Beretta_Constructor(int iEntRef)
{
	int iEntIndex = EntRefToEntIndex(iEntRef);
	
	SetEntProp(iEntIndex, Prop_Data, "m_iPreservedAmmo", -1);
	SetEntPropFloat(iEntIndex, Prop_Data, "m_flSoonestAttack", -1.0);

	SDKHook(iEntIndex, SDKHook_Reload, Hook_BerettaReload);
	DHookEntity(hkBaseCombatFinishReload, true, iEntIndex, _, Hook_FinishReloadBerettaPost);

	DHookEntity(hkBaseCombatWeaponSecondaryAttack, false, iEntIndex, _, Hook_BerettaSecondaryAttack);
	DHookEntity(hkBaseCombatWeaponItemPostFrame, false, iEntIndex, _, Hook_BerettaItemPostFrame);
	DHookEntity(hkBaseCombatWeaponPrimaryAttack, false, iEntIndex, _, Hook_BerettaPrimaryAttack);	
}

void Hook_ShotgunConstructor(int iEntRef)
{
	int iEntIndex = EntRefToEntIndex(iEntRef);
	
	SetEntProp(iEntIndex, Prop_Data, "m_iLastFiredButton", -1);
	
	DHookEntity(hkBaseCombatWeaponPrimaryAttack, false, iEntIndex, _, Hook_ShotgunPrimaryAttack);
	
	char classname[64];
    GetEntityClassname(iEntIndex, classname, sizeof(classname));

    if (StrEqual(classname, "weapon_shotgun"))
	{
		DHookEntity(hkBaseCombatWeaponSecondaryAttack, false, iEntIndex, _, Hook_ShotgunSecondaryAttack);
		SDKHook(iEntIndex, SDKHook_SpawnPost, Hook_ShotgunSpawnPost);
	}
}

void Hook_Spas_Constructor(int iEntRef)
{
	int iEntIndex = EntRefToEntIndex(iEntRef);
	DHookEntity(hkBaseCombatWeaponPrimaryAttack, false, iEntIndex, _, Hook_SpasPrimaryAttack);
	DHookEntity(hkBaseCombatWeaponSecondaryAttack, false, iEntIndex, _, Hook_SpasSecondaryAttack);
}

void Hook_GluonConstructor(int iEntRef)
{
	int iEntIndex = EntRefToEntIndex(iEntRef);
	
	DHookEntity(hkBaseCombatWeaponItemPostFrame, false, iEntIndex, _, Hook_GluonItemPostFrame);
	DHookEntity(hkBaseCombatWeaponItemPostFrame, true, iEntIndex, _, Hook_GluonItemPostFramePost);
	DHookEntity(hkBaseCombatWeaponHolster, false, iEntIndex, _, Hook_GluonHolster);
	DHookEntity(hkBaseCombatWeaponDeploy, false, iEntIndex, _, Hook_GluonDeploy);
	DHookEntity(hkBaseCombatWeaponSecondaryAttack, false, iEntIndex, _, Hook_GluonSecondaryAttack);
		
	//their code is shit for whatever reason, i can't hook and cencel shouldsprint, so i just do this
	DHookEntity(hkBlackMesaBaseWeaponOnSprintEntered, false, iEntIndex, _, Hook_GluonOnSprintEntered);
	DHookEntity(hkBlackMesaBaseWeaponOnSprintLeaved, false, iEntIndex, _, Hook_GluonOnSprintLeaved);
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

//-----------------------------------------------------------------------------
// Purpose: No alt fire for this gun.
//-----------------------------------------------------------------------------
public MRESReturn Hook_ShotgunSecondaryAttack(int _this)
{
    return MRES_Supercede;
}

//-----------------------------------------------------------------------------
// Purpose: Shotgun marker.
//-----------------------------------------------------------------------------
void Hook_ShotgunSpawnPost(int _this)
{
	//HACK! HACK! Use m_flFriction as a marker so we avoid string compares every frame  
	SetEntPropFloat(_this, Prop_Data, "m_flFriction", SHOTGUN_MARKER);
}

//-----------------------------------------------------------------------------
// Purpose: Mark last fired button.
//-----------------------------------------------------------------------------
public MRESReturn Hook_ShotgunPrimaryAttack(int _this)
{
	int owner = GetEntPropEnt(_this, Prop_Data, "m_hOwner");
	
	if (owner < 1 || owner > MaxClients)
		return MRES_Ignored;

	if (GetEntProp(_this, Prop_Send, "m_iClip1") < 1)
        return MRES_Ignored;

    if (GetEntProp(_this, Prop_Data, "m_bInReload"))
        return MRES_Ignored;

    if (GetEntPropFloat(_this, Prop_Send, "m_flNextPrimaryAttack") > GetGameTime())
        return MRES_Ignored;

    if (GetEntProp(owner, Prop_Data, "m_nWaterLevel") > 2 && !GetEntProp(_this, Prop_Data, "m_bFiresUnderwater"))
        return MRES_Ignored;
		
	SetEntProp(_this, Prop_Data, "m_iLastFiredButton", 1);
	
    return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Mark last fired button.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SpasSecondaryAttack(int _this)
{
	int owner = GetEntPropEnt(_this, Prop_Data, "m_hOwner");
	
	if (owner < 1 || owner > MaxClients)
		return MRES_Ignored;

	if (GetEntProp(_this, Prop_Send, "m_iClip1") < 2)
        return MRES_Ignored;

    if (GetEntProp(_this, Prop_Data, "m_bInReload"))
        return MRES_Ignored;

    if (GetEntPropFloat(_this, Prop_Send, "m_flNextPrimaryAttack") > GetGameTime())
        return MRES_Ignored;

    if (GetEntProp(owner, Prop_Data, "m_nWaterLevel") > 2 && !GetEntProp(_this, Prop_Data, "m_bFiresUnderwater"))
        return MRES_Ignored;
		
	SetEntProp(_this, Prop_Data, "m_iLastFiredButton", 2);
	
    return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Mark last fired button.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SpasPrimaryAttack(int _this)
{
	int owner = GetEntPropEnt(_this, Prop_Data, "m_hOwner");
	
	if (owner < 1 || owner > MaxClients)
		return MRES_Ignored;

	if (GetEntProp(_this, Prop_Send, "m_iClip1") < 1)
        return MRES_Ignored;

    if (GetEntProp(_this, Prop_Data, "m_bInReload"))
        return MRES_Ignored;

    if (GetEntPropFloat(_this, Prop_Send, "m_flNextPrimaryAttack") > GetGameTime())
        return MRES_Ignored;

    if (GetEntProp(owner, Prop_Data, "m_nWaterLevel") > 2 && !GetEntProp(_this, Prop_Data, "m_bFiresUnderwater"))
        return MRES_Ignored;
		
	SetEntProp(_this, Prop_Data, "m_iLastFiredButton", 1);
	
    return MRES_Ignored;
}


void Hook_Wrench_Constructor(int iEntRef)
{
	int entity = EntRefToEntIndex(iEntRef);

	SetEntProp(entity, Prop_Send, "m_iWrenchSwingMode", 0);
	SetEntPropFloat(entity, Prop_Send, "m_flWrenchChargeStart", 0.0);
	SetEntPropFloat(entity, Prop_Send, "m_flWrenchChargeEnd", 0.0);
	SetEntProp(entity, Prop_Send, "m_bWrenchChargedSwing", 0);
	
	DHookEntity(hkBlackMesaBaseWeaponWeaponIdle, false, entity, _, Hook_WrenchWeaponIdle);
	DHookEntity(hkBaseCombatWeaponItemPostFrame, false, entity, _, Hook_WrenchItemPostFrame);
	DHookEntity(hkBaseCombatWeaponSendWeaponAnim, false, entity, _, Hook_WrenchSendWeaponAnim);
	DHookEntity(hkBaseCombatWeaponHolster, false, entity, _, Hook_WrenchHolster);
	DHookEntity(hkBlackMesaBaseWeaponMeleeGetMeleeDamage, false, entity, _, Hook_WrenchGetMeleeDamage);
	DHookEntity(hkBlackMesaBaseWeaponMeleeGetMeleeForce, false, entity, _, Hook_WrenchGetMeleeForce);
	DHookEntity(hkBlackMesaBaseWeaponMeleeSwing, false, entity, _, Hook_WrenchSwing);
}

//-----------------------------------------------------------------------------
// Purpose: No alt fire for this gun.
//-----------------------------------------------------------------------------
public MRESReturn Hook_BerettaSecondaryAttack(int _this)
{
    return MRES_Supercede;
}

//-----------------------------------------------------------------------------
// Purpose: Allow beretta refire when we don't hold the buttun, so we emit fast refire by mause spam.
//-----------------------------------------------------------------------------
public MRESReturn Hook_BerettaItemPostFrame(int _this)
{
	int iOwner = GetEntPropEnt(_this, Prop_Send, "m_hOwner");
	
	//no single player owner
	if (iOwner != 1)
		return MRES_Ignored;
		
    bool bNoAttachHold = (GetEntProp(iOwner, Prop_Data, "m_nButtons") & IN_ATTACK) == 0;
	
	//holds attack
	if (!bNoAttachHold)
		return MRES_Ignored;
		
		
	float flNextAttack = GetEntPropFloat(_this, Prop_Send, "m_flNextPrimaryAttack");
	float flGameTime = GetGameTime();
		
	//no reset need
	if (flNextAttack <= flGameTime)
		return MRES_Ignored;
		
	float flSoonest =  GetEntPropFloat(_this, Prop_Data, "m_flSoonestAttack");
	
	//reset as we have delay and no attack hold
	if (flSoonest <= flGameTime)
	{
		SetEntPropFloat(_this, Prop_Send, "m_flNextPrimaryAttack", flGameTime);
		return MRES_Ignored;
	}
	
    return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: No alt fire for this gun.
//-----------------------------------------------------------------------------
public MRESReturn Hook_BerettaPrimaryAttack(int _this)
{
	SetEntPropFloat(_this, Prop_Data, "m_flSoonestAttack", GetGameTime() + BERETTA_FASTEST_REFIRE_TIME);
    return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Force slash dmg type for manhack decal when wanted. I'd like a TE in the future.
//-----------------------------------------------------------------------------
public MRESReturn Hook_ImpactTrace(DHookParam hParams)
{
	if (g_bKnifeDecal)
	{
		g_bKnifeDecal = false;
		hParams.Set(3, DMG_SLASH);
		return MRES_ChangedHandled;
	}
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Do more damage on NPCs without armor for knife.
//-----------------------------------------------------------------------------
public MRESReturn Hook_KnifeGetMeleeDamage(int _this, DHookReturn hReturn, DHookParam params)
{
	//trace attack here to find out if we will hit something
    float hitPosition[3];
	int owner = GetEntPropEnt(_this, Prop_Send, "m_hOwner");
    int hitEntity = TraceWrenchSwing(owner, sv_hcad_knife_basic_attack_range.FloatValue, hitPosition);
	
	
	//we didn't hit anything
    if (hitEntity <= 0)
	{
		g_bKnifeDecal = true; //just in case
		return MRES_Ignored;
	}
	
	char szClassname[64];
    GetEntityClassname(hitEntity, szClassname, sizeof(szClassname));
	
	if (strncmp(szClassname, "prop_ragdoll", 12) == 0)
	{
		g_bKnifeDecal = false;
		return MRES_Ignored;
	}
	
	//not npc
	if((strncmp(szClassname, "npc_", 4) != 0) ||
	   (strncmp(szClassname, "npc_sentry", 10) == 0 ||
	   strcmp(szClassname, "npc_apache") == 0 ||
	   strcmp(szClassname, "npc_lav") == 0 ||
	   strcmp(szClassname, "npc_osprey") == 0))
	{
		g_bKnifeDecal = true;
		return MRES_Ignored;
	}
		
	//these are allowed for extra dmg
	if(strncmp(szClassname, "npc_xo", 6) == 0 ||
	   strncmp(szClassname, "npc_alien_slave", 15) == 0 ||
	   (strncmp(szClassname, "npc_zombie", 10) == 0 && strcmp(szClassname, "npc_zombie_hev") != 0) ||
	   strcmp(szClassname, "npc_houndeye") == 0 ||
	   strcmp(szClassname, "npc_vortigaunt") == 0 ||
	   strcmp(szClassname, "npc_alien_controller") == 0 ||
	   strcmp(szClassname, "npc_alien_grunt_melee") == 0 ||
	   strcmp(szClassname, "npc_ichthyosaur") == 0 ||
	   strncmp(szClassname, "npc_bullsquid", 13) == 0 ||
	   strncmp(szClassname, "npc_human_sci", 13) == 0
	  )
	{
		float dmg = sv_hcad_knife_basic_attack_damage.FloatValue * sv_hcad_knife_basic_attack_damage_multiplier.FloatValue;
		DHookSetReturn(hReturn, dmg);
		return MRES_Supercede;
	}
	
	return MRES_Ignored;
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
	UTIL_ChangeClipAmmo(iEntIndex, 17, AMMO_9MM, true);
	return MRES_Ignored;
}

public MRESReturn Hook_FinishReloadBerettaPost(int iEntIndex, DHookParam hParams)
{
	UTIL_ChangeClipAmmo(iEntIndex, 15, AMMO_9MM, true);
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
	UTIL_SaveOldClip(iEntIndex, 17);
}

public void Hook_BerettaReload(int iEntIndex, const int iMaxClip)
{
	UTIL_SaveOldClip(iEntIndex, 15);
}

public void Hook_CrossbowReload(int iEntIndex, const int iMaxClip)
{
	UTIL_SaveOldClip(iEntIndex, 5);
}

public void UTIL_SaveOldClip(const int iEntIndex, const int iMaxClip1)
{
    int iClip = GetEntProp(iEntIndex, Prop_Send, "m_iClip1");
    int iMyOwner = GetEntPropEnt(iEntIndex, Prop_Send, "m_hOwner");

    // The SDKHook_Reload callback can run even with a full clip.
    if (iClip < 0 || iClip >= iMaxClip1 + 1 || iMyOwner == -1)
    {
		SetEntProp(iEntIndex, Prop_Data, "m_iPreservedAmmo", -1);
        return;
    }

    // Save the old clip value directly, with no floating-point encoding.
	SetEntProp(iEntIndex, Prop_Data, "m_iPreservedAmmo", iClip);
}

public void UTIL_ChangeClipAmmo(const int iEntIndex, const int iMaxWeaponClip, const AmmoType_t eAmmoType, bool bExtraAmmo)
{
    int iOldClip = GetEntProp(iEntIndex, Prop_Data, "m_iPreservedAmmo");
    if (iOldClip == -1)
        return;

    // Consume the saved state once, including cases with no valid owner.
	SetEntProp(iEntIndex, Prop_Data, "m_iPreservedAmmo", -1);

    int iMyOwner = GetEntPropEnt(iEntIndex, Prop_Send, "m_hOwner");
    if (iMyOwner == -1)
        return;

    bool bHard = skill.IntValue == 3;
    bool bHadChamberedRound = iOldClip > 0;

    int iCurrentAmmo  = GetEntProp(iMyOwner, Prop_Send, "m_iAmmo", _, view_as<int>(eAmmoType));
    int iCurrentClip1 = GetEntProp(iEntIndex, Prop_Send, "m_iClip1");

    int iLoaded = (iCurrentClip1 > iOldClip) ? (iCurrentClip1 - iOldClip) : 0;

    // The original plugin unconditionally overwrote its saved reserve-ammo value.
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
        return;
    }

    SetEntProp(iMyOwner, Prop_Send, "m_iAmmo", iAmmoCount, _, view_as<int>(eAmmoType));
    SetEntProp(iEntIndex, Prop_Send, "m_iClip1", iPrimaryAmmo);
}

//-----------------------------------------------------------------------------
// Purpose: Custom logic for laser toggle and fast shotgun fire during reload.
//-----------------------------------------------------------------------------
public Action OnPlayerRunCmd(int client, int &buttons, int &impulse, float vel[3], float angles[3], int &weapon,
                             int &subtype, int &cmdnum, int &tickcount, int &seed, int mouse[2])
{
	//in attack3 - toggle laser if out active weapon is eagle
    if ((buttons & IN_ATTACK3) != 0)
	{
		int iActiveWeapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
		
		if (iActiveWeapon != -1) //no valid wpn
		{
			char szClassname[64];
			GetEntityClassname(iActiveWeapon, szClassname, sizeof(szClassname));
	
			if (strcmp(szClassname, "weapon_eagle") == 0)
			{
				Hook_EagleToggleLaser(iActiveWeapon);
			}		
		}
	}
	
	//the rest is quick shotgun fire logic during reload
	
	int iActiveWeapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
	
	if (iActiveWeapon == -1)
	{
		return Plugin_Continue;
	}
	
	bool bIsShotgun = (GetEntPropFloat(iActiveWeapon, Prop_Data, "m_flFriction") == SHOTGUN_MARKER);
	
	if (!bIsShotgun) //this weapon isn't marked as a weapon_shotgun
	{
		return Plugin_Continue;
	}
  
    // Only bypass reload delays when the player can actually fire.
    // m_flNextPrimaryAttack also controls reload progression: resetting it
    // without IN_ATTACK can skip shell insertion and the reload finish.
    if ((buttons & IN_ATTACK) == 0 || GetEntProp(iActiveWeapon, Prop_Send, "m_iClip1") <= 0)
    {
        return Plugin_Continue;
    }

    int iSeq = GetEntProp(iActiveWeapon, Prop_Send, "m_nSequence");
  
    //sequences 11-14 (13-14 for HD model) are reload animations that block firing  
	
	int wantedSeqMin = 0;
	int wantedSeqMax = 0;
	
	if (sv_hcad_game_hd.BoolValue)
	{
		wantedSeqMin = 13;
		wantedSeqMax = 14;
	}
	else
	{
		wantedSeqMin = 11;
		wantedSeqMax = 14;
	}
	
	if (iSeq >= wantedSeqMin && iSeq <= wantedSeqMax)  
	{  
		float flCurTime = GetGameTime();  
		SetEntPropFloat(client,         Prop_Data, "m_flNextAttack",           flCurTime);  
		SetEntPropFloat(iActiveWeapon,  Prop_Send, "m_flNextPrimaryAttack",    flCurTime);  
		SetEntPropFloat(iActiveWeapon,  Prop_Send, "m_flNextSecondaryAttack",  flCurTime);
	}

    return Plugin_Continue;
}

//-----------------------------------------------------------------------------
// Purpose: Turn on or off the laser.
//-----------------------------------------------------------------------------
void Hook_EagleToggleLaser(int iEagle)
{
	//don't if holstered
	//if (GetEntProp(iEagle, Prop_Send, "m_bHolstered") == 1)
	//{
	//	return;
	//}
	
	float time = GetGameTime();
	
	//avoid laser dot toggle every server frame
	if (GetEntPropFloat(iEagle, Prop_Send, "m_flNextLaserDotToggle") >= time)
	{
		return;
	}
	
	
	int state = GetEntProp(iEagle, Prop_Send, "m_bLaserOn");
    SetEntProp(iEagle, Prop_Send, "m_bLaserOn", state == 0 ? 1 : 0);
    if (state != 0)
        Hook_EagleRemoveLaser(iEagle);
    else
        Hook_EagleEnsureLaser(iEagle);
}

//-----------------------------------------------------------------------------
// Purpose: Turn off the laser.
//-----------------------------------------------------------------------------
void Hook_EagleRemoveLaser(int iEagle)
{
	int beam = GetEntPropEnt(iEagle, Prop_Send, "m_hLaserBeam");
	if (beam != -1)
	{
		RemoveEntity(beam);
		SetEntPropEnt(iEagle, Prop_Send, "m_hLaserBeam", -1);
	}
		
	int dot = GetEntPropEnt(iEagle, Prop_Send, "m_hLaserDot");
	if (dot != -1)
	{
		RemoveEntity(dot);
		SetEntPropEnt(iEagle, Prop_Send, "m_hLaserDot", -1);
	}
	
	SetEntPropFloat(iEagle, Prop_Send, "m_flNextLaserDotToggle", GetGameTime() + 0.24);
}


//-----------------------------------------------------------------------------
// Purpose: Turn on the laser.
//-----------------------------------------------------------------------------
void Hook_EagleEnsureLaser(int weapon)
{
	int laseron = GetEntProp(weapon, Prop_Send, "m_bLaserOn");
	
	if (laseron != 1)
		return;
	
    int owner = GetEntPropEnt(weapon, Prop_Send, "m_hOwner");
	
	//just in case
    if (owner == -1 /*|| GetEntProp(iEagle, Prop_Send, "m_bHolstered") == 1*/)
        return;	

    int vm = GetEntPropEnt(owner, Prop_Data, "m_hViewModel", 0);
	
	//no blackmesa_viewmodel - nothing attach laser to
    if (vm == -1)
        return;

    int dot = GetEntPropEnt(weapon, Prop_Data, "m_hLaserDot");
    if (dot == -1)
    {
        float eye[3];
        GetClientEyePosition(owner, eye);
        dot = SDKCall(g_hLaserDotCreate, eye, owner); //create env_laser_dot in the same way rpg does
		
		//no laser dot! don't do anything
        if (dot == -1)
        {
            LogError("CEnvLaserDot::Create failed for weapon_eagle");
            return;
        }
		
		//store laser dot here
        SetEntPropEnt(weapon, Prop_Data, "m_hLaserDot", dot);
		
		//set custom rendering for this dot
        SDKHook(dot, SDKHook_SetTransmit, Hook_EagleLaserSetTransmit);
		
		Hook_EagleUpdateLaserDotPosition(weapon); //update pos once it is created (just like with rpg)
    }

    int beam = GetEntPropEnt(weapon, Prop_Data, "m_hLaserBeam");
    if (beam != -1)
        return;
		
	//for now, attachment index value are hardcoded
    int start = 4;
    int end = 5;

    beam = SDKCall(g_hBeamBeamCreate, EAGLE_BEAM_MODEL, 1.0);
	
	//no beam created
    if (beam == -1)
    {
        LogError("CBeam::BeamCreate failed for Eagle");
        return;
    }
	
	//attach beam to vm
    SDKCall(g_hBeamEntsInit, beam, vm, vm);
	
    // Source SDK RPG calls FollowEntity(viewmodel), not SetParent alone.
    // Reproduce the relevant parent / follow move-type / bone-merge effects
    // without another ABI-sensitive SDKCall.
    SetVariantString("!activator");
    AcceptEntityInput(beam, "SetParent", vm, vm);
    SetEntityMoveType(beam, MOVETYPE_NONE);
	
	int effects = GetEntProp(beam, Prop_Data, "m_fEffects");
	
    SetEntProp(beam, Prop_Data, "m_fEffects", effects | 1); // EF_BONEMERGE
	
    SetEntProp(beam, Prop_Send, "m_nAttachIndex", end, _, 0);
    SetEntProp(beam, Prop_Send, "m_nAttachIndex", start, _, 1);
	
    SetEntProp(beam, Prop_Send, "m_nBeamFlags", 0x40); // SF_BEAM_SHADEIN
    SetEntPropFloat(beam, Prop_Send, "m_fWidth", 0.5);
    SetEntPropFloat(beam, Prop_Send, "m_fEndWidth", 0.5);
    SetEntPropFloat(beam, Prop_Send, "m_fAmplitude", 0.0);
    SetEntPropFloat(beam, Prop_Send, "m_fSpeed", 0.0);
    SetEntityRenderColor(beam, 255, 0, 0, 128);
	
    SetEntPropEnt(weapon, Prop_Data, "m_hLaserBeam", beam);
	
	SetEntPropFloat(weapon, Prop_Send, "m_flNextLaserDotToggle", GetGameTime() + 0.24);
}

//-----------------------------------------------------------------------------
// Purpose: Laser dot render rules.
//-----------------------------------------------------------------------------
public Action Hook_EagleLaserSetTransmit(int dot, int client)
{
    // Only this Eagle's dot is affected, never an RPG's env_laser_dot.
	
	int ownerentity = GetEntPropEnt(dot, Prop_Send, "m_hOwnerEntity");
	
	//only owner has the rules, not other players
	if (client != ownerentity)
	{
		return Plugin_Continue;
	}
	
    int weapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
	
	//this normally should not happen i guess, keep just in case
	if (weapon == -1)
	{
		return Plugin_Continue;
	}
	
	
	//don't display laser dot when lowered, in reload, or sprint active, cuz laser beam pos becomes different
	bool lowered = GetEntProp(weapon, Prop_Send, "m_bIsLowered") == 1;
	bool inreload = GetEntProp(weapon, Prop_Data, "m_bInReload") == 1;
	bool sprint = GetEntProp(ownerentity, Prop_Send, "m_bIsSprinting") != 0; //note: we check the player, not the weapon
	//bool holstered = GetEntProp(iEagle, Prop_Send, "m_bHolstered") == 1;
	
	
	if (lowered || inreload || sprint /*|| holstered*/)
	{
		return Plugin_Handled;
	}
 
    return Plugin_Continue;
}

//-----------------------------------------------------------------------------
// Purpose: Long or short reload anim, just like other guns with clip (e.g. weapon_glock).
//-----------------------------------------------------------------------------
public MRESReturn Hook_EagleReloadActivity(int _this, DHookReturn hReturn)
{
    hReturn.Value = GetEntProp(_this, Prop_Send, "m_iClip1") > 0 ? EAGLE_RELOAD_ACT : EAGLE_RELOAD_LONG_ACT;
    return MRES_Supercede;
}

//-----------------------------------------------------------------------------
// Purpose: Fast fire rate if no ironsights or laser, hello OP4.
//-----------------------------------------------------------------------------
public MRESReturn Hook_EagleFireRatePost(int _this, DHookReturn hReturn, DHookParam hParams)
{
    if (hParams.Get(1) != 0 || !(GetEntProp(_this, Prop_Send, "m_bLaserOn") == 1 || GetEntProp(_this, Prop_Send, "m_bIronSights") == 1))
        return MRES_Ignored;
	
    DHookSetReturn(hReturn, 0.85);
    return MRES_Override;
}

//-----------------------------------------------------------------------------
// Purpose: Before we are removed, remove the laser beam and dot.
//-----------------------------------------------------------------------------
public MRESReturn Hook_EagleUpdateOnRemove(int _this)
{
    Hook_EagleRemoveLaser(_this);
    return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: env_laser_dot is not a saved entity, restore it.
//-----------------------------------------------------------------------------
public MRESReturn Hook_EagleOnRestorePost(int _this)
{
	//saving val will cause a bug with saves
	//SetEntProp(_this, Prop_Send, "m_bSprintActive", 0);
	
	//sm doesn't allow spawn objects during map parse, maybe this will be changed in the future
	RequestFrame(Hook_EagleRestoreLaser, EntIndexToEntRef(_this));
		
    return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Spawn laser dot after restore.
//-----------------------------------------------------------------------------
void Hook_EagleRestoreLaser(int iEntRef)
{
	//make sure i'm still a valid ent
	int entindex = EntRefToEntIndex(iEntRef);
    if (entindex == -1 || !IsValidEntity(entindex))
        return;
		
	int owner = GetEntPropEnt(entindex, Prop_Send, "m_hOwner");
	
	//no valid player owner
	if (owner < 1 || owner > MaxClients)
		return;
		
	int activeWeapon = GetEntPropEnt(owner, Prop_Data, "m_hActiveWeapon");
	
	//active weapon is not this weapon
	if (activeWeapon != entindex)
		return;
	
	//create laser dot if we want to
	Hook_EagleEnsureLaser(entindex);
}

//-----------------------------------------------------------------------------
// Purpose: Hide laser dot during holster.
//-----------------------------------------------------------------------------
public MRESReturn Hook_EagleHolsterPost(int _this, DHookReturn hReturn, DHookParam hParams)
{
    if (hReturn.Value != 0)
    {
		Hook_EagleRemoveLaser(_this);
    }
	
    return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: We hold the gun again, show the laser.
//-----------------------------------------------------------------------------
public MRESReturn Hook_EagleDeployPost(int _this, DHookReturn hReturn)
{
    if (hReturn.Value != 0)
    {
		Hook_EagleEnsureLaser(_this);
    }
    return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Don't show laser during sprint.
//-----------------------------------------------------------------------------
public MRESReturn Hook_EagleOnSprintEntered(int iEntIndex)
{
	//SetEntProp(iEntIndex, Prop_Send, "m_bSprintActive", 1);
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Show laser while no sprint.
//-----------------------------------------------------------------------------
public MRESReturn Hook_EagleOnSprintLeaved(int iEntIndex)
{
	//SetEntProp(iEntIndex, Prop_Send, "m_bSprintActive", 0);
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Update laser dot pos if needed. The laser dot is rendered on client, but still needs to be moved on server for BBOX.
//			This code replacites ItemPostFrame() from weapon_rpg.
//-----------------------------------------------------------------------------
public MRESReturn Hook_EagleItemPostFrame(int _this)
{
	Hook_EagleUpdateLaserDotPosition(_this);
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Update laser dot pos during busy frame as well (e.g. during deploy anim).
//-----------------------------------------------------------------------------
public MRESReturn Hook_EagleItemBusyFrame(int _this)
{
	Hook_EagleUpdateLaserDotPosition(_this);
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Updates laser dot pos on server.
//-----------------------------------------------------------------------------
void Hook_EagleUpdateLaserDotPosition(int _this)
{
	int dot = GetEntPropEnt(_this, Prop_Send, "m_hLaserDot");
	
	//no laser dot - nothing to update
	if (dot == -1)
		return;
		
	int owner = GetEntPropEnt(_this, Prop_Send, "m_hOwner");
	
	//no valid player owner
	if (owner < 1 || owner > MaxClients)
		return;
		
    float start[3], angles[3], frwd[3], end[3];
    float mins[3] = {-4.0, -4.0, -4.0};
    float maxs[3] = { 4.0,  4.0,  4.0};

    // Original RPG uses EyePosition and GetAimAngles.
    GetClientEyePosition(owner, start);
    GetClientEyeAngles(owner, angles);

    GetAngleVectors(angles, frwd, NULL_VECTOR, NULL_VECTOR);

    for (int i = 0; i < 3; i++)
        end[i] = start[i] + frwd[i] * EAGLE_LASER_TRACE_RANGE;

    // Equivalent trace geometry and mask to RPG.
    Handle trace = TR_TraceHullFilterEx(
        start,
        end,
        mins,
        maxs,
        EAGLE_LASER_TRACE_MASK,
        TraceFilter_EagleLaser,
        _this
    );

	float hitPos[3];
	float normal[3];

	TR_GetEndPosition(hitPos, trace);
	TR_GetPlaneNormal(trace, normal);
	
	int target = -1;
	int entity = TR_GetEntityIndex(trace);

	// RPG considers only damageable non-world entities as targets.
	if (entity > 0 && IsValidEntity(entity) && GetEntProp(entity, Prop_Data, "m_takedamage") != 0)
	{
		target = entity;
	}

	delete trace;
	
	//These 3 lines of code replicate CEnvLaserDot::Update
	TeleportEntity(dot, hitPos, NULL_VECTOR, NULL_VECTOR);
    SetEntPropVector(dot, Prop_Data, "m_vecNormal", normal);
    SetEntPropEnt(dot, Prop_Data, "m_hTargetEnt", target);
}


//-----------------------------------------------------------------------------
// Purpose: Ignore the owner and the weapon, like the original RPG.
//-----------------------------------------------------------------------------
public bool TraceFilter_EagleLaser(int entity, int contentsMask, any weapon)
{
    if (entity == weapon)
        return false;

    int owner = GetEntPropEnt(weapon, Prop_Send, "m_hOwner");

    return entity != owner;
}

//-----------------------------------------------------------------------------
// Purpose: Hook player for weapon switch and pre think.
//-----------------------------------------------------------------------------
public void OnClientPutInServer(int iClient)
{
	SDKHook(iClient, SDKHook_WeaponSwitchPost, Hook_PlayerOnWeaponSwitchPost);
	SDKHook(iClient, SDKHook_PreThinkPost, Hook_PlayerPreThinkPost);
}

//-----------------------------------------------------------------------------
// Purpose: Reset big swing values after the player switched to a new weapon. 
//-----------------------------------------------------------------------------
public void Hook_PlayerOnWeaponSwitchPost(int client, int newWeapon)
{
    int weaponCount = GetEntPropArraySize(client, Prop_Send, "m_hMyWeapons");

    for (int i = 0; i < weaponCount; i++)
    {
        int weapon = GetEntPropEnt(client, Prop_Send, "m_hMyWeapons", i);
        if (weapon == -1 || weapon == newWeapon || !IsWrench(weapon))
        {
            continue;
        }

        if (GetSwingMode(weapon) != SWING_NONE)
        {
            ResetWrenchState(weapon, false);
        }
    }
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
// Purpose: Let crowbar hit debris by permanently changing a suitable target's group.
//-----------------------------------------------------------------------------
public MRESReturn Hook_CrowbarSwing(int iEntIndex, DHookParam params)
{
	if (!sv_hcad_wrench_hit_debris.BoolValue)
		return MRES_Ignored;
	
	int owner = GetWeaponOwner(iEntIndex);
	
	//i'm not sure why orig method does it
	if (!IsValidPlayer(owner))
    {
        return MRES_Ignored;
    }
	
	float range = 56.0;
	
	float start[3];
    float viewOffset[3];
    float eyeAngles[3];
    float forwards[3];
    float end[3];

    // GetBlackMesaPlayer()->Weapon_ShootPosition() resolves to the player's
    // origin plus view offset for this normal standing/crouching melee path.
    GetEntPropVector(owner, Prop_Send, "m_vecOrigin", start);
    GetEntPropVector(owner, Prop_Data, "m_vecViewOffset", viewOffset);

    start[0] += viewOffset[0];
    start[1] += viewOffset[1];
    start[2] += viewOffset[2];

    GetEntPropVector(owner, Prop_Data, "m_angEyeAngles", eyeAngles);
    GetAngleVectors(eyeAngles, forwards, NULL_VECTOR, NULL_VECTOR);

    end[0] = start[0] + forwards[0] * range;
    end[1] = start[1] + forwards[1] * range;
    end[2] = start[2] + forwards[2] * range;

    Handle trace = TR_TraceRayFilterEx(start, end, WRENCH_TRACE_MASK_WITH_DEBRIS, RayType_EndPoint, 
									   TraceFilter_WrenchSwingWithDebris, owner);

    if (TR_GetFraction(trace) < 1.0)
    {
        int entity = TR_GetEntityIndex(trace);

		if (entity != -1)
		{
			int collisionGroup = GetEntProp(entity, Prop_Send, "m_CollisionGroup");
			if (collisionGroup == COLLISION_GROUP_DEBRIS)
			{
				SetEntityCollisionGroup(entity, COLLISION_GROUP_INTERACTIVE_DEBRIS);
			}
		}
		
		delete trace;
        return MRES_Ignored;
    }

    delete trace;

    trace = TR_TraceHullFilterEx(
        start,
        end,
        WRENCH_HULL_MINS,
        WRENCH_HULL_MAXS,
        WRENCH_TRACE_MASK_WITH_DEBRIS,
        TraceFilter_WrenchSwingWithDebris,
        owner
    );

    if (TR_GetFraction(trace) < 1.0)
    {
        int entity = TR_GetEntityIndex(trace);

		if (entity != -1)
		{
			int collisionGroup = GetEntProp(entity, Prop_Send, "m_CollisionGroup");
			if (collisionGroup == COLLISION_GROUP_DEBRIS)
			{
				SetEntityCollisionGroup(entity, COLLISION_GROUP_INTERACTIVE_DEBRIS);
			}
		}
		
		delete trace;
        return MRES_Ignored;
    }

    delete trace;
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Let knife hit debris by permanently changing a suitable target's group.
//-----------------------------------------------------------------------------
public MRESReturn Hook_KnifeSwing(int iEntIndex, DHookParam params)
{
	if (!sv_hcad_wrench_hit_debris.BoolValue)
		return MRES_Ignored;
	
	int owner = GetWeaponOwner(iEntIndex);
	
	//i'm not sure why orig method does it
	if (!IsValidPlayer(owner))
    {
        return MRES_Ignored;
    }
	
	float range = sv_hcad_knife_basic_attack_range.FloatValue;
	
	float start[3];
    float viewOffset[3];
    float eyeAngles[3];
    float forwards[3];
    float end[3];

    // GetBlackMesaPlayer()->Weapon_ShootPosition() resolves to the player's
    // origin plus view offset for this normal standing/crouching melee path.
    GetEntPropVector(owner, Prop_Send, "m_vecOrigin", start);
    GetEntPropVector(owner, Prop_Data, "m_vecViewOffset", viewOffset);

    start[0] += viewOffset[0];
    start[1] += viewOffset[1];
    start[2] += viewOffset[2];

    GetEntPropVector(owner, Prop_Data, "m_angEyeAngles", eyeAngles);
    GetAngleVectors(eyeAngles, forwards, NULL_VECTOR, NULL_VECTOR);

    end[0] = start[0] + forwards[0] * range;
    end[1] = start[1] + forwards[1] * range;
    end[2] = start[2] + forwards[2] * range;

    Handle trace = TR_TraceRayFilterEx(start, end, WRENCH_TRACE_MASK_WITH_DEBRIS, RayType_EndPoint, 
									   TraceFilter_WrenchSwingWithDebris, owner);

    if (TR_GetFraction(trace) < 1.0)
    {
        int entity = TR_GetEntityIndex(trace);

		if (entity != -1)
		{
			int collisionGroup = GetEntProp(entity, Prop_Send, "m_CollisionGroup");
			if (collisionGroup == COLLISION_GROUP_DEBRIS)
			{
				SetEntityCollisionGroup(entity, COLLISION_GROUP_INTERACTIVE_DEBRIS);
			}
		}
		
		delete trace;
        return MRES_Ignored;
    }

    delete trace;

    trace = TR_TraceHullFilterEx(
        start,
        end,
        WRENCH_HULL_MINS,
        WRENCH_HULL_MAXS,
        WRENCH_TRACE_MASK_WITH_DEBRIS,
        TraceFilter_WrenchSwingWithDebris,
        owner
    );

    if (TR_GetFraction(trace) < 1.0)
    {
        int entity = TR_GetEntityIndex(trace);

		if (entity != -1)
		{
			int collisionGroup = GetEntProp(entity, Prop_Send, "m_CollisionGroup");
			if (collisionGroup == COLLISION_GROUP_DEBRIS)
			{
				SetEntityCollisionGroup(entity, COLLISION_GROUP_INTERACTIVE_DEBRIS);
			}
		}
		
		delete trace;
        return MRES_Ignored;
    }

    delete trace;
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Let wrench hit debris by permanently changing a suitable target's group.
//-----------------------------------------------------------------------------
public MRESReturn Hook_WrenchSwing(int iEntIndex, DHookParam params)
{
	if (!sv_hcad_wrench_hit_debris.BoolValue)
		return MRES_Ignored;
	
	int owner = GetWeaponOwner(iEntIndex);
	
	//i'm not sure why orig method does it
	if (!IsValidPlayer(owner))
    {
        return MRES_Ignored;
    }
	
	float range = sv_hcad_wrench_basic_attack_range.FloatValue;
	
	float start[3];
    float viewOffset[3];
    float eyeAngles[3];
    float forwards[3];
    float end[3];

    // GetBlackMesaPlayer()->Weapon_ShootPosition() resolves to the player's
    // origin plus view offset for this normal standing/crouching melee path.
    GetEntPropVector(owner, Prop_Send, "m_vecOrigin", start);
    GetEntPropVector(owner, Prop_Data, "m_vecViewOffset", viewOffset);

    start[0] += viewOffset[0];
    start[1] += viewOffset[1];
    start[2] += viewOffset[2];

    GetEntPropVector(owner, Prop_Data, "m_angEyeAngles", eyeAngles);
    GetAngleVectors(eyeAngles, forwards, NULL_VECTOR, NULL_VECTOR);

    end[0] = start[0] + forwards[0] * range;
    end[1] = start[1] + forwards[1] * range;
    end[2] = start[2] + forwards[2] * range;

    Handle trace = TR_TraceRayFilterEx(start, end, WRENCH_TRACE_MASK_WITH_DEBRIS, RayType_EndPoint, 
									   TraceFilter_WrenchSwingWithDebris, owner);

    if (TR_GetFraction(trace) < 1.0)
    {
        int entity = TR_GetEntityIndex(trace);

		if (entity != -1)
		{
			int collisionGroup = GetEntProp(entity, Prop_Send, "m_CollisionGroup");
			if (collisionGroup == COLLISION_GROUP_DEBRIS)
			{
				SetEntityCollisionGroup(entity, COLLISION_GROUP_INTERACTIVE_DEBRIS);
			}
		}
		
		delete trace;
        return MRES_Ignored;
    }

    delete trace;

    trace = TR_TraceHullFilterEx(
        start,
        end,
        WRENCH_HULL_MINS,
        WRENCH_HULL_MAXS,
        WRENCH_TRACE_MASK_WITH_DEBRIS,
        TraceFilter_WrenchSwingWithDebris,
        owner
    );

    if (TR_GetFraction(trace) < 1.0)
    {
        int entity = TR_GetEntityIndex(trace);

		if (entity != -1)
		{
			int collisionGroup = GetEntProp(entity, Prop_Send, "m_CollisionGroup");
			if (collisionGroup == COLLISION_GROUP_DEBRIS)
			{
				SetEntityCollisionGroup(entity, COLLISION_GROUP_INTERACTIVE_DEBRIS);
			}
		}
		
		delete trace;
        return MRES_Ignored;
    }

    delete trace;
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Detect IN_ATTACK2 press to start big swing logic.
//-----------------------------------------------------------------------------
public MRESReturn Hook_WrenchItemPostFrame(int weapon, DHookParam params)
{
	int owner = GetWeaponOwner(weapon);

	if (!IsValidPlayer(owner) || !IsActiveWeapon(owner, weapon))
	{
		if (GetSwingMode(weapon) != SWING_NONE)
		{
			ResetWrenchState(weapon, false);
		}

		return MRES_Ignored;
	}

	eSwingMode mode = GetSwingMode(weapon);

	int buttons = GetEntProp(owner, Prop_Data, "m_nButtons");
	bool attack2Held = (buttons & IN_ATTACK2) != 0;

	if (mode == SWING_NONE && attack2Held)
	{
		bool canStart = CanStartWrenchSwing(weapon);

		if (canStart)
		{
			TryStartWrenchSwing(weapon);
			mode = GetSwingMode(weapon);
		}
	}

    // Detect release here too: WeaponIdle() may not run while
    // m_flTimeWeaponIdle is continuously deferred by BlockWeaponAttacks().
    if (mode == SWING_DOING && !attack2Held)
    {
        ReleaseWrenchSwing(weapon);
        mode = GetSwingMode(weapon);
    }

    // Frame-driven delayed attack: no repeating/uncancellable timer.
    if (mode == SWING_RELEASE_PENDING && IsReleasedSwingReady(weapon))
    {
        PerformReleasedWrenchSwing(weapon);
        mode = GetSwingMode(weapon);
    }

    if (mode != SWING_NONE)
    {
        BlockWeaponAttacks(weapon);
    }

    return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Detect IN_ATTACK2 press to start big swing logic.
//-----------------------------------------------------------------------------
public MRESReturn Hook_WrenchWeaponIdle(int weapon, DHookParam params)
{
    eSwingMode mode = GetSwingMode(weapon);
    if (mode == SWING_NONE)
    {
        return MRES_Ignored;
    }

    int owner = GetWeaponOwner(weapon);
    if (!IsValidPlayer(owner) || !IsActiveWeapon(owner, weapon))
    {
        ResetWrenchState(weapon, false);
        return MRES_Ignored;
    }
	
    BlockWeaponAttacks(weapon);

    int buttons = GetEntProp(owner, Prop_Data, "m_nButtons");
    bool attack2Held = (buttons & IN_ATTACK2) != 0;

	//we are in start mode
    if (mode == SWING_START)
    {
		//windup finished ? play loop anim, start charge attack 
        if (IsWindupFinished(weapon))
        {
            SetEntPropFloat(weapon, Prop_Data, "m_flWrenchChargeStart", GetGameTime()); //this is the moment we start charge
            SetSwingMode(weapon, SWING_DOING);
            PlayWrenchSequence(weapon, SEQ_ATTACKBIG_LOOP);

        }

        return MRES_Supercede;
    }

    // Charge stays active until attack2 is released.
    if (mode == SWING_DOING)
    {
        if (!attack2Held)
        {
            ReleaseWrenchSwing(weapon);
        }

        return MRES_Supercede;
    }

    // Keep suppressing normal idle while the released hit is queued.
    if (mode == SWING_RELEASE_PENDING)
    {
        if (IsReleasedSwingReady(weapon))
        {
            PerformReleasedWrenchSwing(weapon);
        }

        return MRES_Supercede;
    }

    ResetWrenchState(weapon, false);
    return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Replace anim with big version if needed.
//-----------------------------------------------------------------------------
public MRESReturn Hook_WrenchSendWeaponAnim(int iEntIndex, DHookReturn hReturn, DHookParam hParams)
{
    if (!ShouldReplaceSwingValues(iEntIndex))
    {
        return MRES_Ignored;
    }

    int activity = DHookGetParam(hParams, 1); //get anim i'm going to play
	
    int sequence = -1;

    switch (activity)
    {
        case ACT_VM_HITCENTER:
        {
            sequence = sv_hcad_wrench_anim_num_hit.IntValue;
        }
        case ACT_VM_MISSCENTER:
        {
            sequence = sv_hcad_wrench_anim_num_miss.IntValue;
        }
    }

	//nothing we want or no vm ? ignore
    if (sequence == -1 || !PlayWrenchSequence(iEntIndex, sequence))
    {
        return MRES_Ignored;
    }
	
	DHookSetReturn(hReturn, true);
    return MRES_Supercede;
}

//-----------------------------------------------------------------------------
// Purpose: Cencel big attack when we hide the weapon.
//-----------------------------------------------------------------------------
public MRESReturn Hook_WrenchHolster(int iEntIndex)
{  
    if (GetSwingMode(iEntIndex) != SWING_NONE)  
        ResetWrenchState(iEntIndex, false);  
  
    return MRES_Ignored;  
}

//-----------------------------------------------------------------------------
// Purpose: Change melee damage value for the big swing and also gib target.
//-----------------------------------------------------------------------------
public MRESReturn Hook_WrenchGetMeleeDamage(int weapon, DHookReturn hReturn, DHookParam params)
{
    if (!ShouldReplaceSwingValues(weapon))
    {
        return MRES_Ignored;
    }
    
	//multiply base attack dmg val by time based multiplier
    float dmg = sv_hcad_wrench_basic_attack_damage.FloatValue * GetStoredChargeMultiplier(weapon);
	
	DHookSetReturn(hReturn, dmg);
	
	//trace attack here to find out if we will hit something
    float hitPosition[3];
	int owner = GetWeaponOwner(weapon);
    int hitEntity = TraceWrenchSwing(owner, sv_hcad_wrench_basic_attack_range.FloatValue, hitPosition);
	
	char szClassname[64];
    GetEntityClassname(hitEntity, szClassname, sizeof(szClassname));

	//we hit npc, gib if we can
    if (hitEntity > 0 && strncmp(szClassname, "npc_", 4) == 0)
    {
		//always gib crabs
		if (strncmp(szClassname, "npc_headcrab", 12) == 0)
		{
			int iHp = GetEntProp(hitEntity, Prop_Data, "m_iHealth");
			
			if (iHp <= dmg)
			{
				AcceptEntityInput(hitEntity, "Break", weapon, weapon, 0);
			}
		}
		else //everyone else have a chance table
		{
			int iChance = 0; //0, for npcs that are not listed (e.g. turrets)
			
			//rotten
			if (strncmp(szClassname, "npc_zombie", 10) == 0 && strcmp(szClassname, "npc_zombie_hev") != 0)
			{
				iChance = 70;
			}
			
			//not tough
			else if (strncmp(szClassname, "npc_human_scientist", 19) == 0)
			{
				iChance = 60;
			}
			
			//tough (human grunts disabled for hcad to avoid friendly marines gibbing)
			else if(strncmp(szClassname, "npc_xo", 6) == 0 ||
					strncmp(szClassname, "npc_alien_slave", 15) == 0 ||
					//strncmp(szClassname, "npc_human_gr", 12) == 0 ||
					strcmp(szClassname, "npc_vortigaunt") == 0 ||
					strcmp(szClassname, "npc_alien_controller") == 0 ||
					strcmp(szClassname, "npc_alien_grunt_melee") == 0 ||
					strcmp(szClassname, "npc_houndeye") == 0 ||
					strcmp(szClassname, "npc_houndeye_knockback") == 0 ||
					strcmp(szClassname, "npc_human_assassin") == 0 ||
					//strcmp(szClassname, "npc_human_commander") == 0 ||
					//strcmp(szClassname, "npc_human_medic") == 0 ||
					strcmp(szClassname, "npc_human_security") == 0		
					)
			{
				iChance = 50;
			}

			//tougher
			else if(strncmp(szClassname, "npc_alien_grunt", 15) == 0 ||
					strncmp(szClassname, "npc_bullsquid", 13) == 0 ||
					strcmp(szClassname, "npc_ichthyosaur") == 0 ||
					strcmp(szClassname, "npc_zombie_hev") == 0 ||
					strcmp(szClassname, "npc_xen_grunt") == 0
					)
			{
				iChance = 30;
			}

			//this npc has a ragdoll model we can gib
			if (iChance > 0)
			{
				int iHp = GetEntProp(hitEntity, Prop_Data, "m_iHealth");

				//i can gib
				if (iHp <= dmg)
				{
					int iRoll = GetRandomInt(1, 100);

					//gib if we got the chance
					if (iRoll <= iChance)
					{
						AcceptEntityInput(hitEntity, "Break", weapon, weapon, 0);
					}		
				}
			}
		}
    }
    
    return MRES_Supercede;
}

//-----------------------------------------------------------------------------
// Purpose: Change force value for the big swing.
//-----------------------------------------------------------------------------
public MRESReturn Hook_WrenchGetMeleeForce(int weapon, DHookReturn hReturn)
{
    if (!ShouldReplaceSwingValues(weapon))
    {
        return MRES_Ignored;
    }
	
    //multiply base attack force val by time based multiplier
    float force = sv_hcad_wrench_basic_attack_force.FloatValue * GetStoredChargeMultiplier(weapon);
	
	DHookSetReturn(hReturn, force);
    
    return MRES_Supercede;
}

//-----------------------------------------------------------------------------
// Purpose: Start big swing if we can.
//-----------------------------------------------------------------------------
void TryStartWrenchSwing(int weapon)
{
	//already do big swing or can't start
    if (GetSwingMode(weapon) != SWING_NONE || !CanStartWrenchSwing(weapon))
    {
        return;
    }

    float now = GetGameTime();

	//we are starting now (play windup anim)
    SetSwingMode(weapon, SWING_START);

    SetEntPropFloat(weapon, Prop_Data, "m_flWrenchChargeStart", now); //save swing start time here
	
	//reset other vals
    SetEntPropFloat(weapon, Prop_Data, "m_flWrenchChargeEnd", 0.0);
    SetEntProp(weapon, Prop_Data, "m_bWrenchChargedSwing", 0);

	//no vm? reset back everything
    if (!PlayWrenchSequence(weapon, SEQ_ATTACKBIG_WIND))
    {
        ResetWrenchState(weapon, false);
        return;
    }

	//start blocking other attacks
    BlockWeaponAttacks(weapon);
}

//-----------------------------------------------------------------------------
// Purpose: Release wrench swing.
//-----------------------------------------------------------------------------
void ReleaseWrenchSwing(int weapon)
{
    if (GetSwingMode(weapon) != SWING_DOING)
    {
        return;
    }

    // Freeze charge at mouse-button release, not at delayed impact.
    SetEntPropFloat(weapon, Prop_Data, "m_flWrenchChargeEnd", GetGameTime());
    SetSwingMode(weapon, SWING_RELEASE_PENDING);

    // A zero delay preserves the original immediate-swing behavior.
    if (IsReleasedSwingReady(weapon))
    {
        PerformReleasedWrenchSwing(weapon);
    }
}

//-----------------------------------------------------------------------------
// Purpose: The original charge-end timestamp doubles as the start of the
//          release delay. No additional entity field or timer is required.
//-----------------------------------------------------------------------------
bool IsReleasedSwingReady(int weapon)
{
    if (GetSwingMode(weapon) != SWING_RELEASE_PENDING)
    {
        return false;
    }

    float releasedAt = GetEntPropFloat(weapon, Prop_Data, "m_flWrenchChargeEnd");
    return GetGameTime() >= releasedAt + sv_hcad_wrench_release_delay.FloatValue;
}

//-----------------------------------------------------------------------------
// Purpose: Execute the stored heavy swing after the release delay. The saved
//          charge multiplier is preserved throughout the wait.
//-----------------------------------------------------------------------------
void PerformReleasedWrenchSwing(int weapon)
{
    if (!IsReleasedSwingReady(weapon))
    {
        return;
    }

    int owner = GetWeaponOwner(weapon);
    if (!IsValidPlayer(owner) || !IsActiveWeapon(owner, weapon))
    {
        ResetWrenchState(weapon, false);
        return;
    }

    float now = GetGameTime();

    // Mark the queued attack as consumed before calling engine code. Its hooks
    // only need m_bWrenchChargedSwing, and this also prevents reentrant double swings.
    SetSwingMode(weapon, SWING_NONE);
    SetEntProp(weapon, Prop_Data, "m_bWrenchChargedSwing", 1);
    SDKCall(g_hSwing, weapon, SWING_ATTACK_MODE_PRIMARY);
    SetEntProp(weapon, Prop_Data, "m_bWrenchChargedSwing", 0);

    // Recovery is measured from the actual hit, not from button release.
    float nextPrimary = GetEntPropFloat(weapon, Prop_Send, "m_flNextPrimaryAttack");
    float minimumRecovery = now + sv_hcad_wrench_recovery_time.FloatValue;
    float nextAttack = FloatMax(nextPrimary, minimumRecovery);

    SetEntPropFloat(weapon, Prop_Send, "m_flNextPrimaryAttack", nextAttack);
    SetEntPropFloat(weapon, Prop_Send, "m_flNextSecondaryAttack", nextAttack);
    SetEntPropFloat(weapon, Prop_Send, "m_flTimeWeaponIdle", nextAttack);
}

//-----------------------------------------------------------------------------
// Purpose: Check if we can start big swing with the attack delay.
//-----------------------------------------------------------------------------
bool CanStartWrenchSwing(int weapon)
{
    float now = GetGameTime();

    if (GetEntPropFloat(weapon, Prop_Send, "m_flNextPrimaryAttack") > now)
    {
        return false;
    }

    if (GetEntPropFloat(weapon, Prop_Send, "m_flNextSecondaryAttack") > now)
    {
        return false;
    }

    return true;
}

//-----------------------------------------------------------------------------
// Purpose: Delay attacks and idle anim time.
//-----------------------------------------------------------------------------
void BlockWeaponAttacks(int weapon)
{
    float blockedUntil = GetGameTime() + ATTACK_BLOCK_STEP;

    SetEntPropFloat(weapon, Prop_Send, "m_flNextPrimaryAttack", blockedUntil);
    SetEntPropFloat(weapon, Prop_Send, "m_flNextSecondaryAttack", blockedUntil);
    SetEntPropFloat(weapon, Prop_Send, "m_flTimeWeaponIdle", blockedUntil);
}

//-----------------------------------------------------------------------------
// Purpose: Check if windup anim finished via m_bSequenceFinished from viewmodel.
//-----------------------------------------------------------------------------
bool IsWindupFinished(int weapon)
{
    int viewModel = GetWrenchViewModel(weapon);
    return viewModel != -1
        && GetEntProp(viewModel, Prop_Data, "m_bSequenceFinished") != 0;
}

//-----------------------------------------------------------------------------
// Purpose: Play wanted anim sequence for the viewmodel.
//-----------------------------------------------------------------------------
bool PlayWrenchSequence(int weapon, int sequence)  
{
	//get a valid vm
    int viewModel = GetWrenchViewModel(weapon);  
	
	//i don't have a vm
    if (viewModel == -1)  
        return false;  
  
	//play anim
    SDKCall(g_hSendViewModelMatchingSequence, viewModel, sequence);  
    return true;  
}

//-----------------------------------------------------------------------------
// Purpose: Get weapon's viewmodel.
//-----------------------------------------------------------------------------
int GetWrenchViewModel(int weapon)
{
    int owner = GetWeaponOwner(weapon);
    if (!IsValidPlayer(owner))
    {
        return -1;
    }

    int viewModel = GetEntPropEnt(owner, Prop_Send, "m_hViewModel", 0);
    return IsValidEntity(viewModel) ? viewModel : -1;
}

//-----------------------------------------------------------------------------
// Purpose: Get charge time multiplier.
//-----------------------------------------------------------------------------
float GetStoredChargeMultiplier(int weapon)
{
    float chargeStart = GetEntPropFloat(weapon, Prop_Data, "m_flWrenchChargeStart");
    float chargeEnd = GetEntPropFloat(weapon, Prop_Data, "m_flWrenchChargeEnd");
    float chargeDuration = FloatMax(0.0, chargeEnd - chargeStart); //we limit the max time val for the dmg limit

    float fraction = chargeDuration / sv_hcad_wrench_charge_time.FloatValue;
    fraction = FloatClamp(fraction, 0.0, 1.0);

    float limit = FloatMax(1.0, sv_hcad_wrench_multiplier_limit.FloatValue);
    return 1.0 + (limit - 1.0) * fraction;
}

//-----------------------------------------------------------------------------
// Purpose: Hooks for funcs used by generic swing use it to know when they should
//			use custom values for the big swing.
//-----------------------------------------------------------------------------
bool ShouldReplaceSwingValues(int weapon)
{
    return GetEntProp(weapon, Prop_Data, "m_bWrenchChargedSwing") > 0;
}

//-----------------------------------------------------------------------------
// Purpose: Reset given wrench values back to 0.
//-----------------------------------------------------------------------------
void ResetWrenchState(int weapon, bool clearTimes)
{
    if (!IsWrench(weapon))
    {
        return;
    }

    SetSwingMode(weapon, SWING_NONE);
    SetEntProp(weapon, Prop_Data, "m_bWrenchChargedSwing", 0);

	//should we also clean timers of start/end ?
    if (clearTimes)
    {
        SetEntPropFloat(weapon, Prop_Data, "m_flWrenchChargeStart", 0.0);
        SetEntPropFloat(weapon, Prop_Data, "m_flWrenchChargeEnd", 0.0);
    }
}

//-----------------------------------------------------------------------------
// Purpose: Get current big swing mode of the weapon.
//-----------------------------------------------------------------------------
eSwingMode GetSwingMode(int weapon)
{
    int value = GetEntProp(weapon, Prop_Data, "m_iWrenchSwingMode");
    if (value < view_as<int>(SWING_NONE) || value > view_as<int>(SWING_RELEASE_PENDING))
    {
        return SWING_NONE;
    }

    return view_as<eSwingMode>(value);
}

//-----------------------------------------------------------------------------
// Purpose: Set big swing mode for the weapon.
//-----------------------------------------------------------------------------
void SetSwingMode(int weapon, eSwingMode mode)
{
    SetEntProp(weapon, Prop_Data, "m_iWrenchSwingMode", view_as<int>(mode));
}

//-----------------------------------------------------------------------------
// Purpose: Get weapon's owner.
//-----------------------------------------------------------------------------
int GetWeaponOwner(const int iWeapon)
{
    return GetEntPropEnt(iWeapon, Prop_Send, "m_hOwner");
}

//-----------------------------------------------------------------------------
// Purpose: Check if given weapon is active weapon for this client.
//-----------------------------------------------------------------------------
bool IsActiveWeapon(int iClient, int iWeapon)
{
    return GetEntPropEnt(iClient, Prop_Send, "m_hActiveWeapon") == iWeapon;
}

//-----------------------------------------------------------------------------
// Purpose: Check if given owner is valid.
//-----------------------------------------------------------------------------
bool IsValidPlayer(int iClient)
{
    return iClient >= 1 && iClient <= MaxClients;
}

//-----------------------------------------------------------------------------
// Purpose: Check if this wrench is valid.
//-----------------------------------------------------------------------------
bool IsWrench(const int iEntIndex)
{
    if (!IsValidEntity(iEntIndex))
    {
        return false;
    }

    char classname[64];
    GetEntityClassname(iEntIndex, classname, sizeof(classname));
    return StrEqual(classname, WRENCH_CLASSNAME);
}

//-----------------------------------------------------------------------------
// Purpose: Trace line and hull to find out if hit an entity we could gib.
//-----------------------------------------------------------------------------
int TraceWrenchSwing(int owner, float range, float hitPosition[3])
{
    float vstart[3];  
    float voffset[3];  
    float vangles[3];  
    float vforward[3];  
    float vend[3];  
  
    //replicates GetClientEyePosition:  
    //ClientEarPosition -> EarPosition -> EyePosition -> GetAbsOrigin() + GetViewOffset()  
    GetEntPropVector(owner, Prop_Send, "m_vecOrigin", vstart);  
    GetEntPropVector(owner, Prop_Data, "m_vecViewOffset", voffset);  
    vstart[0] += voffset[0];  
    vstart[1] += voffset[1];  
    vstart[2] += voffset[2];  
 
    GetEntPropVector(owner, Prop_Data, "m_angEyeAngles", vangles);  
  
    GetAngleVectors(vangles, vforward, NULL_VECTOR, NULL_VECTOR);  

    vend[0] = vstart[0] + vforward[0] * range;
    vend[1] = vstart[1] + vforward[1] * range;
    vend[2] = vstart[2] + vforward[2] * range;

	//trace line
    Handle trace = TR_TraceRayFilterEx(
        vstart,
        vend,
        WRENCH_TRACE_MASK_WITH_DEBRIS,
        RayType_EndPoint,
        TraceFilter_WrenchSwing,
        owner
    );

    if (TR_GetFraction(trace) < 1.0)
    {
		//get ent
        int entity = TR_GetEntityIndex(trace);
        TR_GetEndPosition(hitPosition, trace);

        delete trace;
        return entity;
    }

    delete trace;

    //melee hull 32x32x32
    trace = TR_TraceHullFilterEx(
        vstart,
        vend,
        WRENCH_HULL_MINS,
        WRENCH_HULL_MAXS,
        WRENCH_TRACE_MASK_WITH_DEBRIS,
        TraceFilter_WrenchSwing,
        owner
    );

    if (TR_GetFraction(trace) < 1.0)
    {
		//get ent
        int entity = TR_GetEntityIndex(trace);
        TR_GetEndPosition(hitPosition, trace);

        delete trace;
        return entity;
    }

    delete trace;

    hitPosition[0] = vend[0];
    hitPosition[1] = vend[1];
    hitPosition[2] = vend[2];

    return -1;
}

//-----------------------------------------------------------------------------
// Purpose: Filter for normal swing traceline to find a prop with debris collision.
//-----------------------------------------------------------------------------
public bool TraceFilter_WrenchSwingWithDebris(int entity, int contentsMask, any owner)
{
    if (entity == owner)
    {
        return false;
    }

    if (!HasEntProp(entity, Prop_Send, "m_CollisionGroup") || 
		GetEntProp(entity, Prop_Send, "m_CollisionGroup") != COLLISION_GROUP_DEBRIS)
    {
        return true;
    }
	
	char classname[64];
    GetEntityClassname(entity, classname, sizeof(classname));

    bool bIsPropWithDebrisFlag = (StrEqual(classname, "prop_ragdoll") || strncmp(classname, "prop_physics", 12) == 0);

    return bIsPropWithDebrisFlag;
}

//-----------------------------------------------------------------------------
// Purpose: Filter for big swing traceline, ignore the player owner.
//-----------------------------------------------------------------------------
public bool TraceFilter_WrenchSwing(int iEntIndex, int icontentsMask, any owner)
{
    return iEntIndex != owner;
}

float FloatClamp(float value, float minimum, float maximum)
{
    if (value < minimum)
    {
        return minimum;
    }

    if (value > maximum)
    {
        return maximum;
    }

    return value;
}

float FloatMax(float first, float second)
{
    return first > second ? first : second;
}
