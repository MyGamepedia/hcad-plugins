#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <dhooks>

#define CBASENPC_BLACKMESA
#include <cbasenpc>
#include <cbasenpc/util>

#pragma semicolon 1
#pragma newdecls required

public Plugin myinfo =
{
    name        = "Black Mesa Pit Drone",
    author      = "MyGamepedia",
    description = "SourceMod/CBaseNPC port of Entropy: Zero 2's pit drone, derived from npc_bullsquid",
    version     = "0.1.6",
    url         = ""
};

#define PITDRONE_CLASSNAME          "npc_pitdrone"
#define PITDRONE_MODEL              "models/pit_drone.mdl"
#define PITDRONE_SPIKE_MODEL        "models/pitdrone_projectile.mdl"
#define PITDRONE_SPIKE_CLASSNAME    "grenade_spike"

#define MAX_PITDRONE_CLIP           6
#define BM_DETONATOR_ID_BOLT        6
#define MAX_TRACKED_EDICTS          2049

// The original Source implementation uses HULL_MEDIUM for the pit drone.
// Black Mesa keeps HULL_MEDIUM at index 5 with bounds -16 -16 0 / 16 16 64.
#define PITDRONE_HULL_MEDIUM        5

// Legacy numeric events embedded in the supplied pit-drone model.
// These numbers are not Black Mesa's PREDATOR_AE_* event-list entries.
#define PITDRONE_AE_SPIT            1
#define PITDRONE_AE_ATTACK_MARKER   2
#define PITDRONE_AE_SLASH           4
#define PITDRONE_AE_HOP             5
#define PITDRONE_AE_BITE            6
#define PITDRONE_AE_WHIP_SOUND      7
#define PITDRONE_AE_TAILWHIP        8

// Legacy foot events used by the model's walk/run animations. Black Mesa's
// bullsquid handler does not consume them, so suppress the otherwise repeated
// "Unhandled animation event" warnings.
#define PITDRONE_AE_LEFTFOOT        6004
#define PITDRONE_AE_RIGHTFOOT       6005

#define AE_TYPE_NEWEVENTSYSTEM      (1 << 10)
#define SF_NPC_LONG_RANGE           (1 << 8)
#define bits_CAP_MOVE_JUMP          (1 << 1)

// Shared Source AI schedule IDs from ai_default.h.
#define SCHED_IDLE_STAND                    1
#define SCHED_ALERT_STAND                   9
#define SCHED_COMBAT_FACE                  13
#define SCHED_CHASE_ENEMY                  17
#define SCHED_CHASE_ENEMY_FAILED           18
#define SCHED_ESTABLISH_LINE_OF_FIRE       35
#define SCHED_MELEE_ATTACK1                 41
#define SCHED_MELEE_ATTACK2                 42
#define SCHED_RANGE_ATTACK1                 43
#define SCHED_RANGE_ATTACK2                 44
#define SCHED_HIDE_AND_RELOAD              50

#define COND_NONE                           0
#define COND_CAN_MELEE_ATTACK1              23

#define SOUND_PITDRONE_IDLE          "NPC_PitDrone.Idle"
#define SOUND_PITDRONE_PAIN          "NPC_PitDrone.Pain"
#define SOUND_PITDRONE_ALERT         "NPC_PitDrone.Alert"
#define SOUND_PITDRONE_DEATH         "NPC_PitDrone.Death"
#define SOUND_PITDRONE_ATTACK        "NPC_PitDrone.Attack1"
#define SOUND_PITDRONE_FOUNDENEMY    "NPC_PitDrone.FoundEnemy"
#define SOUND_PITDRONE_GROWL         "NPC_PitDrone.Growl"
#define SOUND_PITDRONE_TAILWHIP      "NPC_PitDrone.TailWhip"
#define SOUND_PITDRONE_BITE          "NPC_PitDrone.Bite"
#define SOUND_PITDRONE_EAT           "NPC_PitDrone.Eat"

bool g_bFactoryReady = false;

static const float g_vecPitDroneHullMins[3] = {-16.0, -16.0, 0.0};
static const float g_vecPitDroneHullMaxs[3] = {16.0, 16.0, 64.0};

CEntityFactory g_PitDroneFactory = null;
CEntityFactory g_PitDroneSpikeFactory = null;

DynamicHook g_hRangeAttack1Conditions = null;
DynamicHook g_hMeleeAttack1Conditions = null;
DynamicHook g_hSelectSchedule = null;
DynamicHook g_hTranslateSchedule = null;
DynamicHook g_hMaxYawSpeed = null;
DynamicHook g_hDeathSound = null;
DynamicHook g_hAlertSound = null;
DynamicHook g_hIdleSound = null;
DynamicHook g_hPainSound = null;

Handle g_hEventListIndexForName = null;
Handle g_hGrenadeBoltInit = null;
Handle g_hBaseEntitySetSize = null;

ConVar g_cvPitDroneHealth;
ConVar g_cvPitDroneSpitDamage;
ConVar g_cvPitDroneSlashDamage;
ConVar g_cvPitDroneSpitSpeed;
ConVar g_cvPitDroneSpikeRestoreTime;
ConVar g_cvPitDroneMeleeRange;
ConVar g_cvPitDroneMeleeAttackRange;
ConVar g_cvPitDroneDebug;
ConVar g_cvGravity;
ConVar g_cvSuppressViewPunch;
ConVar g_cvZombieViewPunchSlashLeft;
ConVar g_cvBullsquidViewPunchBite;
ConVar g_cvBullsquidViewPunchWhip;

int g_iDetonatorIDOffset = -1;

bool g_bPitDroneSpike[MAX_TRACKED_EDICTS];
bool g_bPitDroneDebugModeKnown[MAX_TRACKED_EDICTS];
bool g_bPitDroneDebugLastMeleeMode[MAX_TRACKED_EDICTS];
int g_iPitDroneDebugLastSelectedSchedule[MAX_TRACKED_EDICTS];

// Named events which are actually registered by Black Mesa.
int g_iEventIncrementAmmo = -1;
int g_iEventEatGib = -1;

// Events which belong to CNPC_Bullsquid and must not execute on npc_pitdrone.
int g_iEventSquidRangeAttack = -1;
int g_iEventSquidMeleeAttack1 = -1;
int g_iEventSquidMeleeAttack2 = -1;

methodmap PitDrone < CBaseAnimating
{
    public PitDrone(int entity)
    {
        return view_as<PitDrone>(entity);
    }

    property int Clip
    {
        public get()
        {
            return this.GetProp(Prop_Data, "m_iPitDroneClip");
        }

        public set(int value)
        {
            this.SetProp(Prop_Data, "m_iPitDroneClip", value);
        }
    }

    property int Ammo
    {
        public get()
        {
            return this.GetProp(Prop_Data, "m_iPitDroneAmmo");
        }

        public set(int value)
        {
            this.SetProp(Prop_Data, "m_iPitDroneAmmo", value);
        }
    }

    property int SpikeRestorePending
    {
        public get()
        {
            return this.GetProp(Prop_Data, "m_iPitDroneSpikeRestorePending");
        }

        public set(int value)
        {
            this.SetProp(Prop_Data, "m_iPitDroneSpikeRestorePending", value);
        }
    }
}

