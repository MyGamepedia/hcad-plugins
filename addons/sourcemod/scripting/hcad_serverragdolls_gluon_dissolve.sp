#pragma newdecls required
#pragma semicolon 1

#include <sourcemod>
#include <sdkhooks>
#include <sdktools>
#include <sdktools_functions>
#include <dhooks>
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
#define HCAD_DAMAGE_FORCE_MIN_MASS 0.001

// Black Mesa clamps excessive ragdoll/gib force to avoid IVP instability.
// Keep the same force-length ceiling before converting it to velocity.
#define HCAD_DAMAGE_FORCE_LIMIT 65536.0

// Gluon kill damage in Black Mesa: DMG_SONIC | DMG_ENERGYBEAM | DMG_ALWAYSGIB.
// The client uses dissolve type 6 for the gluon disintegration pieces.
#define HCAD_DMG_GLUON (DMG_SONIC | DMG_ENERGYBEAM | DMG_ALWAYSGIB)
#define HCAD_GLUON_DISSOLVE_TYPE 6

DynamicHook hkBaseEntityEvent_Killed;
DynamicHook hkBasEntityObjectCaps;
DynamicHook hkPropBreakableRagdollInitRagdoll;
DynamicHook hkBlackMesaBaseDetonatorExplode;
DynamicHook hkBaseEntityAcceptInput;

Handle g_pPrecache = null;
Handle g_pIsNPC = null;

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

int g_bBloodPool = false;
int g_bForceNoServerRagdoll = false;

// Shared budget for one synchronous CBlackMesaBaseDetonator::Explode chain.
// Nested chain explosions use the same budget.
int g_iDetonatorExplosionDepth = 0;
int g_iServerCorpsesThisExplosion = 0;

// Saved only for the duration of CBaseCombatCharacter::OnTakeDamage().
// Event_Killed runs before SDKHook_OnTakeDamagePost, so it can consume the
// velocity and the post hook then clears it. Per-entity storage also makes
// nested or simultaneous damage processing safe.
float g_vecPendingDeathVelocity[3] = { 0.0, 0.0, 0.0 };

// True only while the current synchronous damage/death chain is expected to
// create gluon-disintegration server pieces. OnEntityCreated uses this as a
// cheap and precise marker for pieces created by that chain.
bool g_bDissolve = false;
int g_iDissolveDepth = 0;
bool g_bDissolveFrameQueued = false;
ArrayList g_hDissolveTargets = null;

// Post hooks can run after the inflictor has changed state, so don't re-detect
// gluon damage there. Remember that this specific damage call opened a context.
int g_iNPCDamageDissolveContexts = 0;
int g_iRagdollDamageDissolveContexts = 0;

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
}

//-----------------------------------------------------------------------------
// Purpose: Init stuff.
//-----------------------------------------------------------------------------
public void OnPluginStart()
{
    GameData gameConfig = LoadGameConfigFile("hcad_custom_gamedata");
    if (gameConfig == null)
    {
        SetFailState("Failed to load gamedata: hcad_custom_gamedata.txt");
    }

    InitSDKCalls(gameConfig);

    LoadDHookVirtual(gameConfig, hkBasEntityObjectCaps,"CBaseEntity::ObjectCaps");
	LoadDHookVirtual(gameConfig, hkBaseEntityEvent_Killed,"CBaseEntity::Event_Killed");
	LoadDHookVirtual(gameConfig, hkPropBreakableRagdollInitRagdoll, "CPropBreakableRagdoll::InitRagdoll");
	LoadDHookVirtual(gameConfig, hkBlackMesaBaseDetonatorExplode, "CBlackMesaBaseDetonator::Explode");
	LoadDHookVirtual(gameConfig, hkBaseEntityAcceptInput, "CBaseEntity::AcceptInput");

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

	g_hDissolveTargets = new ArrayList();
}

