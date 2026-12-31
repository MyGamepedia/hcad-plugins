#pragma newdecls required
#pragma semicolon 1

#include <sourcemod>
#include <sdkhooks>
#include <sdktools>
#include <sdktools_functions>
#include <dhooks>
#define STUDIO_HDR_GAMEDATA "xenbase.games"
#include <alienmario/studio_hdr>

// These are caps bits to indicate what an object's capabilities (currently used for +USE, save/restore and level transitions)
#define		FCAP_MUST_SPAWN				0x00000001		// Spawn after restore
#define		FCAP_ACROSS_TRANSITION		0x00000002		// should transfer between transitions 
// UNDONE: This will ignore transition volumes (trigger_transition), but not the PVS!!!
#define		FCAP_FORCE_TRANSITION		0x00000004		// ALWAYS goes across transitions
#define		FCAP_NOTIFY_ON_TRANSITION	0x00000008		// Entity will receive Inside/Outside transition inputs when a transition occurs

#define		FCAP_IMPULSE_USE			0x00000010		// can be used by the player
#define		FCAP_CONTINUOUS_USE			0x00000020		// can be used by the player
#define		FCAP_ONOFF_USE				0x00000040		// can be used by the player
#define		FCAP_DIRECTIONAL_USE		0x00000080		// Player sends +/- 1 when using (currently only tracktrains)
// NOTE: Normally +USE only works in direct line of sight.  Add these caps for additional searches
#define		FCAP_USE_ONGROUND			0x00000100
#define		FCAP_USE_IN_RADIUS			0x00000200
#define		FCAP_SAVE_NON_NETWORKABLE	0x00000400

#define		FCAP_MASTER					0x10000000		// Can be used to "master" other entities (like multisource)
#define		FCAP_WCEDIT_POSITION		0x40000000		// Can change position and update Hammer in edit mode
#define		FCAP_DONT_SAVE				0x80000000		// Don't save this

#define MAX_FORMAT 256

#define HCAD_DAMAGE_FORCE_FALLBACK_MASS 1.0
#define HCAD_DAMAGE_FORCE_MIN_MASS 		0.001


// Black Mesa clamps excessive ragdoll/gib force to avoid IVP instability.
// Keep the same force-length ceiling before converting it to velocity.
#define HCAD_DAMAGE_FORCE_LIMIT 65536.0

Address g_EntityCollisionHash;

DynamicHook hkBaseEntityEvent_Killed;
DynamicHook hkBasEntityObjectCaps;
DynamicHook hkPropBreakableRagdollInitRagdoll;
DynamicHook hkBlackMesaBaseDetonatorExplode;
DynamicHook hkBaseEntityAcceptInput;
DynamicHook hkBaseEntityUpdateOnRemove;

Handle g_pPrecache = null;
Handle g_pIsNPC = null;
Handle g_pRemoveAllPairsForObject = null;

ConVar sv_hcad_ragdolls_force_ai_serverragdoll;
ConVar sv_hcad_ragdolls_force_ai_servergib;
ConVar sv_hcad_ragdolls_remove_entity_trigger_serverragdoll;
ConVar sv_hcad_ragdolls_force_ai_radius;
ConVar sv_hcad_ragdolls_no_headcrab_baby_serverragdoll_force;
ConVar sv_hcad_ragdolls_create_by_enumeration;
ConVar sv_hcad_ragdolls_debug;
ConVar sv_hcad_ragdolls_melee_gib_chance;
ConVar sv_hcad_ragdolls_tau_push;
ConVar sv_hcad_ragdolls_max_server_corpses_per_explosion;

ConVar bm_gib_on_health_below;

int g_bBloodPool = false;
int g_bForceNoServerRagdoll = false;
int g_bExplosionInFrame = false;

// Shared budget for one synchronous CBlackMesaBaseDetonator::Explode chain.
// Nested chain explosions use the same budget.
int g_iDetonatorExplosionDepth = 0;
int g_iServerCorpsesThisExplosion = 0;

// Saved only for the duration of CBaseCombatCharacter::OnTakeDamage().
// Event_Killed runs before SDKHook_OnTakeDamagePost, so it can consume the
// velocity and the post hook then clears it. Per-entity storage also makes
// nested or simultaneous damage processing safe.
float g_vecPendingDeathVelocity[3] = { 0.0, 0.0, 0.0 };