public void OnPluginStart()
{
    g_cvPitDroneHealth = CreateConVar(
        "sk_pitdrone_health",
        "100",
        "Pit drone health.",
        FCVAR_NONE,
        true,
        1.0
    );

    g_cvPitDroneSpitDamage = CreateConVar(
        "sk_pitdrone_dmg_spit",
        "15",
        "Pit drone spike damage.",
        FCVAR_NONE,
        true,
        0.0
    );

    g_cvPitDroneSlashDamage = CreateConVar(
        "sk_pitdrone_dmg_slash",
        "15",
        "Pit drone bite and tail-whip damage.",
        FCVAR_NONE,
        true,
        0.0
    );

    g_cvPitDroneSpitSpeed = CreateConVar(
        "sk_pitdrone_spit_speed",
        "512",
        "Pit drone spike speed.",
        FCVAR_NONE,
        true,
        1.0
    );

    g_cvPitDroneSpikeRestoreTime = CreateConVar(
        "sk_pitdrone_spike_restore_time",
        "8.0",
        "Time required to restore a full set of pit drone spikes after the clip becomes empty.",
        FCVAR_NONE,
        true,
        0.1
    );

    g_cvPitDroneMeleeRange = CreateConVar(
        "sk_pitdrone_melee_range",
        "180.0",
        "Distance at which the pit drone stops using spikes and closes for melee combat.",
        FCVAR_NONE,
        true,
        0.0
    );

    g_cvPitDroneMeleeAttackRange = CreateConVar(
        "sk_pitdrone_melee_attack_range",
        "70.0",
        "Distance at which the pit drone stops chasing and starts a melee attack.",
        FCVAR_NONE,
        true,
        0.0
    );

    g_cvPitDroneDebug = CreateConVar(
        "sm_pitdrone_debug",
        "0",
        "Pit drone debug level: 0=off, 1=state/actions, 2=schedule decisions, 3=all AI hooks and animation events.",
        FCVAR_NONE,
        true,
        0.0,
        true,
        3.0
    );

    g_cvGravity = FindConVar("sv_gravity");
    g_cvSuppressViewPunch = FindConVar("sv_suppress_viewpunch");
    g_cvZombieViewPunchSlashLeft = FindConVar("sk_zombie_viewpunch_slash_left");
    g_cvBullsquidViewPunchBite = FindConVar("sk_bullsquid_viewpunch_bite");
    g_cvBullsquidViewPunchWhip = FindConVar("sk_bullsquid_viewpunch_whip");

    GameData gameConfig = LoadGameConfigFile("npc_pitdrone");
    if (gameConfig == null)
    {
        SetFailState("Failed to load gamedata: npc_pitdrone.txt");
    }

    LoadVirtualHook(gameConfig, g_hRangeAttack1Conditions, "CNPC_Bullsquid::RangeAttack1Conditions");
    LoadVirtualHook(gameConfig, g_hMeleeAttack1Conditions, "CNPC_Bullsquid::MeleeAttack1Conditions");
    LoadVirtualHook(gameConfig, g_hSelectSchedule, "CNPC_Bullsquid::SelectSchedule");
    LoadVirtualHook(gameConfig, g_hTranslateSchedule, "CNPC_Bullsquid::TranslateSchedule");
    LoadVirtualHook(gameConfig, g_hMaxYawSpeed, "CNPC_Bullsquid::MaxYawSpeed");
    LoadVirtualHook(gameConfig, g_hDeathSound, "CNPC_Bullsquid::DeathSound");
    LoadVirtualHook(gameConfig, g_hAlertSound, "CNPC_Bullsquid::AlertSound");
    LoadVirtualHook(gameConfig, g_hIdleSound, "CNPC_Bullsquid::IdleSound");
    LoadVirtualHook(gameConfig, g_hPainSound, "CNPC_Bullsquid::PainSound");

    g_iDetonatorIDOffset = GameConfGetOffset(gameConfig, "CBlackMesaBaseDetonator::m_iDetonatorID");
    if (g_iDetonatorIDOffset < 0)
    {
        SetFailState("Missing offset: CBlackMesaBaseDetonator::m_iDetonatorID");
    }

    PrepareEventListSDKCall(gameConfig);
    PrepareGrenadeBoltInitSDKCall(gameConfig);
    PrepareBaseEntitySetSizeSDKCall(gameConfig);

    delete gameConfig;
	
    RegAdminCmd("sm_pitdrone_create", Command_CreatePitDrone, ADMFLAG_CHEATS,
        "Creates npc_pitdrone where the player is aiming.");

    for (int entity = 0; entity < MAX_TRACKED_EDICTS; entity++)
    {
        g_bPitDroneSpike[entity] = false;
        ResetPitDroneDebugState(entity);
    }

    PitDroneDebugPrint(1, 0,
        "Plugin loaded. Schedule IDs: melee1=%d melee2=%d range1=%d range2=%d",
        SCHED_MELEE_ATTACK1,
        SCHED_MELEE_ATTACK2,
        SCHED_RANGE_ATTACK1,
        SCHED_RANGE_ATTACK2
    );
	
	PrintToServer("OnCBaseNPCInitialized!!!!!");
	if (!g_bFactoryReady)
	{
		InstallPitDroneSpikeFactory();
		InstallPitDroneFactory();
		g_bFactoryReady = true;
	}
	
    ResolveAnimationEvents();

    for (int entity = 0; entity < MAX_TRACKED_EDICTS; entity++)
    {
        g_bPitDroneSpike[entity] = false;
        ResetPitDroneDebugState(entity);
    }
}

public void OnPluginEnd()
{
    if (g_PitDroneFactory != null)
    {
        if (g_PitDroneFactory.IsInstalled)
        {
            g_PitDroneFactory.Uninstall();
        }

        delete g_PitDroneFactory;
    }

    if (g_PitDroneSpikeFactory != null)
    {
        if (g_PitDroneSpikeFactory.IsInstalled)
        {
            g_PitDroneSpikeFactory.Uninstall();
        }

        delete g_PitDroneSpikeFactory;
    }
}

public void OnMapStart()
{
	PrecachePitDroneResources();
}

public void OnCBaseNPCInitialized()
{
}

public void OnEntityDestroyed(int entity)
{
    if (!IsTrackedEdict(entity))
    {
        return;
    }

    g_bPitDroneSpike[entity] = false;
    ResetPitDroneDebugState(entity);
}

static void InstallPitDroneSpikeFactory()
{
    g_PitDroneSpikeFactory = new CEntityFactory(
        PITDRONE_SPIKE_CLASSNAME,
        PitDroneSpike_PostConstructor,
        PitDroneSpike_OnRemove
    );

    // Keep CGrenade_Bolt's C++ object layout and native flight/impact code, but
    // expose a distinct classname so other plugins can distinguish pit-drone
    // spikes from crossbow grenade_bolt entities.
    g_PitDroneSpikeFactory.DeriveFromClass("grenade_bolt");
    g_PitDroneSpikeFactory.Install();
}

static void PitDroneSpike_PostConstructor(int entity)
{
    // The owner, hooks and trajectory are assigned by CreatePitDroneSpike().
}

static void PitDroneSpike_OnRemove(int entity)
{
    // Per-entity SDKHooks are removed together with the entity.
}

static void InstallPitDroneFactory()
{
    g_PitDroneFactory = new CEntityFactory(
        PITDRONE_CLASSNAME,
        PitDrone_PostConstructor,
        PitDrone_OnRemove
    );

    // This preserves CNPC_Bullsquid's class layout, AI behaviors, schedules,
    // relationship classification and feeding behavior.
    g_PitDroneFactory.DeriveFromClass("npc_bullsquid");

    // Unique internal field names avoid colliding with CBaseCombatCharacter's
    // own ammo storage, while retaining the original Hammer keys.
    g_PitDroneFactory.BeginDataMapDesc("CNPC_PitDrone")
        .DefineIntField("m_iPitDroneClip", 1, "clip")
        .DefineIntField("m_iPitDroneAmmo", 1, "ammo")
        .DefineIntField("m_iPitDroneSpikeRestorePending")
        .DefineInputFunc(
            "RestoreSpikes",
            InputFuncValueType_Void,
            Input_RestorePitDroneSpikes
        )
        .DefineOutput("OnRestoreSpikes")
    .EndDataMapDesc();

    g_PitDroneFactory.Install();
}

static void PitDrone_PostConstructor(int entity)
{
    PitDrone drone = PitDrone(entity);
    ResetPitDroneDebugState(entity);

    // Equivalent to CNPC_PitDrone's constructor. This happens before Spawn and
    // before map keyvalues are applied, so a mapper can still override "clip".
    drone.Clip = MAX_PITDRONE_CLIP;
    drone.Ammo = 0;
    drone.SpikeRestorePending = 0;

    // Keep the requested model name for keyvalue/save-restore purposes.
    // CNPC_Bullsquid::Spawn itself still hard-codes the bullsquid model, so the
    // actual model is replaced again in Hook_PitDroneSpawnPost().
    drone.SetModelName(PITDRONE_MODEL);

    g_hRangeAttack1Conditions.HookEntity(Hook_Pre, entity, Hook_RangeAttack1Conditions);
    g_hMeleeAttack1Conditions.HookEntity(Hook_Pre, entity, Hook_MeleeAttack1Conditions);
    g_hSelectSchedule.HookEntity(Hook_Post, entity, Hook_SelectSchedule);
    g_hTranslateSchedule.HookEntity(Hook_Pre, entity, Hook_TranslateSchedule);
    g_hMaxYawSpeed.HookEntity(Hook_Pre, entity, Hook_MaxYawSpeed);

    g_hDeathSound.HookEntity(Hook_Pre, entity, Hook_DeathSound);
    g_hAlertSound.HookEntity(Hook_Pre, entity, Hook_AlertSound);
    g_hIdleSound.HookEntity(Hook_Pre, entity, Hook_IdleSound);
    g_hPainSound.HookEntity(Hook_Pre, entity, Hook_PainSound);

    drone.Hook_HandleAnimEvent(Hook_HandleAnimEvent);

    SDKHook(entity, SDKHook_SpawnPost, Hook_PitDroneSpawnPost);
}