//-----------------------------------------------------------------------------
// Purpose: Hook ragdolls creatiion.
//-----------------------------------------------------------------------------
public void OnEntityCreated(int entity, const char[] classname) 
{
	// While the gluon damage/death chain is active, every breakmodel piece is
	// created synchronously. Capture only the pieces, then dissolve them one
	// frame later so they are fully spawned.
	if (g_bDissolve && IsGluonDissolvePieceClassname(classname))
	{
		QueueGluonDissolveTarget(entity);
	}

	if (StrEqual(classname, "prop_ragdoll"))
	{
		DHookEntity(hkBasEntityObjectCaps, true, entity, _, Hook_RagdollObjectCapsPost);
		DHookEntity(hkBaseEntityAcceptInput, false, entity, _, Hook_RagdollAcceptInput);
		
		//ragdolls don't use spawn, this is what spawns a ragdoll
		DHookEntity(hkPropBreakableRagdollInitRagdoll, true, entity, _, Hook_RagdollInitRagdollPost);
		
		SDKHook(entity, SDKHook_OnTakeDamage, Hook_RagdollOnTakeDamage);
		SDKHook(entity, SDKHook_OnTakeDamagePost, Hook_RagdollOnTakeDamagePost);
		
		return;
	}
	
	//these use CBlackMesaBaseDetonator::Explode for explosion
	if (StrEqual(classname, "grenade_apache_rpg")   ||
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
	
	if (StrEqual(classname, "trigger_serverragdoll"))
	{
		SDKHook(entity, SDKHook_Spawn, Hook_TriggerServerRagdollSpawn);
	}
	
	bool bIsNpc = SDKCall(g_pIsNPC, entity);
	
	if (!bIsNpc)
		return;
		
	//protozoan is a big no no, sniper uses other way to create ragdoll
	if (StrEqual(classname, "npc_protozoan") || StrEqual(classname, "npc_sniper"))
		return;
		
	//gonarch kids is a big no no unless wanted
	//the reason is perf hit in gonarch battle
	if (StrEqual(classname, "npc_headcrab_baby"))
	{
		if (!sv_hcad_ragdolls_no_headcrab_baby_serverragdoll_force.BoolValue)
			return;
	}
	
	//no need
	if (sv_hcad_ragdolls_create_by_enumeration.BoolValue)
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
// Purpose: Check whether the current damage is the gluon disintegration damage.
//-----------------------------------------------------------------------------
bool IsGluonDamage(int damagetype, int inflictor)
{
	if ((damagetype & HCAD_DMG_GLUON) != HCAD_DMG_GLUON)
	{
		return false;
	}

	if (inflictor <= MaxClients || !IsValidEntity(inflictor))
	{
		return false;
	}

	char classname[64];
	if (!GetEntityClassname(inflictor, classname, sizeof(classname)))
	{
		return false;
	}

	return StrEqual(classname, "weapon_gluon");
}

//-----------------------------------------------------------------------------
// Purpose: Start/finish a synchronous gluon-dissolve creation context.
//-----------------------------------------------------------------------------
void BeginGluonDissolveContext(const char[] reason)
{
	g_iDissolveDepth++;
	g_bDissolve = true;

	if (sv_hcad_ragdolls_debug.BoolValue)
	{
		PrintToServer(
			"[HCAD ragdolls] gluon dissolve begin: %s depth=%d",
			reason,
			g_iDissolveDepth
		);
	}
}

void EndGluonDissolveContext(const char[] reason)
{
	if (g_iDissolveDepth > 0)
	{
		g_iDissolveDepth--;
	}

	if (sv_hcad_ragdolls_debug.BoolValue)
	{
		PrintToServer(
			"[HCAD ragdolls] gluon dissolve end: %s depth=%d queued=%d",
			reason,
			g_iDissolveDepth,
			g_hDissolveTargets == null ? 0 : g_hDissolveTargets.Length
		);
	}

	if (g_iDissolveDepth != 0)
	{
		return;
	}

	g_bDissolve = false;

	if (g_hDissolveTargets != null
		&& g_hDissolveTargets.Length > 0
		&& !g_bDissolveFrameQueued)
	{
		g_bDissolveFrameQueued = true;
		RequestFrame(Frame_DissolveQueuedGluonPieces);
	}
}

//-----------------------------------------------------------------------------
// Purpose: Breakmodel pieces created by PropBreakableCreateAll are normal
//          physics props. Capture them only while g_bDissolve is true.
//-----------------------------------------------------------------------------
bool IsGluonDissolvePieceClassname(const char[] classname)
{
	return (strncmp(classname, "prop_physics", 12) == 0 || strncmp(classname, "prop_ragdoll", 12) == 0);
}

void QueueGluonDissolveTarget(int entity)
{
	if (g_hDissolveTargets == null)
	{
		return;
	}

	g_hDissolveTargets.Push(EntIndexToEntRef(entity));

	if (sv_hcad_ragdolls_debug.BoolValue)
	{
		char classname[64];
		GetEntityClassname(entity, classname, sizeof(classname));

		PrintToServer(
			"[HCAD ragdolls] queued gluon dissolve piece ent=%d classname=%s queued=%d",
			entity,
			classname,
			g_hDissolveTargets.Length
		);
	}
}

public void Frame_DissolveQueuedGluonPieces(any data)
{
	g_bDissolveFrameQueued = false;

	if (g_hDissolveTargets == null)
	{
		return;
	}

	for (int i = 0; i < g_hDissolveTargets.Length; i++)
	{
		int entity = EntRefToEntIndex(g_hDissolveTargets.Get(i));
		if (entity == INVALID_ENT_REFERENCE || !IsValidEntity(entity))
		{
			continue;
		}

		DissolveEntityWithGluonEffect(entity);
	}

	g_hDissolveTargets.Clear();
}

//-----------------------------------------------------------------------------
// Purpose: Use env_entity_dissolver so server-side pieces get the same kind of
//          no-gravity/dissolve cleanup as client-side gluon breakmodels.
//-----------------------------------------------------------------------------
void DissolveEntityWithGluonEffect(int entity)
{
	char targetname[64];
	Format(
		targetname,
		sizeof(targetname),
		"hcad_gluon_dissolve_%d_%d",
		entity,
		GetGameTickCount()
	);

	DispatchKeyValue(entity, "targetname", targetname);

	int dissolver = CreateEntityByName("env_entity_dissolver");
	if (dissolver == -1 || !IsValidEntity(dissolver))
	{
		PrintToServer("[HCAD ragdolls] failed to create env_entity_dissolver for ent=%d", entity);
		return;
	}

	char dissolveType[8];
	IntToString(HCAD_GLUON_DISSOLVE_TYPE, dissolveType, sizeof(dissolveType));

	DispatchKeyValue(dissolver, "target", targetname);
	DispatchKeyValue(dissolver, "dissolvetype", dissolveType);
	DispatchKeyValue(dissolver, "magnitude", "0");
	DispatchSpawn(dissolver);

	AcceptEntityInput(dissolver, "Dissolve");
	AcceptEntityInput(dissolver, "Kill");

	if (sv_hcad_ragdolls_debug.BoolValue)
	{
		char classname[64];
		GetEntityClassname(entity, classname, sizeof(classname));

		PrintToServer(
			"[HCAD ragdolls] dissolving gluon piece ent=%d classname=%s type=%d",
			entity,
			classname,
			HCAD_GLUON_DISSOLVE_TYPE
		);
	}
}

//-----------------------------------------------------------------------------
// Purpose:
//-----------------------------------------------------------------------------
public MRESReturn Hook_RagdollInitRagdollPost(int iEntIndex)
{
	//this ragdoll created by npc? create blood pool
	if (g_bBloodPool && !g_bDissolve)
	{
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

	if (IsGluonDamage(damagetype, inflictor))
	{
		g_iRagdollDamageDissolveContexts++;
		BeginGluonDissolveContext("server ragdoll damage");
	}
  
    // Tau/gauss cannon: scale push force  
    if (damagetype == (DMG_SHOCK | DMG_ENERGYBEAM | DMG_NEVERGIB) || damagetype == (DMG_SHOCK | DMG_ENERGYBEAM))  
    {
		float flTauPush = sv_hcad_ragdolls_tau_push.FloatValue;
        float dmgforce[3];  
        dmgforce[0] = damageForce[0] * flTauPush + 0.5;  
        dmgforce[1] = damageForce[1] * flTauPush + 0.5;  
        dmgforce[2] = damageForce[2] * flTauPush + 0.5;  
        damageForce = dmgforce;  
    }
	
	int iMeleeGibChance = sv_hcad_ragdolls_melee_gib_chance.IntValue;
	
    // Crowbar: chance to convert to blast with doubled force  
    if ((StrEqual(clssname, "weapon_crowbar") == true) && GetRandomInt(1, 100) <= iMeleeGibChance)  
    {  
        damagetype = DMG_BLAST;  
        float dmgforce[3];  
        dmgforce[0] = damageForce[0] * 2;  
        dmgforce[1] = damageForce[1] * 2;  
        dmgforce[2] = damageForce[2] * 2;  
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
    if (damagetype == DMG_GENERIC && StrEqual(clssname, "grenade_tripmine"))  
    {  
        damagetype = DMG_BLAST;  
    }  
  
    // Acid: remap to nerve gas  
    if (damagetype == DMG_ACID)  
    {  
        damagetype = DMG_NERVEGAS;  
    }  
  
    return Plugin_Changed;  
}

//-----------------------------------------------------------------------------
// Purpose: Reset gluon-dissolve context after server ragdoll damage.
//-----------------------------------------------------------------------------
public Action Hook_RagdollOnTakeDamagePost(int victim, int &attacker, int &inflictor, float &damage, int &damagetype,  
                                          int &weapon, float damageForce[3], float damagePosition[3])
{
	if (g_iRagdollDamageDissolveContexts > 0)
	{
		g_iRagdollDamageDissolveContexts--;
		EndGluonDissolveContext("server ragdoll damage post");
	}

	return Plugin_Continue;
}

//-----------------------------------------------------------------------------
// Purpose: Damage logic changes before this NPC die.
//-----------------------------------------------------------------------------
public Action Hook_BaseCombatCharacterOnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damagetype,  
												   int &weapon, float damageForce[3], float damagePosition[3])  
{
	if (sv_hcad_ragdolls_debug.BoolValue)
		PrintToServer("dmg type %d",damagetype);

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
	else if (IsGluonDamage(damagetype, inflictor))
	{
		// Force the server-gib path, then dissolve the synchronously created
		// breakmodel pieces with env_entity_dissolver.
		g_iNPCDamageDissolveContexts++;
		BeginGluonDissolveContext("npc lethal damage");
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

	if (g_iNPCDamageDissolveContexts > 0)
	{
		g_iNPCDamageDissolveContexts--;
		EndGluonDissolveContext("npc damage post");
	}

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

	if (g_bDissolve)
	{
		// Gluon disintegration needs actual server breakmodel pieces so the
		// plugin can catch them in OnEntityCreated and dissolve them.
		SetEntProp(iEntIndex, Prop_Data, "m_bForceServerRagdoll", 1);
		SetEntProp(iEntIndex, Prop_Data, "m_bForceServerGibs", 1);
		g_bBloodPool = false;

		if (g_vecPendingDeathVelocity[0] != 0.0)
		{
			TeleportEntity(iEntIndex, NULL_VECTOR, NULL_VECTOR, g_vecPendingDeathVelocity);
		}

		if (sv_hcad_ragdolls_debug.BoolValue)
		{
			PrintToServer("[HCAD ragdolls] NPC %d forced to server gluon gib path", iEntIndex);
		}

		return MRES_Ignored;
	}
	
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