#pragma newdecls required
#pragma semicolon 1

#include <sourcemod>
#include <sdkhooks>
#include <sdktools>
#include <dhooks>

int g_iHitTarget = -1;

#define WRENCH_CLASSNAME "weapon_crowbar"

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
#define COLLISION_GROUP_DEBRIS_TRIGGER  2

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

DynamicHook hkBlackMesaBaseWeaponWeaponIdle;
DynamicHook hkBlackMesaBaseWeaponMeleeItemPostFrame;
DynamicHook hkBaseCombatWeaponSendWeaponAnim;
DynamicHook hkBlackMesaBaseWeaponMeleeGetMeleeDamage;
DynamicHook hkBlackMesaBaseWeaponMeleeGetMeleeForce;
DynamicHook hkBaseCombatWeaponHolster;
DynamicHook hkBlackMesaBaseWeaponMeleeSwing;

Handle g_hSwing = null;
Handle g_hSendViewModelMatchingSequence  = null;
//Handle g_hSetCollisionGroup = null;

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

public Plugin myinfo =
{
    name = "[HCAD] Wrench",
    author = "MyGamepedia",
    description = "Wrench from Half-Life: Opposing Force.",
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
// Purpose: Copy from SourceCoop, used to prepar methods for SDK calls.
//-----------------------------------------------------------------------------
void InitSDKCalls(GameData gameConfig)
{
    char szSwing[] = "CBlackMesaBaseWeaponMelee::Swing";

    StartPrepSDKCall(SDKCall_Entity);
    if (!PrepSDKCall_SetFromConf(gameConfig, SDKConf_Virtual, szSwing))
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
	if (!PrepSDKCall_SetFromConf(gameConfig, SDKConf_Virtual, szSendViewModelMatchingSequence))
    {
        SetFailState("Could not obtain gamedata offset %s", szSendViewModelMatchingSequence);
    }
	else
	{
		PrepSDKCall_AddParameter(SDKType_PlainOldData, SDKPass_Plain); 
		if (!(g_hSendViewModelMatchingSequence = EndPrepSDKCall())) SetFailState("Could not prep SDK call %s", szSendViewModelMatchingSequence);
	}
	
	//somehow this breaks a part of physics
	/*char szSetCollisionGroup[] = "CBaseEntity::SetCollisionGroup";

	StartPrepSDKCall(SDKCall_Entity);
	if (!PrepSDKCall_SetFromConf(gameConfig, SDKConf_Signature, szSetCollisionGroup))
	{
		SetFailState("Could not obtain gamedata signature %s",szSetCollisionGroup);
	}
	else
	{
		PrepSDKCall_AddParameter(SDKType_PlainOldData, SDKPass_Plain);
		if (!(g_hSetCollisionGroup = EndPrepSDKCall())) SetFailState("Could not prep SDK call %s", szSetCollisionGroup);
	}
	*/
}

//-----------------------------------------------------------------------------
// Purpose: Init plugin.
//-----------------------------------------------------------------------------
public void OnPluginStart()
{
    GameData gameConfig = LoadGameConfigFile("hcad_custom_gamedata");
    if (gameConfig == null)
    {
        SetFailState("Failed to load gamedata: hcad_custom_gamedata.txt");
    }

    InitSDKCalls(gameConfig);

    LoadDHookVirtual(gameConfig, hkBlackMesaBaseWeaponWeaponIdle,"CBlackMesaBaseWeapon::WeaponIdle");
    LoadDHookVirtual(gameConfig, hkBlackMesaBaseWeaponMeleeItemPostFrame, "CBlackMesaBaseWeaponMelee::ItemPostFrame");
    LoadDHookVirtual(gameConfig, hkBaseCombatWeaponSendWeaponAnim, "CBaseCombatWeapon::SendWeaponAnim");
    LoadDHookVirtual(gameConfig, hkBlackMesaBaseWeaponMeleeGetMeleeDamage, "CBlackMesaBaseWeaponMelee::GetMeleeDamage");
    LoadDHookVirtual(gameConfig, hkBlackMesaBaseWeaponMeleeGetMeleeForce, "CBlackMesaBaseWeaponMelee::GetMeleeForce");
	LoadDHookVirtual(gameConfig, hkBaseCombatWeaponHolster, "CBaseCombatWeapon::Holster");
	LoadDHookVirtual(gameConfig, hkBlackMesaBaseWeaponMeleeSwing, "CBlackMesaBaseWeaponMelee::Swing");

    delete gameConfig;

    sv_hcad_wrench_multiplier_limit = CreateConVar(
        "sv_hcad_wrench_multiplier_limit",
        "5.0",
        "Maximum damage and force multiplier of the charged attack.",
        FCVAR_NOTIFY,
        true,
        1.0,
        true,
        100.0
    );

    sv_hcad_wrench_charge_time = CreateConVar(
        "sv_hcad_wrench_charge_time",
        "2.0",
        "Seconds in attackbig_loop required to reach the multiplier limit.",
        FCVAR_NOTIFY,
        true,
        0.01,
        true,
        30.0
    );

    sv_hcad_wrench_release_delay = CreateConVar(
        "sv_hcad_wrench_release_delay",
        "0.25",
        "Seconds between releasing secondary attack and performing the charged swing.",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        10.0
    );

    sv_hcad_wrench_recovery_time = CreateConVar(
        "sv_hcad_wrench_recovery_time",
        "0.75",
        "Minimum delay after releasing the charged attack. Swing's own delay is preserved if longer.",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        10.0
    );
	
	sv_hcad_wrench_basic_attack_damage = CreateConVar(
        "sv_hcad_wrench_basic_attack_damage",
        "20.0",
        "Basic attack damage value to multiply secondary attack by.",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        9999.0
    );
	
	sv_hcad_wrench_basic_attack_force = CreateConVar(
        "sv_hcad_wrench_basic_attack_force",
        "13.0",
        "Basic attack force value to multiply secondary attack by.",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        9999.0
    );
	
	sv_hcad_wrench_anim_num_hit = CreateConVar(
        "sv_hcad_wrench_anim_num_hit",
        "11.0",
        "Number for hit animation index.",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        9999.0
    );
	
	sv_hcad_wrench_anim_num_miss = CreateConVar(
        "sv_hcad_wrench_anim_num_miss",
        "13.0",
        "Number for miss animation index.",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        9999.0
    );
	
	sv_hcad_wrench_basic_attack_range = CreateConVar(
        "sv_hcad_wrench_basic_attack_range",
        "38.0",
        "Basic attack range value to use for trace.",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        9999.0
    );
	
	sv_hcad_wrench_hit_debris = CreateConVar(
        "sv_hcad_wrench_hit_debris",
        "1",
        "Make wrench able hit debris.",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        1.0
    );
}

//-----------------------------------------------------------------------------
// Purpose: Hook wrench methods for big swing logic.
//-----------------------------------------------------------------------------
public void OnEntityCreated(int entity, const char[] classname)
{
    if (StrEqual(classname, WRENCH_CLASSNAME))
    {
        DHookEntity(hkBlackMesaBaseWeaponWeaponIdle, false, entity, _, Hook_WrenchWeaponIdle);
		DHookEntity(hkBlackMesaBaseWeaponMeleeItemPostFrame, false, entity, _, Hook_WrenchItemPostFrame);
		DHookEntity(hkBaseCombatWeaponSendWeaponAnim, false, entity, _, Hook_WrenchSendWeaponAnim);
		DHookEntity(hkBaseCombatWeaponHolster, false, entity, _, Hook_WrenchHolster);
		DHookEntity(hkBlackMesaBaseWeaponMeleeGetMeleeDamage, false, entity, _, Hook_WrenchGetMeleeDamage);
		DHookEntity(hkBlackMesaBaseWeaponMeleeGetMeleeForce, false, entity, _, Hook_WrenchGetMeleeForce);
		DHookEntity(hkBlackMesaBaseWeaponMeleeSwing, false, entity, _, Hook_WrenchSwing);
		DHookEntity(hkBlackMesaBaseWeaponMeleeSwing, true, entity, _, Hook_WrenchSwingPost);
		
		//reset def vals in case we are a fresh new wrench
		SDKHook(entity, SDKHook_SpawnPost, Hook_WrenchSpawnPost);
    }
}

//-----------------------------------------------------------------------------
// Purpose: Hook player for weapon switch.
//-----------------------------------------------------------------------------
public void OnClientPutInServer(int client)
{
	SDKHook(client, SDKHook_WeaponSwitchPost, Hook_PlayerOnWeaponSwitchPost);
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
// Purpose: Reset values for a new wrench created by spawn, this is not called for a restored wrench.
//-----------------------------------------------------------------------------
public void Hook_WrenchSpawnPost(const int iEntIndex)
{
	ResetWrenchState(iEntIndex, true);
}

//-----------------------------------------------------------------------------
// Purpose: Fix wrench not able to hit debris by finding one and setting proper collision.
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
		
		g_iHitTarget = EntIndexToEntRef(entity);
		
        delete trace;

		//SDKCall(g_hSetCollisionGroup, entity, 3);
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
		
		g_iHitTarget = EntIndexToEntRef(entity);
		
        delete trace;

		//SDKCall(g_hSetCollisionGroup, entity, COLLISION_GROUP_DEBRIS_TRIGGER);
        return MRES_Ignored;
    }

    delete trace;
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Got a brainblowing bug when ragdolls fall through worldspawn in hc_t0a0a. 
// Reset collision back in hope to avoid the bug again.
//-----------------------------------------------------------------------------
public MRESReturn Hook_WrenchSwingPost(int iEntIndex, DHookParam params)
{
	if (g_iHitTarget == -1)
		return MRES_Ignored;
		
	int iHitEntIndex = EntRefToEntIndex(g_iHitTarget);
	
	if (iHitEntIndex == -1 || !IsValidEntity(iHitEntIndex))
		return MRES_Ignored;
		
	//SDKCall(g_hSetCollisionGroup, iEntIndex, COLLISION_GROUP_DEBRIS);
	g_iHitTarget = -1;
	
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
    SetEntPropFloat(weapon, Prop_Data, "m_bWrenchChargedSwing", 0.0);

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
    SetEntPropFloat(weapon, Prop_Data, "m_bWrenchChargedSwing", 1.0);
    SDKCall(g_hSwing, weapon, SWING_ATTACK_MODE_PRIMARY);
    SetEntPropFloat(weapon, Prop_Data, "m_bWrenchChargedSwing", 0.0);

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
    return GetEntPropFloat(weapon, Prop_Data, "m_bWrenchChargedSwing") > 0.0;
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
    SetEntPropFloat(weapon, Prop_Data, "m_bWrenchChargedSwing", 0.0);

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
    int value = RoundToZero(GetEntPropFloat(weapon, Prop_Data, "m_iWrenchSwingMode"));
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
    SetEntPropFloat(weapon, Prop_Data, "m_iWrenchSwingMode", float(view_as<int>(mode)));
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