static void PitDrone_OnRemove(int entity)
{
    // Per-entity DHooks and SDKHooks are removed together with the entity.
}

static void Hook_PitDroneSpawnPost(int entity)
{
    if (!IsValidEntity(entity))
    {
        return;
    }

    PitDrone drone = PitDrone(entity);

    // Black Mesa's CNPC_Bullsquid::Spawn() unconditionally calls SetModel()
    // with models/xenians/bullsquid.mdl. SetModelName() before Spawn therefore
    // cannot override it. Replace the model only after the base Spawn finished.
    SetEntityModel(entity, PITDRONE_MODEL);
    drone.SetModelName(PITDRONE_MODEL);

    // CNPC_Bullsquid::Spawn() selects its own large custom hull. The original
    // pit-drone implementation uses HULL_MEDIUM instead, so replace both the AI
    // hull type and the actual SOLID_BBOX collision bounds after base Spawn.
    ApplyPitDroneHull(entity);

    // Discard the sequence index selected for the bullsquid model and select a
    // valid idle sequence from the pit-drone model. The AI will choose its real
    // activity on the following think.
    int idleSequence = drone.SelectWeightedSequence(ACT_IDLE);
    if (idleSequence >= 0)
    {
        drone.ResetSequence(idleSequence);
    }

    int health = RoundToNearest(g_cvPitDroneHealth.FloatValue);
    SetEntProp(entity, Prop_Data, "m_iMaxHealth", health);
    SetEntProp(entity, Prop_Data, "m_iHealth", health);

    if (HasEntProp(entity, Prop_Data, "m_flFieldOfView"))
    {
        SetEntPropFloat(entity, Prop_Data, "m_flFieldOfView", 0.2);
    }

    if (HasEntProp(entity, Prop_Data, "m_flDistTooFar"))
    {
        int spawnFlags = GetEntProp(entity, Prop_Data, "m_spawnflags");
        SetEntPropFloat(
            entity,
            Prop_Data,
            "m_flDistTooFar",
            (spawnFlags & SF_NPC_LONG_RANGE) != 0 ? 1000000000.0 : 784.0
        );
    }

    if (HasEntProp(entity, Prop_Data, "m_fCanThreatDisplay"))
    {
        SetEntProp(entity, Prop_Data, "m_fCanThreatDisplay", 1, 1);
    }

    if (HasEntProp(entity, Prop_Data, "m_flNextSpitTime"))
    {
        SetEntPropFloat(entity, Prop_Data, "m_flNextSpitTime", GetGameTime());
    }

    // Black Mesa's bullsquid already supplies all required ground/range/melee
    // capabilities. EZ2 additionally gives the pit drone jump capability.
    if (HasEntProp(entity, Prop_Data, "m_afCapability"))
    {
        int capabilities = GetEntProp(entity, Prop_Data, "m_afCapability");
        SetEntProp(entity, Prop_Data, "m_afCapability", capabilities | bits_CAP_MOVE_JUMP);
    }

    SetEntityRenderColor(entity, 255, 255, 255, 255);

    ConfigurePitDroneSpikeRestoreOutput(drone);

    // A map can explicitly spawn a pit drone with clip 0. Start the same
    // game-time restoration cycle used after firing the final spike.
    if (drone.Clip <= 0)
    {
        SchedulePitDroneSpikeRestore(drone);
    }

    UpdateAmmoBodyGroups(drone);

    PitDroneDebugPrint(1, entity,
        "Spawned: clip=%d ammo=%d health=%d meleeRange=%.1f attackRange=%.1f",
        drone.Clip,
        drone.Ammo,
        health,
        g_cvPitDroneMeleeRange.FloatValue,
        g_cvPitDroneMeleeAttackRange.FloatValue
    );
}

public MRESReturn Hook_MaxYawSpeed(int entity, DHookReturn hReturn)
{
    hReturn.Value = 90.0;
    return MRES_Supercede;
}

public MRESReturn Hook_RangeAttack1Conditions(int entity, DHookReturn hReturn, DHookParam hParams)
{
    PitDrone drone = PitDrone(entity);
    float flDot = hParams.Get(1);
    float flDist = hParams.Get(2);
    bool useMelee = ShouldUsePitDroneMelee(drone);

    if (useMelee)
    {
        hReturn.Value = COND_NONE;
        PitDroneDebugPrint(2, entity,
            "RangeAttack1Conditions: BLOCKED, clip=%d dist=%.1f dot=%.3f -> COND_NONE",
            drone.Clip,
            flDist,
            flDot
        );
        return MRES_Supercede;
    }

    PitDroneDebugPrint(3, entity,
        "RangeAttack1Conditions: pass to bullsquid, clip=%d dist=%.1f dot=%.3f",
        drone.Clip,
        flDist,
        flDot
    );
    return MRES_Ignored;
}

public MRESReturn Hook_MeleeAttack1Conditions(int entity, DHookReturn hReturn, DHookParam hParams)
{
    PitDrone drone = PitDrone(entity);
    float flDot = hParams.Get(1);
    float flDist = hParams.Get(2);
    bool useMelee = ShouldUsePitDroneMelee(drone);

    if (!useMelee)
    {
        PitDroneDebugPrint(3, entity,
            "MeleeAttack1Conditions: pass to bullsquid, clip=%d dist=%.1f dot=%.3f",
            drone.Clip,
            flDist,
            flDot
        );
        return MRES_Ignored;
    }

    // CNPC_Bullsquid's implementation randomly rejects most attempts. The pit
    // drone needs a deterministic condition so its chase schedule stops at the
    // actual attack distance instead of trying to reach the enemy's center.
    bool canAttack = flDist <= g_cvPitDroneMeleeAttackRange.FloatValue
        && flDot >= 0.5;

    hReturn.Value = canAttack
        ? COND_CAN_MELEE_ATTACK1
        : COND_NONE;

    PitDroneDebugPrint(2, entity,
        "MeleeAttack1Conditions: clip=%d dist=%.1f/%.1f dot=%.3f -> %s (%d)",
        drone.Clip,
        flDist,
        g_cvPitDroneMeleeAttackRange.FloatValue,
        flDot,
        canAttack ? "COND_CAN_MELEE_ATTACK1" : "COND_NONE",
        hReturn.Value
    );

    return MRES_Supercede;
}

static int SelectPitDroneMeleeSchedule(PitDrone drone)
{
    float enemyDistance = GetPitDroneEnemyDistance(drone);
    if (enemyDistance < 0.0
        || enemyDistance > g_cvPitDroneMeleeAttackRange.FloatValue)
    {
        return SCHED_CHASE_ENEMY;
    }

    return GetPitDroneEnemyFacingDot(drone) >= 0.5
        ? SCHED_MELEE_ATTACK1
        : SCHED_COMBAT_FACE;
}

public MRESReturn Hook_SelectSchedule(int entity, DHookReturn hReturn)
{
    PitDrone drone = PitDrone(entity);
    bool useMelee = ShouldUsePitDroneMelee(drone);
    int selectedSchedule = hReturn.Value;

    DebugPitDroneSelectedSchedule(drone, selectedSchedule, useMelee);

    if (!useMelee)
    {
        return MRES_Ignored;
    }

    // Filter only combat schedules after CNPC_Bullsquid/its behavior host made
    // the normal decision. This preserves feeding, flinch, death and scripted
    // schedules while preventing a ranged schedule from surviving melee mode.
    switch (selectedSchedule)
    {
        case SCHED_RANGE_ATTACK1, SCHED_RANGE_ATTACK2,
             SCHED_CHASE_ENEMY, SCHED_CHASE_ENEMY_FAILED,
             SCHED_ESTABLISH_LINE_OF_FIRE:
        {
            int replacement = SelectPitDroneMeleeSchedule(drone);
            hReturn.Value = replacement;
            PitDroneDebugScheduleChange(2, entity,
                "SelectSchedule",
                selectedSchedule,
                replacement
            );
            return MRES_Override;
        }
    }

    PitDroneDebugPrint(3, entity,
        "SelectSchedule: melee mode kept non-combat schedule %d",
        selectedSchedule
    );
    return MRES_Ignored;
}