public Plugin myinfo = {
    name = "[HCAD] Server Ragdolls",
    author = "MyGamepedia",
    description = "Custom server ragdoll system.",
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

//-----------------------------------------------------------------------------
// Purpose: Preper SDKCalls.
//-----------------------------------------------------------------------------
void InitSDKCalls(GameData hGameConfig)
{
    char szPreache[] = "CBaseEntity::Precache";

    StartPrepSDKCall(SDKCall_Entity);
    if (!PrepSDKCall_SetFromConf(hGameConfig, SDKConf_Virtual, szPreache))
    {
        SetFailState("Could not obtain gamedata offset %s", szPreache);
    }
	else
	{
		if (!(g_pPrecache = EndPrepSDKCall())) SetFailState("Could not prep SDK call %s", szPreache);
	}
	
	char szIsNpc[] = "CBaseEntity::IsNPC";
	StartPrepSDKCall(SDKCall_Entity);
	if (!PrepSDKCall_SetFromConf(hGameConfig, SDKConf_Virtual, szIsNpc))
		LogMessage("Could not obtain gamedata offset %s", szIsNpc);
	else
	{
		PrepSDKCall_SetReturnInfo(SDKType_Bool, SDKPass_Plain);
		if (!(g_pIsNPC = EndPrepSDKCall())) SetFailState("Could not prep SDK call %s", szIsNpc);
	}
	
    StartPrepSDKCall(SDKCall_Raw);
	// The Itanium ABI adds a second destructor ahead of the pair operations.
	if ( !PrepSDKCall_SetFromConf( hGameConfig, SDKConf_Virtual, "RemoveAllPairsForObject" ) )
	{
		SetFailState( "Missing RemoveAllPairsForObject slot" );
	}
    PrepSDKCall_AddParameter(SDKType_Address, SDKPass_Plain);
    g_pRemoveAllPairsForObject = EndPrepSDKCall();
    if (g_pRemoveAllPairsForObject == null)
        SetFailState("Could not prep SDK call RemoveAllPairsForObject");
}

//-----------------------------------------------------------------------------
// Purpose: Init stuff.
//-----------------------------------------------------------------------------
public void OnPluginStart()
{
    GameData gameConfig = LoadGameConfigFile("xenbase.games");
    if (gameConfig == null)
    {
        SetFailState("Failed to load gamedata: xenbase.games.txt");
    }

    InitSDKCalls(gameConfig);

    LoadDHookVirtual(gameConfig, hkBasEntityObjectCaps,"CBaseEntity::ObjectCaps");
	LoadDHookVirtual(gameConfig, hkBaseEntityEvent_Killed,"CBaseEntity::Event_Killed");
	LoadDHookVirtual(gameConfig, hkPropBreakableRagdollInitRagdoll, "CPropBreakableRagdoll::InitRagdoll");
	LoadDHookVirtual(gameConfig, hkBlackMesaBaseDetonatorExplode, "CBlackMesaBaseDetonator::Explode");
	LoadDHookVirtual(gameConfig, hkBaseEntityAcceptInput, "CBaseEntity::AcceptInput");
	LoadDHookVirtual(gameConfig, hkBaseEntityUpdateOnRemove, "CBaseEntity::UpdateOnRemove");
	
    g_EntityCollisionHash = gameConfig.GetAddress("g_EntityCollisionHash");

    if (g_EntityCollisionHash == Address_Null)
	{
        SetFailState("CANNOT RESOLVE g_EntityCollisionHash POINTER SLOT!!!");
	}
	
    delete gameConfig;

    sv_hcad_ragdolls_force_ai_serverragdoll = CreateConVar(
        "sv_hcad_ragdolls_force_ai_serverragdoll",
        "1.0",
        "Force server ragdolls for NPCs.",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        1.0
    );

    sv_hcad_ragdolls_force_ai_servergib = CreateConVar(
        "sv_hcad_ragdolls_force_ai_servergib",
        "1.0",
        "Force server gibs for NPCs.",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        1.0
    );

    sv_hcad_ragdolls_remove_entity_trigger_serverragdoll = CreateConVar(
        "sv_hcad_ragdolls_remove_entity_trigger_serverragdoll",
        "1.0",
        "Remove trigger_serverragdoll entity to avoid NPCs losing server ragdoll creation,",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        1.0
    );
	
	sv_hcad_ragdolls_no_headcrab_baby_serverragdoll_force = CreateConVar(
        "sv_hcad_ragdolls_no_headcrab_baby_serverragdoll_force",
        "0.0",
        "If enabled, npc_headcrab_baby entity will never use server ragdolls to avoid performance issues.",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        1.0
    );
	
	sv_hcad_ragdolls_force_ai_radius = CreateConVar(
        "sv_hcad_ragdolls_force_ai_radius",
        "500.0",
        "Radius to search other entities in to create server ragdoll if found at least one.",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        9999.0
    );
	
	sv_hcad_ragdolls_create_by_enumeration = CreateConVar(
        "sv_hcad_ragdolls_create_by_enumeration",
        "0.0",
        "Should we create client ragdolls if nothing in the radius ?",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        1.0
    );
	
	sv_hcad_ragdolls_debug = CreateConVar(
        "sv_hcad_ragdolls_debug",
        "0.0",
        "Create debug rings.",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        1.0
    );
	
	sv_hcad_ragdolls_melee_gib_chance = CreateConVar(
		"sv_hcad_ragdolls_melee_gib_chance",
		"15",
		"Chance of melee weapon gibbing ragdoll on hit.",
		0,
		true, 
		0.0, 
		true, 
		100.0
	);
	
	sv_hcad_ragdolls_tau_push = CreateConVar(
		"sv_hcad_ragdolls_tau_push", 
		"2",
		"Push scale fix with tau cannon damage.", 
		0,
		true,
		0.0,
		true,
		1000.0);
		
	//can't recommend anything more than 8
	sv_hcad_ragdolls_max_server_corpses_per_explosion = CreateConVar(
		"sv_hcad_ragdolls_max_server_corpses_per_explosion",
		"8",
		"Maximum number of forced server corpses created by one detonator explosion chain.",
		FCVAR_NOTIFY,
		true,
		0.0,
		true,
		16.0
	);
	
	bm_gib_on_health_below = FindConVar("bm_gib_on_health_below");
}

//-----------------------------------------------------------------------------
// Purpose: Hook ragdolls creatiion.
//-----------------------------------------------------------------------------
public void OnEntityCreated(int entity, const char[] classname) 
{
	if (StrEqual(classname, "prop_ragdoll"))
	{
		DHookEntity(hkBasEntityObjectCaps, true, entity, _, Hook_RagdollObjectCapsPost);
		//DHookEntity(hkBaseEntityAcceptInput, false, entity, _, Hook_RagdollAcceptInput);
		DHookEntity(hkBaseEntityUpdateOnRemove, false, entity, _, Hook_RagdollUpdateOnRemove);
		
		//ragdolls don't use spawn, this is what spawns a ragdoll
		DHookEntity(hkPropBreakableRagdollInitRagdoll, true, entity, _, Hook_RagdollInitRagdollPost);
		
		SDKHook(entity, SDKHook_OnTakeDamage, Hook_RagdollOnTakeDamage);
		
		return;
	}
	else if (strncmp(classname, "prop_ragdoll", 12) == 0)
	{
		DHookEntity(hkBaseEntityUpdateOnRemove, false, entity, _, Hook_RagdollUpdateOnRemove);
		return;
	}
	
	//these use CBlackMesaBaseDetonator::Explode for explosion
	else if (StrEqual(classname, "grenade_apache_rpg")   ||
		StrEqual(classname, "grenade_bolt")         ||
		StrEqual(classname, "grenade_frag")         ||
		StrEqual(classname, "grenade_mortar")       ||
		StrEqual(classname, "grenade_mortar_large") ||
		StrEqual(classname, "grenade_mortar_small") ||
		StrEqual(classname, "grenade_mp5_contact")  ||
		StrEqual(classname, "grenade_rpg")          ||
		StrEqual(classname, "grenade_satchel")      ||
		StrEqual(classname, "grenade_tank_shell")   ||
		StrEqual(classname, "grenade_tow")          ||
		StrEqual(classname, "grenade_tripmine"))
	{
		DHookEntity(hkBlackMesaBaseDetonatorExplode, false, entity, _, Hook_DetonatorExplodePre);
		DHookEntity(hkBlackMesaBaseDetonatorExplode, true, entity, _, Hook_DetonatorExplodePost);
		return;
	}
	
	else if (StrEqual(classname, "trigger_serverragdoll"))
	{
		SDKHook(entity, SDKHook_Spawn, Hook_TriggerServerRagdollSpawn);
		return;
	}
	
	bool bIsNpc = SDKCall(g_pIsNPC, entity);
	
	if (!bIsNpc)
		return;
		
	//protozoan is a big no no, sniper uses other way to create ragdoll
	if (StrEqual(classname, "npc_protozoan") || StrEqual(classname, "npc_sniper"))
		return;
		
	//gonarch kids is a big no no unless wanted
	//the reason is perf hit in gonarch battle
	else if (StrEqual(classname, "npc_headcrab_baby"))
	{
		if (!sv_hcad_ragdolls_no_headcrab_baby_serverragdoll_force.BoolValue)
			return;
	}
	
	//no need
	else if (sv_hcad_ragdolls_create_by_enumeration.BoolValue)
	{
		if (strncmp(classname, "npc_barnacle", 12) == 0		||
			StrEqual(classname, "npc_beneathticle")		  	||
			StrEqual(classname, "npc_xen_")		   	  		||
			strncmp(classname, "npc_xen_", 8) == 0			||
			StrEqual(classname, "npc_snark")		   		||
			StrEqual(classname, "npc_puffballfungus")		||
			strncmp(classname, "npc_plantlight", 14) == 0	||
			StrEqual(classname, "npc_houndeye_suicide")		||
			StrEqual(classname, "npc_abrams")				||
			StrEqual(classname, "npc_apache")				||
			StrEqual(classname, "npc_lav")					||
			strncmp(classname, "npc_sentry", 10) == 0)
			return;
	}
	
	DHookEntity(hkBaseEntityEvent_Killed, false, entity, _, Hook_BaseCombatCharacterEventKilled);
	DHookEntity(hkBaseEntityEvent_Killed, true, entity, _, Hook_BaseCombatCharacterEventKilledPost);
	
	SDKHook(entity, SDKHook_OnTakeDamage, Hook_BaseCombatCharacterOnTakeDamage);
	SDKHook(entity, SDKHook_OnTakeDamagePost, Hook_BaseCombatCharacterOnTakeDamagePost);
}

//-----------------------------------------------------------------------------
// Purpose:
//-----------------------------------------------------------------------------
public MRESReturn Hook_RagdollInitRagdollPost(int iEntIndex)
{
	//this ragdoll created by npc? create blood pool
	if (g_bBloodPool)
	{
		SetEntityCollisionGroup(iEntIndex, 1);
		AcceptEntityInput(iEntIndex, "AllowBloodPool");
	}
	
	//call precache for spawned ragdoll so it can gib
	//always call after blood pool, the input prevents gib
	SDKCall(g_pPrecache, iEntIndex);
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Allow level transitions for ragdolls.
//-----------------------------------------------------------------------------
public MRESReturn Hook_RagdollObjectCapsPost(int iEntIndex, DHookReturn hReturn)  
{  
    hReturn.Value = (hReturn.Value & ~FCAP_DONT_SAVE) | FCAP_ACROSS_TRANSITION;  
    return MRES_Override;   
}

//-----------------------------------------------------------------------------
// Purpose: There is a crazy bug when a single ragdoll fall through floors rarely.
//			Turns out, it's because prop_ragdoll_attached get specific collision rules, 
//			no collision for worldspawn, npc_barnacle, npc_barnacle_tongue_tip.
//			Done using g_EntityCollisionHash, but prop_ragdoll_attached never clear these rules,
//			so there is a chance that other ragdoll will get prop_ragdoll_attached's slots 
//			and will use these collision rules.
//			The fix is to clean the rules manually.
//-----------------------------------------------------------------------------
public MRESReturn Hook_RagdollUpdateOnRemove(int iEntIndex)
{
	Address hash = LoadAddressFromAddress(g_EntityCollisionHash);
	
	if (hash == Address_Null)
	{
		return MRES_Ignored;
	}
	
	Address pEnt = GetEntityAddress(iEntIndex); //we need object pointer, cuz RemoveAllPairsForObject use void*
	
	SDKCall(g_pRemoveAllPairsForObject, hash, pEnt); //clear collision rules for the main object

	//get ragdoll physics objects count from this var
	int iRagdollListCount = GetEntProp(iEntIndex, Prop_Data, "m_ragdoll.listCount");
	
	char szObjectName[MAX_FORMAT];
	int offset;
	Address pobject;
	
	for (int i = 1; i < iRagdollListCount; i++)
	{
		//form name (1-23)
		Format(szObjectName, sizeof(szObjectName), "m_ragdoll.list[%d].pObject", i);
		
		offset = FindDataMapInfo(iEntIndex, szObjectName); //get offset for this datamap field so we can get pointer directly
		
		pobject = LoadAddressFromAddress(pEnt + offset); //get the pointer by offset value
		
		if (pobject != Address_Null)  
		{  
			SDKCall(g_pRemoveAllPairsForObject, hash, pobject); //clear collision rules
		}  
	}
	
	offset = FindDataMapInfo(iEntIndex, "m_pPhysicsObject"); //m_ragdoll.list[0].pObject stored here
	pobject = LoadAddressFromAddress(pEnt + offset);
	
	if (pobject != Address_Null)  
	{  
		SDKCall(g_pRemoveAllPairsForObject, hash, pobject);
	} 
	
	
	return MRES_Ignored;
}

public MRESReturn Hook_RagdollAcceptInput(int iEntIndex, DHookReturn hReturn, DHookParam hParams)
{
	//skip in case if input name is nullprt
	if (DHookIsNullParam(hParams, 1))
	{
		PrintToChatAll("NO");
		DHookSetReturn(hReturn, true);
		return MRES_Ignored;
	}

	//get input name
	char szInputName[MAX_FORMAT];
	DHookGetParamString(hParams, 1, szInputName, sizeof(szInputName));



	//==================================================
	//ApplyCrowbarCollision input (CUSTOM INPUT), sets collision that melee weapons can hit.
	//==================================================
	if (strcmp(szInputName, "ApplyCrowbarCollision", false) == 0)
	{
		SetEntProp(iEntIndex, Prop_Send, "m_CollisionGroup", 3);
		
		DHookSetReturn(hReturn, true);
		return MRES_Supercede;
	}

	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Custom damage logic for ragdolls.
//-----------------------------------------------------------------------------
public Action Hook_RagdollOnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damagetype,  
                                       int &weapon, float damageForce[3], float damagePosition[3])  
{  
    char clssname[64];  
    GetEntityClassname(inflictor, clssname, sizeof(clssname));  
	
	int iHealth = GetEntProp(victim, Prop_Data, "m_iHealth");
	
	int iMeleeGibChance = sv_hcad_ragdolls_melee_gib_chance.IntValue;
	
    // Crowbar: chance to convert to blast with doubled force  
    if (GetRandomInt(1, 100) <= iMeleeGibChance)  
    {  
		if (strcmp(clssname, "weapon_wrench") == 0 || strcmp(clssname, "weapon_knife") == 0 || strcmp(clssname, "weapon_crowbar") == 0)
		{
			damagetype = DMG_BLAST;
			float dmgforce[3];  
			dmgforce[0] = damageForce[0] * 2;  
			dmgforce[1] = damageForce[1] * 2;  
			dmgforce[2] = damageForce[2] * 2;  
			damageForce = dmgforce;
		}		
    } 
	
	if (damagetype == (DMG_BULLET | DMG_BUCKSHOT | DMG_NEVERGIB) && float(iHealth) - damage * 2 <= bm_gib_on_health_below.FloatValue)
	{
		damagetype = DMG_BLAST;
		float dmgforce[3];  
		dmgforce[0] = damageForce[0] * 2;  
		dmgforce[1] = damageForce[1] * 2;  
		dmgforce[2] = damageForce[2] * 2;  
		damageForce = dmgforce;
	}
  
    // Tau/gauss cannon: scale push force  
    else if (damagetype == (DMG_SHOCK | DMG_ENERGYBEAM | DMG_NEVERGIB) || damagetype == (DMG_SHOCK | DMG_ENERGYBEAM))  
    {
		float flTauPush = sv_hcad_ragdolls_tau_push.FloatValue;
        float dmgforce[3];  
        dmgforce[0] = damageForce[0] * flTauPush + 0.5;  
        dmgforce[1] = damageForce[1] * flTauPush + 0.5;  
        dmgforce[2] = damageForce[2] * flTauPush + 0.5;  
        damageForce = dmgforce;  
    } 
  
    /*// Random gib on any damage (excluding crush types)  
    if (GetConVarBool(g_raggibany) && GetRandomInt(1, 100) <= GetConVarInt(g_raggibanychance)  
        && damagetype != (DMG_CRUSH | DMG_NEVERGIB) && damagetype != DMG_CRUSH)  
    {  
        damagetype = DMG_BLAST;  
        float dmgforce[3];  
        dmgforce[0] = damageForce[0] * 2;  
        dmgforce[1] = damageForce[1] * 2;  
        dmgforce[2] = damageForce[2] * 2;  
        damageForce = dmgforce;  
    } */
  
    // Heavy crush: apply alwaysgib with random upward force (not from another ragdoll)  
    if (damagetype == DMG_CRUSH && damage >= 5000 && !StrEqual(clssname, "prop_ragdoll"))  
    {  
        float randfloat[3];  
        randfloat[0] = GetRandomFloat(-700.0, 700.0);  
        randfloat[1] = GetRandomFloat(-700.0, 700.0);  
        randfloat[2] = GetRandomFloat(0.0, 400.0);  
        SDKHooks_TakeDamage(victim, 0, 0, 10.0, DMG_ALWAYSGIB, -1, randfloat, damagePosition, false);  
    }  
  
    //remap generic to blast so tripmine it can gib ragdolls
    else if (damagetype == DMG_GENERIC && StrEqual(clssname, "grenade_tripmine"))  
    {  
        damagetype = DMG_BLAST;  
    }  
  
    // Acid: remap to nerve gas  
    else if (damagetype == DMG_ACID)  
    {  
        damagetype = DMG_NERVEGAS;  
    }  
  
    return Plugin_Changed;  
}

//-----------------------------------------------------------------------------
// Purpose: Damage logic changes before this NPC die.
//-----------------------------------------------------------------------------
public Action Hook_BaseCombatCharacterOnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damagetype,  
												   int &weapon, float damageForce[3], float damagePosition[3])  
{
	if (sv_hcad_ragdolls_debug.BoolValue)
		PrintToServer("dmg type %d dmg val %2.f", damagetype, damage);

	int iHealth = GetEntProp(victim, Prop_Data, "m_iHealth");
	
	//not going to die
	if (iHealth > damage)
		return Plugin_Continue;
		
	if (damagetype == DMG_GENERIC)
	{
		char szClassname[64];  
		GetEntityClassname(inflictor, szClassname, sizeof(szClassname));
		
		//fix npc never gib because of wrong dmg type for tripmine
		if (StrEqual(szClassname, "grenade_tripmine"))
		{
			damagetype = DMG_BLAST;
		}
	}
	else if (damagetype == 9728) //very likely a gluon gun, don't check the classname
	{
		g_bForceNoServerRagdoll = true;
	}
	else if (damagetype == (DMG_BULLET | DMG_BUCKSHOT | DMG_NEVERGIB) && (float(iHealth) - damage) - damage <= bm_gib_on_health_below.FloatValue)
	{
		//there is no proper way to find out what attack was used to deal the damange, use custom field
		if (GetEntProp(inflictor, Prop_Data, "m_iLastFiredButton") == 2)
		{
			SetEntProp(victim, Prop_Data, "m_bForceServerGibs", 1);
			g_bForceNoServerRagdoll = true;	//using both gibs and ragdoll will prevent gibs
			damagetype &= ~DMG_NEVERGIB;
		}
	}
	
	//now we should scale force unless we don't want
	if (g_bForceNoServerRagdoll)
		return Plugin_Changed;
	
	//do not restore the old unlimited-force behaviour that could crash IVP.
	float forceLength = GetVectorLength(damageForce);
	if (forceLength > HCAD_DAMAGE_FORCE_LIMIT && forceLength > 0.0)
	{
		ScaleVector(damageForce, HCAD_DAMAGE_FORCE_LIMIT / forceLength);
	}

	float currentVelocity[3];
	GetEntPropVector(victim, Prop_Data, "m_vecAbsVelocity", currentVelocity);
	
	float flNPCMass = HCAD_DAMAGE_FORCE_FALLBACK_MASS;
	
	char model[PLATFORM_MAX_PATH];
    GetEntPropString(victim, Prop_Data, "m_ModelName", model, sizeof(model));

    StudioHdr studioHdr = StudioHdr(model);
    if (studioHdr.valid)
	{
		float flmass = studioHdr.mass;
		
		if (flmass > HCAD_DAMAGE_FORCE_MIN_MASS)
		{
			flNPCMass = flmass;
		}
		else
		{
			PrintToServer("NO VALID MASS TO CALC DMG FORCE (%.6f)", flmass);
		}
	}
	
	ScaleVector(damageForce, 1.0 / flNPCMass);

	g_vecPendingDeathVelocity[0] = currentVelocity[0] + damageForce[0];
	g_vecPendingDeathVelocity[1] = currentVelocity[1] + damageForce[1];
	g_vecPendingDeathVelocity[2] = currentVelocity[2] + damageForce[2];
	
	return Plugin_Changed;
}

//-----------------------------------------------------------------------------
// Purpose: Reset some vals after dmg logic done.
//-----------------------------------------------------------------------------
public Action Hook_BaseCombatCharacterOnTakeDamagePost(int victim, int &attacker, int &inflictor, float &damage, int &damagetype,  
													   int &weapon, float damageForce[3], float damagePosition[3])
{
	if (g_bForceNoServerRagdoll)
		g_bForceNoServerRagdoll = false;

	if (g_vecPendingDeathVelocity[0] != 0.0)
	{
		g_vecPendingDeathVelocity[0] = 0.0;
		g_vecPendingDeathVelocity[1] = 0.0;
		g_vecPendingDeathVelocity[2] = 0.0;
	}
		
	return Plugin_Continue;
}
													  

//-----------------------------------------------------------------------------
// Purpose: Should this NPC create a server ragdoll ?
//-----------------------------------------------------------------------------
public MRESReturn Hook_BaseCombatCharacterEventKilled(int iEntIndex)  
{
	if (g_bForceNoServerRagdoll)
		return MRES_Ignored;
	
	//it's better to keep it disabled for now as the mod has crazy details amount
	//so it end up yes 95% of the time
	if (!sv_hcad_ragdolls_create_by_enumeration.BoolValue)
	{
		if (TryEnableServerCorpse(iEntIndex))
		{
			g_bBloodPool = true; //next created ragdoll is an NPC corpse
			
			if (g_vecPendingDeathVelocity[0] != 0.0)
			{
				TeleportEntity(iEntIndex, NULL_VECTOR, NULL_VECTOR, g_vecPendingDeathVelocity);
			}
		}

		return MRES_Ignored;
	}

	
	float pos[3];  
	GetEntPropVector(iEntIndex, Prop_Data, "m_vecAbsOrigin", pos);
	
	float flRadius = sv_hcad_ragdolls_force_ai_radius.FloatValue;

	TR_EnumerateEntitiesSphere(pos, flRadius, PARTITION_SOLID_EDICTS, FindEntityToCollide, iEntIndex);
	
	if (g_vecPendingDeathVelocity[0] != 0.0)
	{
		TeleportEntity(iEntIndex, NULL_VECTOR, NULL_VECTOR, g_vecPendingDeathVelocity);
	}
	
	if (sv_hcad_ragdolls_debug.BoolValue)
	{
		DrawDebugSphere(pos, flRadius);
	}
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Blood pool prevent for none npc ragdolls.
//-----------------------------------------------------------------------------
public MRESReturn Hook_BaseCombatCharacterEventKilledPost(int iEntIndex)  
{
	if (g_bBloodPool)
		g_bBloodPool = false; //next ragdoll should not do blood pool
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Start one synchronous detonator explosion context.
// Nested detonations share the same corpse budget, since their RadiusDamage
// calls happen inside the same call chain and contribute to the same hitch.
//-----------------------------------------------------------------------------
public MRESReturn Hook_DetonatorExplodePre(int iEntIndex, DHookParam hParams)
{
	if (!g_bExplosionInFrame)
    {
        g_bExplosionInFrame = true;
        RequestFrame(Hook_DetonatorExplodeNextFrameReset);
    }
	
    if (g_iDetonatorExplosionDepth == 0)
    {
        g_iServerCorpsesThisExplosion = 0;
    }

    g_iDetonatorExplosionDepth++;

    if (sv_hcad_ragdolls_debug.BoolValue)
    {
        PrintToServer("[HCAD ragdolls] Explode pre: ent=%d depth=%d", iEntIndex, g_iDetonatorExplosionDepth);
    }

    return MRES_Ignored;
}

public void Hook_DetonatorExplodeNextFrameReset()
{
	//g_iServerCorpsesThisFrame = 0;
	g_bExplosionInFrame = false;
}

//-----------------------------------------------------------------------------
// Purpose: Finish one synchronous detonator explosion context.
//-----------------------------------------------------------------------------
public MRESReturn Hook_DetonatorExplodePost(int iEntIndex, DHookParam hParams)
{
    if (g_iDetonatorExplosionDepth > 0)
    {
        g_iDetonatorExplosionDepth--;
    }

    if (g_iDetonatorExplosionDepth == 0)
    {
        if (sv_hcad_ragdolls_debug.BoolValue)
        {
            PrintToServer("[HCAD ragdolls] Explosion finished: server corpses=%d", g_iServerCorpsesThisExplosion);
        }

        g_iServerCorpsesThisExplosion = 0;
    }

    return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Entity trigger_serverragdoll is not allowed if we use server ragdolls, remove.
//-----------------------------------------------------------------------------
public void Hook_TriggerServerRagdollSpawn(int iEntIndex)
{
	if (!sv_hcad_ragdolls_remove_entity_trigger_serverragdoll.BoolValue)
		return;
	
	AcceptEntityInput(iEntIndex, "Kill");
}

//-----------------------------------------------------------------------------
// Purpose: Enable a forced server corpse if the current explosion still has
// budget. Returns true only when the fields were enabled for this NPC.
//-----------------------------------------------------------------------------
bool TryEnableServerCorpse(int iEntIndex)
{
	bool bRagdoll = sv_hcad_ragdolls_force_ai_serverragdoll.BoolValue;
	bool bGib = sv_hcad_ragdolls_force_ai_servergib.BoolValue;

	if (!bRagdoll && !bGib)
	{
		return false;
	}

	if (g_iDetonatorExplosionDepth > 0)
	{
		int iLimit = sv_hcad_ragdolls_max_server_corpses_per_explosion.IntValue;

		if (g_iServerCorpsesThisExplosion >= iLimit)
		{
			// Explicitly force the original client corpse path for over-budget NPCs.
			SetEntProp(iEntIndex, Prop_Data, "m_bForceServerRagdoll", 0);
			SetEntProp(iEntIndex, Prop_Data, "m_bForceServerGibs", 0);

			if (sv_hcad_ragdolls_debug.BoolValue)
			{
				PrintToServer(
					"[HCAD ragdolls] NPC %d uses client corpse: explosion limit %d reached",
					iEntIndex,
					iLimit
				);
			}

			return false;
		}

		g_iServerCorpsesThisExplosion++;

		if (sv_hcad_ragdolls_debug.BoolValue)
		{
			PrintToServer(
				"[HCAD ragdolls] NPC %d uses server corpse %d/%d",
				iEntIndex,
				g_iServerCorpsesThisExplosion,
				iLimit
			);
		}
	}

	SetEntProp(iEntIndex, Prop_Data, "m_bForceServerRagdoll", bRagdoll);
	SetEntProp(iEntIndex, Prop_Data, "m_bForceServerGibs", bGib);
	return true;
}


//-----------------------------------------------------------------------------
// Purpose: Set server ragdoll states for entity.
// Output:	True to continue, false to stop checking ents around the NPC. 
//-----------------------------------------------------------------------------
bool FindEntityToCollide(int iHitTarget, int iEntIndex)  
{
	if (!IsValidEntity(iHitTarget))
		return true;
	
    char classname[64];  
    if (!GetEntityClassname(iHitTarget, classname, sizeof(classname)))  
        return true; // no classname, keep going
  
    bool matches =  
        StrContains(classname, "func_")         == 0 ||  
        StrContains(classname, "prop_")         == 0 ||  
        StrContains(classname, "grenade_")      == 0 ||  
        StrContains(classname, "item_")         == 0;  
  
    if (!matches)
		return true;
		
	bool bRagdoll = sv_hcad_ragdolls_force_ai_serverragdoll.BoolValue;
	bool bGib = sv_hcad_ragdolls_force_ai_servergib.BoolValue;
	
	SetEntProp(iEntIndex, Prop_Data, "m_bForceServerRagdoll", bRagdoll);
	SetEntProp(iEntIndex, Prop_Data, "m_bForceServerGibs", bGib); 
  
    return false; //return false to stop early  
}

//-----------------------------------------------------------------------------
// Purpose: Display rings around killed NPC (debug goals).
//-----------------------------------------------------------------------------
void DrawDebugSphere(const float center[3], float radius, float life = 5.0, int rings = 8)  
{
	int ibeamtexture = PrecacheModel("materials/sprites/laser.vmt");
  
    int color[4] = {255, 0, 0, 200};  
  
    for (int i = 0; i <= rings; i++)  
    {  
        float t        = float(i) / float(rings);   // 0.0 -> 1.0  
        float h        = radius * (2.0 * t - 1.0);  // -radius -> +radius  
        float ringR    = SquareRoot(radius * radius - h * h);  
  
        if (ringR < 1.0)  
            continue;  
  
        float pos[3];  
        pos[0] = center[0];  
        pos[1] = center[1];  
        pos[2] = center[2] + h;  
  
        TE_SetupBeamRingPoint(pos, ringR, ringR + 0.1, ibeamtexture, ibeamtexture,  
            0, 1, life, 2.0, 0.0, color, 0, 0);  
        TE_SendToAll();  
    }  
}