public MRESReturn Hook_TranslateSchedule(int entity, DHookReturn hReturn, DHookParam hParams)
{
    PitDrone drone = PitDrone(entity);
    int scheduleType = hParams.Get(1);
    bool useMelee = ShouldUsePitDroneMelee(drone);

    PitDroneDebugPrint(3, entity,
        "TranslateSchedule: input=%d clip=%d melee=%d",
        scheduleType,
        drone.Clip,
        useMelee
    );

    switch (scheduleType)
    {
        case SCHED_IDLE_STAND, SCHED_ALERT_STAND:
        {
            if (drone.Clip < MAX_PITDRONE_CLIP && drone.Ammo > 0)
            {
                hReturn.Value = SCHED_HIDE_AND_RELOAD;
                PitDroneDebugScheduleChange(2, entity,
                    "TranslateSchedule/reload",
                    scheduleType,
                    SCHED_HIDE_AND_RELOAD
                );
                return MRES_Supercede;
            }
        }

        case SCHED_RANGE_ATTACK1, SCHED_RANGE_ATTACK2,
             SCHED_CHASE_ENEMY, SCHED_CHASE_ENEMY_FAILED,
             SCHED_ESTABLISH_LINE_OF_FIRE:
        {
            if (useMelee)
            {
                int replacement = SelectPitDroneMeleeSchedule(drone);
                hReturn.Value = replacement;
                PitDroneDebugScheduleChange(2, entity,
                    "TranslateSchedule/melee",
                    scheduleType,
                    replacement
                );
                return MRES_Supercede;
            }

            if (scheduleType == SCHED_CHASE_ENEMY && drone.Clip > 0)
            {
                hReturn.Value = SCHED_ESTABLISH_LINE_OF_FIRE;
                PitDroneDebugScheduleChange(2, entity,
                    "TranslateSchedule/ranged",
                    scheduleType,
                    SCHED_ESTABLISH_LINE_OF_FIRE
                );
                return MRES_Supercede;
            }
        }
    }

    return MRES_Ignored;
}

public MRESReturn Hook_HandleAnimEvent(int entity, DHookParam hParams)
{
    Address eventAddress = hParams.GetAddress(1);
    if (eventAddress == Address_Null)
    {
        return MRES_Ignored;
    }

    // Named events are indexed when the model's animation data is built. A lazy
    // retry handles the case where OnMapStart ran before that happened.
    ResolveAnimationEvents();

    int event = ReadAnimationEventID(eventAddress);
    bool isNamedEvent = IsNamedAnimationEvent(eventAddress);
    PitDrone drone = PitDrone(entity);

    PitDroneDebugPrint(3, entity,
        "AnimEvent: id=%d named=%d clip=%d",
        event,
        isNamedEvent,
        drone.Clip
    );

    // The supplied model stores the original pit-drone events as legacy numeric
    // IDs. Passing them to CNPC_Bullsquid would reinterpret them as unrelated
    // AE_NPC_* events, producing console spam and never firing the spike.
    if (!isNamedEvent)
    {
        switch (event)
        {
        case PITDRONE_AE_SPIT:
        {
            // A ranged schedule selected on the previous think can finish one
            // last animation after entering melee mode. Suppress its projectile.
            bool useMelee = ShouldUsePitDroneMelee(drone);
            if (!useMelee)
            {
                PitDroneDebugPrint(1, entity,
                    "AnimEvent SPIT: firing, clip=%d",
                    drone.Clip
                );
                FirePitDroneSpike(drone);
            }
            else
            {
                PitDroneDebugPrint(1, entity,
                    "AnimEvent SPIT: suppressed because melee mode is active, clip=%d dist=%.1f",
                    drone.Clip,
                    GetPitDroneEnemyDistance(drone)
                );
            }
            return MRES_Supercede;
        }

        case PITDRONE_AE_ATTACK_MARKER:
        {
            // Marker used twice by the claw-combo animation; it has no action.
            return MRES_Supercede;
        }

        case PITDRONE_AE_SLASH:
        {
            PitDroneDebugPrint(1, entity, "AnimEvent SLASH");
            PitDroneSlash(drone);
            return MRES_Supercede;
        }

        case PITDRONE_AE_HOP:
        {
            PitDroneDebugPrint(2, entity, "AnimEvent HOP");
            PitDroneHop(drone);
            return MRES_Supercede;
        }

        case PITDRONE_AE_BITE:
        {
            PitDroneDebugPrint(1, entity, "AnimEvent BITE");
            PitDroneBite(drone);
            return MRES_Supercede;
        }

        case PITDRONE_AE_WHIP_SOUND:
        {
            EmitPitDroneSound(SOUND_PITDRONE_TAILWHIP, entity);
            return MRES_Supercede;
        }

        case PITDRONE_AE_TAILWHIP:
        {
            PitDroneDebugPrint(1, entity, "AnimEvent TAILWHIP");
            PitDroneTailWhip(drone);
            return MRES_Supercede;
        }

        case PITDRONE_AE_LEFTFOOT, PITDRONE_AE_RIGHTFOOT:
        {
            // These legacy foot events have no matching bullsquid handler.
            return MRES_Supercede;
        }
        }
    }

    if (EventMatches(event, g_iEventIncrementAmmo))
    {
        PitDroneDebugPrint(1, entity,
            "AnimEvent AE_WPN_INCREMENTAMMO: clip=%d ammo=%d",
            drone.Clip,
            drone.Ammo
        );
        ReloadPitDroneSpikes(drone);
        return MRES_Supercede;
    }

    if (EventMatches(event, g_iEventEatGib))
    {
        PitDroneDebugPrint(1, entity,
            "AnimEvent AE_EAT_GIB: clip=%d ammo=%d",
            drone.Clip,
            drone.Ammo
        );
        // Black Mesa has no CNPC_Bullsquid::OnFed. CAI_EatBehavior consumes the
        // ragdoll through AE_EAT_GIB, so this is the reliable equivalent hook.
        OnPitDroneFed(drone);

        // Do not block CAI_EatBehavior: it still has to consume the ragdoll and
        // perform Black Mesa's normal feeding/healing logic.
        return MRES_Ignored;
    }

    // The custom model must not execute CNPC_Bullsquid's ranged/bite/whip
    // handlers. Generic events and CAI_EatBehavior events continue normally.
    if (EventMatches(event, g_iEventSquidRangeAttack)
        || EventMatches(event, g_iEventSquidMeleeAttack1)
        || EventMatches(event, g_iEventSquidMeleeAttack2))
    {
        PitDroneDebugPrint(2, entity,
            "Blocked inherited bullsquid animation event id=%d",
            event
        );
        return MRES_Supercede;
    }

    return MRES_Ignored;
}

public MRESReturn Hook_DeathSound(int entity, DHookParam hParams)
{
    EmitPitDroneSound(SOUND_PITDRONE_DEATH, entity);
    return MRES_Supercede;
}

public MRESReturn Hook_AlertSound(int entity)
{
    EmitPitDroneSound(SOUND_PITDRONE_ALERT, entity);
    return MRES_Supercede;
}

public MRESReturn Hook_IdleSound(int entity)
{
    EmitPitDroneSound(SOUND_PITDRONE_IDLE, entity);
    return MRES_Supercede;
}

public MRESReturn Hook_PainSound(int entity, DHookParam hParams)
{
    EmitPitDroneSound(SOUND_PITDRONE_PAIN, entity);
    return MRES_Supercede;
}

static void FirePitDroneSpike(PitDrone drone)
{
    int entity = drone.index;

    if (drone.Clip <= 0)
    {
        PitDroneDebugPrint(1, entity, "FirePitDroneSpike aborted: clip is empty");
        return;
    }

    int enemy = GetEntPropEnt(entity, Prop_Data, "m_hEnemy");
    if (enemy <= 0 || !IsValidEntity(enemy))
    {
        PitDroneDebugPrint(1, entity,
            "FirePitDroneSpike aborted: invalid enemy=%d",
            enemy
        );
        return;
    }

    float shootPosition[3];
    float attachmentAngles[3];

    int attachment = drone.LookupAttachment("head");
    if (attachment <= 0 || !drone.GetAttachment(attachment, shootPosition, attachmentAngles))
    {
        drone.WorldSpaceCenter(shootPosition);

        float vforward[3], right[3], up[3];
        drone.GetVectors(vforward, right, up);
        ScaleVector(vforward, 20.0);
        ScaleVector(up, 12.0);
        AddVectors(shootPosition, vforward, shootPosition);
        AddVectors(shootPosition, up, shootPosition);
    }

    float targetPosition[3];
    CBaseEntity(enemy).WorldSpaceCenter(targetPosition);

    float speed = g_cvPitDroneSpitSpeed.FloatValue;
    if (GetEntProp(entity, Prop_Data, "m_nWaterLevel") == 3)
    {
        speed *= 0.5;
    }

    // Lightweight approximation of CAI_BaseNPC::GetShootEnemyDir: lead the
    // target using its current velocity and the spike's estimated flight time.
    float enemyVelocity[3];
    if (HasEntProp(enemy, Prop_Data, "m_vecAbsVelocity"))
    {
        GetEntPropVector(enemy, Prop_Data, "m_vecAbsVelocity", enemyVelocity);

        float distance = GetVectorDistance(shootPosition, targetPosition);
        float leadTime = distance / speed;
        if (leadTime > 1.0)
        {
            leadTime = 1.0;
        }

        targetPosition[0] += enemyVelocity[0] * leadTime;
        targetPosition[1] += enemyVelocity[1] * leadTime;
        targetPosition[2] += enemyVelocity[2] * leadTime;
    }

    float direction[3];
    MakeVectorFromPoints(shootPosition, targetPosition, direction);
    if (NormalizeVector(direction, direction) <= 0.0)
    {
        PitDroneDebugPrint(1, entity, "FirePitDroneSpike aborted: zero direction");
        return;
    }

    int spike = CreatePitDroneSpike(entity, shootPosition, direction, speed);
    if (spike == -1)
    {
        PitDroneDebugPrint(1, entity, "FirePitDroneSpike aborted: projectile creation failed");
        return;
    }

    EmitPitDroneSound(SOUND_PITDRONE_ATTACK, entity);

    int remainingSpikes = drone.Clip - 1;
    if (remainingSpikes < 0)
    {
        remainingSpikes = 0;
    }

    int previousClip = drone.Clip;
    drone.Clip = remainingSpikes;

    PitDroneDebugPrint(1, entity,
        "Fired grenade_spike #%d: clip %d -> %d speed=%.1f",
        spike,
        previousClip,
        remainingSpikes,
        speed
    );

    if (remainingSpikes == 0)
    {
        SchedulePitDroneSpikeRestore(drone);
    }

    if (HasEntProp(entity, Prop_Data, "m_flHungryTime"))
    {
        SetEntPropFloat(entity, Prop_Data, "m_flHungryTime", GetGameTime());
    }

    UpdateAmmoBodyGroups(drone);
}

static int CreatePitDroneSpike(
    int owner,
    const float origin[3],
    const float direction[3],
    float speed)
{
    int spike = CreateEntityByName(PITDRONE_SPIKE_CLASSNAME);
    if (spike == -1)
    {
        return -1;
    }

    if (!IsTrackedEdict(spike))
    {
        RemoveEntity(spike);
        return -1;
    }

    g_bPitDroneSpike[spike] = true;

    SDKHook(spike, SDKHook_TouchPost, Hook_PitDroneSpikeTouchPost);

    // CBlackMesaBaseDetonator's constructor leaves this at -1. The original
    // crossbow factory writes BMDetonatorID 6 before CGrenade_Bolt::Spawn.
    SetEntData(spike, g_iDetonatorIDOffset, BM_DETONATOR_ID_BOLT, 4, false);
    SetEntPropEnt(spike, Prop_Data, "m_hOwnerEntity", owner);

    float angles[3];
    GetVectorAngles(direction, angles);
    TeleportEntity(spike, origin, angles, NULL_VECTOR);

    DispatchSpawn(spike);

    float velocity[3];
    velocity[0] = direction[0] * speed;
    velocity[1] = direction[1] * speed;
    velocity[2] = direction[2] * speed;

    float angularVelocity[3] = {0.0, 0.0, 0.0};

    // grenade_spike derives from grenade_bolt, so CGrenade_Bolt::Init remains
    // valid and installs the native BoltTouch/flight state.
    SDKCall(g_hGrenadeBoltInit, spike, velocity, angularVelocity, owner);

    // Match CNPC_PitDrone's native implementation: SetDamage() changes the
    // CBaseGrenade damage field, then CGrenade_Bolt::BoltTouch performs the
    // actual hit, impact state and game-time RemoveBolt cleanup itself.
    SetEntPropFloat(
        spike,
        Prop_Data,
        "m_flDamage",
        g_cvPitDroneSpitDamage.FloatValue
    );

    // Spawn/Init selects the normal crossbow model, so replace it afterwards.
    SetEntityModel(spike, PITDRONE_SPIKE_MODEL);
    TeleportEntity(spike, NULL_VECTOR, NULL_VECTOR, velocity);
    ActivateEntity(spike);

    PitDroneDebugPrint(2, owner,
        "Created grenade_spike #%d damage=%.1f",
        spike,
        g_cvPitDroneSpitDamage.FloatValue
    );

    return spike;
}

public void Hook_PitDroneSpikeTouchPost(int spike, int other)
{
    if (!IsTrackedEdict(spike)
        || !IsValidEntity(spike)
        || !g_bPitDroneSpike[spike])
    {
        return;
    }

    // BoltTouch/SelectModel may switch a landed projectile back to the ordinary
    // crossbow model. Keep the derived grenade_spike visually distinct without
    // disturbing the native landed/RemoveBolt state. EF_NODRAW remains intact
    // when RemoveBolt has already hidden the projectile.
    SetEntityModel(spike, PITDRONE_SPIKE_MODEL);
}

static void PitDroneSlash(PitDrone drone)
{
    int target = TracePitDroneMelee(drone, g_cvPitDroneMeleeAttackRange.FloatValue);
    if (target <= 0)
    {
        PitDroneDebugPrint(1, drone.index,
            "Slash trace missed at range %.1f",
            g_cvPitDroneMeleeAttackRange.FloatValue
        );
        return;
    }

    PitDroneDebugPrint(1, drone.index, "Slash hit entity #%d", target);

    ApplyPitDroneViewPunch(target, g_cvZombieViewPunchSlashLeft);

    SDKHooks_TakeDamage(
        target,
        drone.index,
        drone.index,
        g_cvPitDroneSlashDamage.FloatValue,
        DMG_SLASH | DMG_ALWAYSGIB
    );

    EmitPitDroneSound(SOUND_PITDRONE_BITE, drone.index);

    float vforward[3], right[3], up[3];
    drone.GetVectors(vforward, right, up);

    float impulse[3];
    impulse[0] = right[0] * -100.0;
    impulse[1] = right[1] * -100.0;
    impulse[2] = 50.0;

    ApplyPitDroneImpulse(target, impulse, drone.index);
}

static void PitDroneBite(PitDrone drone)
{
    int target = TracePitDroneMelee(drone, g_cvPitDroneMeleeAttackRange.FloatValue);
    if (target <= 0)
    {
        PitDroneDebugPrint(1, drone.index,
            "Bite trace missed at range %.1f",
            g_cvPitDroneMeleeAttackRange.FloatValue
        );
        return;
    }

    PitDroneDebugPrint(1, drone.index, "Bite hit entity #%d", target);

    ApplyPitDroneViewPunch(target, g_cvBullsquidViewPunchBite);

    SDKHooks_TakeDamage(
        target,
        drone.index,
        drone.index,
        g_cvPitDroneSlashDamage.FloatValue,
        DMG_SLASH | DMG_ALWAYSGIB
    );

    EmitPitDroneSound(SOUND_PITDRONE_BITE, drone.index);

    float vforward[3], right[3], up[3];
    drone.GetVectors(vforward, right, up);

    float impulse[3];
    impulse[0] = 100.0 * (up[0] - vforward[0]);
    impulse[1] = 100.0 * (up[1] - vforward[1]);
    impulse[2] = 100.0 * (up[2] - vforward[2]);

    ApplyPitDroneImpulse(target, impulse, drone.index);
}

static void PitDroneTailWhip(PitDrone drone)
{
    int target = TracePitDroneMelee(drone, g_cvPitDroneMeleeAttackRange.FloatValue);
    if (target <= 0)
    {
        PitDroneDebugPrint(1, drone.index,
            "TailWhip trace missed at range %.1f",
            g_cvPitDroneMeleeAttackRange.FloatValue
        );
        return;
    }

    PitDroneDebugPrint(1, drone.index, "TailWhip hit entity #%d", target);

    ApplyPitDroneViewPunch(target, g_cvBullsquidViewPunchWhip);

    SDKHooks_TakeDamage(
        target,
        drone.index,
        drone.index,
        g_cvPitDroneSlashDamage.FloatValue,
        DMG_SLASH | DMG_ALWAYSGIB
    );

    float vforward[3], right[3], up[3];
    drone.GetVectors(vforward, right, up);

    float impulse[3];
    impulse[0] = 100.0 * (up[0] + 2.0 * right[0]);
    impulse[1] = 100.0 * (up[1] + 2.0 * right[1]);
    impulse[2] = 100.0 * (up[2] + 2.0 * right[2]);

    ApplyPitDroneImpulse(target, impulse, drone.index);
}

static int TracePitDroneMelee(PitDrone drone, float distance)
{
    float start[3];
    drone.WorldSpaceCenter(start);

    float vforward[3], right[3], up[3];
    drone.GetVectors(vforward, right, up);

    float end[3];
    end[0] = start[0] + vforward[0] * distance;
    end[1] = start[1] + vforward[1] * distance;
    end[2] = start[2] + vforward[2] * distance;

    float mins[3] = {-16.0, -16.0, -16.0};
    float maxs[3] = { 16.0,  16.0,  16.0};

    Handle trace = TR_TraceHullFilterEx(
        start,
        end,
        mins,
        maxs,
        MASK_SHOT_HULL,
        TraceFilter_IgnoreEntity,
        drone.index
    );

    int target = -1;
    if (TR_DidHit(trace))
    {
        target = TR_GetEntityIndex(trace);
    }

    delete trace;
    return target;
}

public bool TraceFilter_IgnoreEntity(int entity, int contentsMask, any ignoredEntity)
{
    return entity != ignoredEntity;
}

static void ApplyPitDroneImpulse(int target, const float baseImpulse[3], int source)
{
    if (!IsValidEntity(target))
    {
        return;
    }

    int flags = GetEntityFlags(target);
    MoveType moveType = GetEntityMoveType(target);

    if ((flags & (FL_NPC | FL_CLIENT)) == 0 && moveType != MOVETYPE_VPHYSICS)
    {
        return;
    }

    float scale = 1.0;
    if (HasEntProp(source, Prop_Send, "m_flModelScale"))
    {
        scale = GetEntPropFloat(source, Prop_Send, "m_flModelScale");
    }

    float velocity[3] = {0.0, 0.0, 0.0};
    if (HasEntProp(target, Prop_Data, "m_vecAbsVelocity"))
    {
        GetEntPropVector(target, Prop_Data, "m_vecAbsVelocity", velocity);
    }

    velocity[0] += baseImpulse[0] * scale;
    velocity[1] += baseImpulse[1] * scale;
    velocity[2] += baseImpulse[2] * scale;

    if (HasEntProp(target, Prop_Data, "m_hGroundEntity"))
    {
        SetEntPropEnt(target, Prop_Data, "m_hGroundEntity", -1);
    }

    TeleportEntity(target, NULL_VECTOR, NULL_VECTOR, velocity);
}

static void PitDroneHop(PitDrone drone)
{
    int entity = drone.index;

    if ((GetEntityFlags(entity) & FL_ONGROUND) != 0
        && HasEntProp(entity, Prop_Data, "m_hGroundEntity"))
    {
        SetEntPropEnt(entity, Prop_Data, "m_hGroundEntity", -1);
    }

    float gravityScale = 1.0;
    if (HasEntProp(entity, Prop_Data, "m_flGravity"))
    {
        gravityScale = GetEntPropFloat(entity, Prop_Data, "m_flGravity");
        if (gravityScale <= 0.0)
        {
            gravityScale = 1.0;
        }
    }

    float gravity = 800.0;
    if (g_cvGravity != null)
    {
        gravity = g_cvGravity.FloatValue;
    }
    gravity *= gravityScale;

    float velocity[3];
    GetEntPropVector(entity, Prop_Data, "m_vecAbsVelocity", velocity);
    velocity[2] += SquareRoot(gravity * 2.0 * 40.0);

    TeleportEntity(entity, NULL_VECTOR, NULL_VECTOR, velocity);
}

static float GetPitDroneEnemyDistance(PitDrone drone)
{
    int enemy = GetEntPropEnt(drone.index, Prop_Data, "m_hEnemy");
    if (enemy <= 0 || !IsValidEntity(enemy))
    {
        return -1.0;
    }

    float dronePosition[3];
    float enemyPosition[3];
    drone.WorldSpaceCenter(dronePosition);
    CBaseEntity(enemy).WorldSpaceCenter(enemyPosition);
    return GetVectorDistance(dronePosition, enemyPosition);
}

static float GetPitDroneEnemyFacingDot(PitDrone drone)
{
    int enemy = GetEntPropEnt(drone.index, Prop_Data, "m_hEnemy");
    if (enemy <= 0 || !IsValidEntity(enemy))
    {
        return -1.0;
    }

    float dronePosition[3];
    float enemyPosition[3];
    float direction[3];
    float vforward[3], right[3], up[3];

    drone.WorldSpaceCenter(dronePosition);
    CBaseEntity(enemy).WorldSpaceCenter(enemyPosition);
    MakeVectorFromPoints(dronePosition, enemyPosition, direction);
    if (NormalizeVector(direction, direction) <= 0.0)
    {
        return 1.0;
    }

    drone.GetVectors(vforward, right, up);
    return vforward[0] * direction[0]
        + vforward[1] * direction[1]
        + vforward[2] * direction[2];
}

static bool ShouldUsePitDroneMelee(PitDrone drone)
{
    float enemyDistance = GetPitDroneEnemyDistance(drone);
    bool useMelee = drone.Clip <= 0
        || (enemyDistance >= 0.0
            && enemyDistance <= g_cvPitDroneMeleeRange.FloatValue);

    int entity = drone.index;
    if (IsTrackedEdict(entity)
        && PitDroneDebugEnabled(1)
        && (!g_bPitDroneDebugModeKnown[entity]
            || g_bPitDroneDebugLastMeleeMode[entity] != useMelee))
    {
        g_bPitDroneDebugModeKnown[entity] = true;
        g_bPitDroneDebugLastMeleeMode[entity] = useMelee;

        PitDroneDebugPrint(1, entity,
            "Combat mode -> %s: clip=%d enemyDist=%.1f meleeRange=%.1f attackRange=%.1f",
            useMelee ? "MELEE" : "RANGED",
            drone.Clip,
            enemyDistance,
            g_cvPitDroneMeleeRange.FloatValue,
            g_cvPitDroneMeleeAttackRange.FloatValue
        );
    }

    return useMelee;
}

static void ConfigurePitDroneSpikeRestoreOutput(PitDrone drone)
{
    // Define a reusable self-connection once. FireEntityOutput supplies the
    // actual delay, so changing the convar affects the next depletion cycle.
    SetVariantString("OnRestoreSpikes !self:RestoreSpikes::0:-1");
    AcceptEntityInput(drone.index, "AddOutput");
}

static void SchedulePitDroneSpikeRestore(PitDrone drone)
{
    if (drone.SpikeRestorePending != 0)
    {
        PitDroneDebugPrint(2, drone.index,
            "Spike restore already pending"
        );
        return;
    }

    drone.SpikeRestorePending = 1;
    PitDroneDebugPrint(1, drone.index,
        "Scheduled full spike restore in %.2f seconds",
        g_cvPitDroneSpikeRestoreTime.FloatValue
    );
    drone.FireOutput(
        "OnRestoreSpikes",
        drone.index,
        g_cvPitDroneSpikeRestoreTime.FloatValue
    );
}

static void Input_RestorePitDroneSpikes(int entity, int activator, int caller)
{
    if (!IsValidEntity(entity))
    {
        return;
    }

    PitDrone drone = PitDrone(entity);
    drone.SpikeRestorePending = 0;

    if (HasEntProp(entity, Prop_Data, "m_iHealth")
        && GetEntProp(entity, Prop_Data, "m_iHealth") <= 0)
    {
        return;
    }

    int previousClip = drone.Clip;
    drone.Clip = MAX_PITDRONE_CLIP;
    UpdateAmmoBodyGroups(drone);

    PitDroneDebugPrint(1, entity,
        "Restored spikes: clip %d -> %d",
        previousClip,
        drone.Clip
    );
}

static void ApplyPitDroneViewPunch(int target, ConVar punchCvar)
{
    if (target < 1 || target > MaxClients
        || !IsClientInGame(target)
        || punchCvar == null)
    {
        return;
    }

    if (g_cvSuppressViewPunch != null && g_cvSuppressViewPunch.BoolValue)
    {
        return;
    }

    if (HasEntProp(target, Prop_Data, "m_hVehicle")
        && GetEntPropEnt(target, Prop_Data, "m_hVehicle") != -1)
    {
        return;
    }

    if (!HasEntProp(target, Prop_Data, "m_vecPunchAngleVel"))
    {
        return;
    }

    float punch[3];
    if (!ReadVectorConVar(punchCvar, punch))
    {
        return;
    }

    // CBasePlayer::ViewPunch adds angleOffset * 20 to m_vecPunchAngleVel.
    ScaleVector(punch, 20.0);

    float punchVelocity[3];
    GetEntPropVector(target, Prop_Data, "m_vecPunchAngleVel", punchVelocity);
    AddVectors(punchVelocity, punch, punchVelocity);
    SetEntPropVector(target, Prop_Data, "m_vecPunchAngleVel", punchVelocity);
}

static bool ReadVectorConVar(ConVar convar, float output[3])
{
    char value[96];
    char parts[3][24];

    convar.GetString(value, sizeof(value));
    int count = ExplodeString(
        value,
        " ",
        parts,
        sizeof(parts),
        sizeof(parts[])
    );

    if (count < 3)
    {
        return false;
    }

    output[0] = StringToFloat(parts[0]);
    output[1] = StringToFloat(parts[1]);
    output[2] = StringToFloat(parts[2]);
    return true;
}

static void ReloadPitDroneSpikes(PitDrone drone)
{
    int clip = drone.Clip;
    int ammo = drone.Ammo;

    if (clip >= MAX_PITDRONE_CLIP || ammo <= 0)
    {
        return;
    }

    int transfer = MAX_PITDRONE_CLIP - clip;
    if (transfer > ammo)
    {
        transfer = ammo;
    }

    drone.Clip = clip + transfer;
    drone.Ammo = ammo - transfer;
    UpdateAmmoBodyGroups(drone);
}

static void OnPitDroneFed(PitDrone drone)
{
    drone.Ammo = drone.Ammo + MAX_PITDRONE_CLIP;
    EmitPitDroneSound(SOUND_PITDRONE_EAT, drone.index);
}

static void UpdateAmmoBodyGroups(PitDrone drone)
{
    int body = 1 + MAX_PITDRONE_CLIP - drone.Clip;
    body = ClampInt(body, 0, 1 + MAX_PITDRONE_CLIP);
    SetEntProp(drone.index, Prop_Send, "m_nBody", body);
}

static void ApplyPitDroneHull(int entity)
{
    if (HasEntProp(entity, Prop_Data, "m_eHull"))
    {
        SetEntProp(entity, Prop_Data, "m_eHull", PITDRONE_HULL_MEDIUM);
    }

    SDKCall(
        g_hBaseEntitySetSize,
        entity,
        g_vecPitDroneHullMins,
        g_vecPitDroneHullMaxs
    );
}

static void ResolveAnimationEvents()
{
    if (g_hEventListIndexForName == null)
    {
        return;
    }

    ResolveEvent(g_iEventIncrementAmmo, "AE_WPN_INCREMENTAMMO");
    ResolveEvent(g_iEventEatGib, "AE_EAT_GIB");

    ResolveEvent(g_iEventSquidRangeAttack, "AE_SQUID_RANGE_ATTACK1");
    ResolveEvent(g_iEventSquidMeleeAttack1, "AE_SQUID_MELEE_ATTACK1");
    ResolveEvent(g_iEventSquidMeleeAttack2, "AE_SQUID_MELEE_ATTACK2");
}

static void ResolveEvent(int &eventID, const char[] eventName)
{
    if (eventID >= 0)
    {
        return;
    }

    eventID = SDKCall(g_hEventListIndexForName, eventName);
}

static bool IsNamedAnimationEvent(Address eventAddress)
{
    int eventType = LoadFromAddress(
        eventAddress + view_as<Address>(16),
        NumberType_Int32
    );

    return (eventType & AE_TYPE_NEWEVENTSYSTEM) != 0;
}

static int ReadAnimationEventID(Address eventAddress)
{
    int rawEvent = LoadFromAddress(eventAddress, NumberType_Int32);
    int eventType = LoadFromAddress(
        eventAddress + view_as<Address>(16),
        NumberType_Int32
    );

    if ((eventType & AE_TYPE_NEWEVENTSYSTEM) != 0)
    {
        return (rawEvent >>> 16) & 0xFFFF;
    }

    return rawEvent;
}

static bool EventMatches(int event, int expected)
{
    return expected >= 0 && event == expected;
}

static void PrecachePitDroneResources()
{
    int pitDroneModelIndex = PrecacheModel(PITDRONE_MODEL, true);
    int spikeModelIndex = PrecacheModel(PITDRONE_SPIKE_MODEL, true);

    if (pitDroneModelIndex <= 0)
    {
        LogError("[PitDrone] Failed to precache model: %s", PITDRONE_MODEL);
    }

    if (spikeModelIndex <= 0)
    {
        LogError("[PitDrone] Failed to precache model: %s", PITDRONE_SPIKE_MODEL);
    }

    PrecachePitDroneScriptSound(SOUND_PITDRONE_IDLE);
    PrecachePitDroneScriptSound(SOUND_PITDRONE_PAIN);
    PrecachePitDroneScriptSound(SOUND_PITDRONE_ALERT);
    PrecachePitDroneScriptSound(SOUND_PITDRONE_DEATH);
    PrecachePitDroneScriptSound(SOUND_PITDRONE_ATTACK);
    PrecachePitDroneScriptSound(SOUND_PITDRONE_FOUNDENEMY);
    PrecachePitDroneScriptSound(SOUND_PITDRONE_GROWL);
    PrecachePitDroneScriptSound(SOUND_PITDRONE_TAILWHIP);
    PrecachePitDroneScriptSound(SOUND_PITDRONE_BITE);
    PrecachePitDroneScriptSound(SOUND_PITDRONE_EAT);
}

static void PrecachePitDroneScriptSound(const char[] soundName)
{
    if (!PrecacheScriptSound(soundName))
    {
        LogError("[PitDrone] Game-sound entry '%s' was not found. Add its sound script to game_sounds_manifest.txt.", soundName);
    }
}

static void EmitPitDroneSound(const char[] soundName, int entity)
{
    if (!EmitGameSoundToAll(soundName, entity))
    {
        LogError("[PitDrone] Failed to emit game-sound entry: %s", soundName);
    }
}

static bool PitDroneDebugEnabled(int level)
{
    return g_cvPitDroneDebug != null
        && g_cvPitDroneDebug.IntValue >= level;
}

static void PitDroneDebugPrint(int level, int entity, const char[] format, any ...)
{
    if (!PitDroneDebugEnabled(level))
    {
        return;
    }

    char message[512];
    VFormat(message, sizeof(message), format, 4);

    if (entity > 0)
    {
        PrintToServer("[PitDrone DEBUG L%d #%d] %s", level, entity, message);
    }
    else
    {
        PrintToServer("[PitDrone DEBUG L%d] %s", level, message);
    }
}

static void ResetPitDroneDebugState(int entity)
{
    if (entity < 0 || entity >= MAX_TRACKED_EDICTS)
    {
        return;
    }

    g_bPitDroneDebugModeKnown[entity] = false;
    g_bPitDroneDebugLastMeleeMode[entity] = false;
    g_iPitDroneDebugLastSelectedSchedule[entity] = -2147483647;
}

static void GetPitDroneScheduleName(int schedule, char[] buffer, int maxLength)
{
    switch (schedule)
    {
        case SCHED_IDLE_STAND:
        {
            strcopy(buffer, maxLength, "SCHED_IDLE_STAND");
        }
        case SCHED_ALERT_STAND:
        {
            strcopy(buffer, maxLength, "SCHED_ALERT_STAND");
        }
        case SCHED_COMBAT_FACE:
        {
            strcopy(buffer, maxLength, "SCHED_COMBAT_FACE");
        }
        case SCHED_CHASE_ENEMY:
        {
            strcopy(buffer, maxLength, "SCHED_CHASE_ENEMY");
        }
        case SCHED_CHASE_ENEMY_FAILED:
        {
            strcopy(buffer, maxLength, "SCHED_CHASE_ENEMY_FAILED");
        }
        case SCHED_ESTABLISH_LINE_OF_FIRE:
        {
            strcopy(buffer, maxLength, "SCHED_ESTABLISH_LINE_OF_FIRE");
        }
        case SCHED_MELEE_ATTACK1:
        {
            strcopy(buffer, maxLength, "SCHED_MELEE_ATTACK1");
        }
        case SCHED_MELEE_ATTACK2:
        {
            strcopy(buffer, maxLength, "SCHED_MELEE_ATTACK2");
        }
        case SCHED_RANGE_ATTACK1:
        {
            strcopy(buffer, maxLength, "SCHED_RANGE_ATTACK1");
        }
        case SCHED_RANGE_ATTACK2:
        {
            strcopy(buffer, maxLength, "SCHED_RANGE_ATTACK2");
        }
        case SCHED_HIDE_AND_RELOAD:
        {
            strcopy(buffer, maxLength, "SCHED_HIDE_AND_RELOAD");
        }
        default:
        {
            Format(buffer, maxLength, "SCHED_%d", schedule);
        }
    }
}

static void PitDroneDebugScheduleChange(
    int level,
    int entity,
    const char[] source,
    int oldSchedule,
    int newSchedule)
{
    if (!PitDroneDebugEnabled(level))
    {
        return;
    }

    char oldName[64];
    char newName[64];
    GetPitDroneScheduleName(oldSchedule, oldName, sizeof(oldName));
    GetPitDroneScheduleName(newSchedule, newName, sizeof(newName));

    PitDroneDebugPrint(level, entity,
        "%s: %s (%d) -> %s (%d)",
        source,
        oldName,
        oldSchedule,
        newName,
        newSchedule
    );
}

static void DebugPitDroneSelectedSchedule(
    PitDrone drone,
    int selectedSchedule,
    bool useMelee)
{
    if (!PitDroneDebugEnabled(2))
    {
        return;
    }

    int entity = drone.index;
    if (!IsTrackedEdict(entity))
    {
        return;
    }

    bool changed = g_iPitDroneDebugLastSelectedSchedule[entity]
        != selectedSchedule;

    if (!changed && !PitDroneDebugEnabled(3))
    {
        return;
    }

    g_iPitDroneDebugLastSelectedSchedule[entity] = selectedSchedule;

    char scheduleName[64];
    GetPitDroneScheduleName(selectedSchedule, scheduleName, sizeof(scheduleName));

    PitDroneDebugPrint(2, entity,
        "SelectSchedule base result: %s (%d), clip=%d melee=%d enemyDist=%.1f facingDot=%.3f",
        scheduleName,
        selectedSchedule,
        drone.Clip,
        useMelee,
        GetPitDroneEnemyDistance(drone),
        GetPitDroneEnemyFacingDot(drone)
    );
}

static void LoadVirtualHook(
    GameData gameConfig,
    DynamicHook &hook,
    const char[] functionName)
{
    hook = DynamicHook.FromConf(gameConfig, functionName);
    if (hook == null)
    {
        SetFailState("Failed to create DynamicHook: %s", functionName);
    }
}

static void PrepareEventListSDKCall(GameData gameConfig)
{
    StartPrepSDKCall(SDKCall_Static);
    if (!PrepSDKCall_SetFromConf(gameConfig, SDKConf_Signature, "EventList_IndexForName"))
    {
        SetFailState("Missing signature: EventList_IndexForName");
    }

    PrepSDKCall_AddParameter(SDKType_String, SDKPass_Pointer);
    PrepSDKCall_SetReturnInfo(SDKType_PlainOldData, SDKPass_Plain);

    g_hEventListIndexForName = EndPrepSDKCall();
    if (g_hEventListIndexForName == null)
    {
        SetFailState("Failed to prepare SDKCall: EventList_IndexForName");
    }
}

static void PrepareGrenadeBoltInitSDKCall(GameData gameConfig)
{
    int offset = GameConfGetOffset(gameConfig, "CGrenade_Bolt::Init");
    if (offset < 0)
    {
        SetFailState("Missing offset: CGrenade_Bolt::Init");
    }

    StartPrepSDKCall(SDKCall_Entity);
    PrepSDKCall_SetVirtual(offset);
    PrepSDKCall_AddParameter(SDKType_Vector, SDKPass_ByRef);
    PrepSDKCall_AddParameter(SDKType_Vector, SDKPass_ByRef);
    PrepSDKCall_AddParameter(SDKType_CBaseEntity, SDKPass_Pointer);

    g_hGrenadeBoltInit = EndPrepSDKCall();
    if (g_hGrenadeBoltInit == null)
    {
        SetFailState("Failed to prepare SDKCall: CGrenade_Bolt::Init");
    }
}

static void PrepareBaseEntitySetSizeSDKCall(GameData gameConfig)
{
    StartPrepSDKCall(SDKCall_Entity);
    if (!PrepSDKCall_SetFromConf(gameConfig, SDKConf_Signature, "CBaseEntity::SetSize"))
    {
        SetFailState("Missing signature: CBaseEntity::SetSize");
    }

    PrepSDKCall_AddParameter(SDKType_Vector, SDKPass_ByRef);
    PrepSDKCall_AddParameter(SDKType_Vector, SDKPass_ByRef);

    g_hBaseEntitySetSize = EndPrepSDKCall();
    if (g_hBaseEntitySetSize == null)
    {
        SetFailState("Failed to prepare SDKCall: CBaseEntity::SetSize");
    }
}

public Action Command_CreatePitDrone(int client, int args)
{
    if (client <= 0 || client > MaxClients || !IsClientInGame(client))
    {
        ReplyToCommand(client, "[PitDrone] This command must be used by a player.");
        return Plugin_Handled;
    }

    float eyePosition[3];
    float eyeAngles[3];
    GetClientEyePosition(client, eyePosition);
    GetClientEyeAngles(client, eyeAngles);

    Handle trace = TR_TraceRayFilterEx(
        eyePosition,
        eyeAngles,
        MASK_NPCSOLID,
        RayType_Infinite,
        TraceFilter_IgnoreEntity,
        client
    );

    float spawnPosition[3];
    TR_GetEndPosition(spawnPosition, trace);
    delete trace;

    spawnPosition[2] += 4.0;

    int entity = CreateEntityByName(PITDRONE_CLASSNAME);
    if (entity == -1)
    {
        ReplyToCommand(client, "[PitDrone] CreateEntityByName failed.");
        return Plugin_Handled;
    }

    float spawnAngles[3] = {0.0, 0.0, 0.0};
    spawnAngles[1] = eyeAngles[1] + 180.0;

    TeleportEntity(entity, spawnPosition, spawnAngles, NULL_VECTOR);
    DispatchSpawn(entity);
    ActivateEntity(entity);

    ReplyToCommand(client, "[PitDrone] Created npc_pitdrone #%d.", entity);
    return Plugin_Handled;
}

static bool IsTrackedEdict(int entity)
{
    return entity > 0 && entity < MAX_TRACKED_EDICTS;
}

static int ClampInt(int value, int minimum, int maximum)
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
