#pragma newdecls required
#pragma semicolon 1

#include <sourcemod>
#include <sdkhooks>
#include <sdktools>
#include <sdktools_functions>
#include <dhooks>

// Exact float stored by the original SMX (0x4E281B27).
#define SENTRY_FRICTION_MARKER 705087936.0

// entity capabilities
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

//------------------------------------------------------
// m_lifeState values
//------------------------------------------------------
enum LifeState_t
{
	LIFE_ALIVE = 0,			// alive
	LIFE_DYING = 1,			// playing death animation or still falling off of a ledge waiting to hit ground
	LIFE_DEAD = 2,			// dead. lying still.
	LIFE_RESPAWNABLE = 3,
	LIFE_DISCARDBODY = 4,
}

enum TurretCustomEffects_t
{
	TURRET_FLARE = 0,
	TURRET_SPOTLIGHT = 1,
	TURRET_SPRITE = 2,
}

#define TASK_DIE 113
#define DEATH_DELAY 3.0

#define MAX_FORMAT 256
#define MAX_KEY 32
#define MAX_VALUE 1024

DynamicHook hkBaseEntityEvent_Killed;
DynamicHook hkBaseSentryShootSound;
DynamicHook hkBaseSentryRetractSound;
DynamicHook hkBaseSentryDeploySound;
DynamicHook hkBaseSentryMotorSound;
DynamicHook hkBaseSentryAimGun;
DynamicHook hkBaseNPCRunTask;
DynamicHook hkBaseNPCRunAI;
DynamicHook hkUpdateOnRemove;
DynamicHook hkGroundPreferredCarryAngles;
DynamicHook hkBaseEntityOnRestore;
DynamicHook hkBaseNPCShouldSavePhysics;
DynamicHook hkBasEntityObjectCaps;
	
ConVar sv_hcad_sentry_ceiling_spotlight;
ConVar sv_hcad_sentry_smoke_life_time;
ConVar sv_hcad_sentry_lensflare;
ConVar sv_hcad_sentry_ground_sprite;
ConVar sv_hcad_sentry_ceiling_broken_anim_num;
ConVar sv_hcad_sentry_ground_broken_anim_num;
ConVar sv_hcad_sentry_ceiling_muzzle_dlight_r;
ConVar sv_hcad_sentry_ceiling_muzzle_dlight_g;
ConVar sv_hcad_sentry_ceiling_muzzle_dlight_b;
ConVar sv_hcad_sentry_ceiling_muzzle_dlight_exponent;
ConVar sv_hcad_sentry_ceiling_muzzle_dlight_radius;
ConVar sv_hcad_sentry_ceiling_muzzle_dlight_decay;
ConVar sv_hcad_sentry_ceiling_muzzle_dlight_time;
ConVar sv_hcad_sentry_ceiling_muzzle_dlight_enabled;
ConVar sv_hcad_sentry_ground_fixbbox;
ConVar sv_hcad_sentry_ground_hl2_styled_pickup;

int g_iGroundPickupInterfaceOffset = -1;

ArrayList g_iGroundPreferredCarryAnglesHook;

public Plugin myinfo = {
    name = "[HCAD] Improved Turrets",
    author = "MyGamepedia",
    description = "Improves turrets and fixes multiple bugs and issues I hated.",
    version = "2.0", //i had to make new plugin version by 90%, the old code was really bad (and buggy)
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
// Purpose: Init plugin.
//-----------------------------------------------------------------------------
public void OnPluginStart()
{
    GameData gameConfig = LoadGameConfigFile("xenbase.games");
    if (gameConfig == null)
    {
        SetFailState("Failed to load gamedata: xenbase.games.txt");
    }
	
    LoadDHookVirtual(gameConfig, hkBaseEntityEvent_Killed,"CBaseEntity::Event_Killed");
    LoadDHookVirtual(gameConfig, hkBaseSentryShootSound, "CAI_BaseSentry::ShootSound");
    LoadDHookVirtual(gameConfig, hkBaseSentryRetractSound, "CAI_BaseSentry::RetractSound");
    LoadDHookVirtual(gameConfig, hkBaseSentryDeploySound, "CAI_BaseSentry::DeploySound");
	LoadDHookVirtual(gameConfig, hkBaseSentryMotorSound, "CAI_BaseSentry::MotorSound");
	LoadDHookVirtual(gameConfig, hkBaseSentryAimGun, "CAI_BaseSentry::AimGun");
	LoadDHookVirtual(gameConfig, hkBaseNPCRunTask, "CAI_BaseNPC::RunTask");
	LoadDHookVirtual(gameConfig, hkBaseNPCRunAI, "CAI_BaseNPC::RunAI");
	LoadDHookVirtual(gameConfig, hkUpdateOnRemove, "CBaseEntity::UpdateOnRemove");
	LoadDHookVirtual(gameConfig, hkGroundPreferredCarryAngles, "CDefaultPlayerPickupVPhysics::PreferredCarryAngles");
	LoadDHookVirtual(gameConfig, hkBaseEntityOnRestore, "CBaseEntity::OnRestore");
	LoadDHookVirtual(gameConfig, hkBaseNPCShouldSavePhysics, "CAI_BaseNPC::ShouldSavePhysics");
	LoadDHookVirtual(gameConfig, hkBasEntityObjectCaps, "CBaseEntity::ObjectCaps");
	
	g_iGroundPickupInterfaceOffset = GameConfGetOffset(gameConfig, "CNPC_Sentry_Ground::CDefaultPlayerPickupVPhysics");
	
	if (g_iGroundPickupInterfaceOffset < 0)
	{
		SetFailState("Could not obtain CNPC_Sentry_Ground pickup-interface offset");
	}
	
    delete gameConfig;
	
	g_iGroundPreferredCarryAnglesHook = new ArrayList();

    sv_hcad_sentry_ceiling_spotlight = CreateConVar(
        "sv_hcad_sentry_ceiling_spotlight",
        "1",
        "Enable sentry ceiling alarm spotlight effect.",
        FCVAR_NONE,
        true,
        0.0,
        true,
        1.0
    );

    sv_hcad_sentry_ground_sprite = CreateConVar(
        "sv_hcad_sentry_ground_sprite",
        "1",
        "Enable sentry ground alarm sprite.",
        FCVAR_NONE,
        true,
        0.0,
        true,
        1.0
    );
	
	sv_hcad_sentry_lensflare = CreateConVar(
        "sv_hcad_sentry_lensflare",
        "1",
        "Enable sentry lens flare for eyes.",
        FCVAR_NONE,
        true,
        0.0,
        true,
        1.0
    );
	
	sv_hcad_sentry_smoke_life_time = CreateConVar(
        "sv_hcad_sentry_smoke_life_time",
        "10.0",
        "Smake life time after sentry death.",
        FCVAR_NONE);
		
	sv_hcad_sentry_ceiling_broken_anim_num = CreateConVar(
        "sv_hcad_sentry_ceiling_broken_anim_num",
        "10",
        "Index of death animation used by custom death logic for ceiling turret.",
        FCVAR_NONE);
		
	sv_hcad_sentry_ground_broken_anim_num = CreateConVar(
        "sv_hcad_sentry_ground_broken_anim_num",
        "10",
        "Index of death animation used by custom death logic for ground turret.",
        FCVAR_NONE);
		
	sv_hcad_sentry_ceiling_muzzle_dlight_r = CreateConVar(
        "sv_hcad_sentry_ceiling_muzzle_dlight_r",
        "255",
        "Red color value for ceiling turret muzzle flash light.",
        FCVAR_NONE, true, 0.0, true, 255.0);
		
	sv_hcad_sentry_ceiling_muzzle_dlight_g = CreateConVar(
        "sv_hcad_sentry_ceiling_muzzle_dlight_g",
        "192",
        "Green color value for ceiling turret muzzle flash light.",
        FCVAR_NONE, true, 0.0, true, 255.0);
		
	sv_hcad_sentry_ceiling_muzzle_dlight_b = CreateConVar(
        "sv_hcad_sentry_ceiling_muzzle_dlight_b",
        "64",
        "Blue color value for ceiling turret muzzle flash light.",
        FCVAR_NONE, true, 0.0, true, 255.0);
		
	sv_hcad_sentry_ceiling_muzzle_dlight_exponent = CreateConVar(
        "sv_hcad_sentry_ceiling_muzzle_dlight_exponent",
        "5",
        "Exponent value for ceiling turret muzzle flash light.",
        FCVAR_NONE);
		
	sv_hcad_sentry_ceiling_muzzle_dlight_radius = CreateConVar(
        "sv_hcad_sentry_ceiling_muzzle_dlight_radius",
        "100.0",
        "Radius value for ceiling turret muzzle flash light.",
        FCVAR_NONE);

	sv_hcad_sentry_ceiling_muzzle_dlight_time = CreateConVar(
        "sv_hcad_sentry_ceiling_muzzle_dlight_time",
        "0.25",
        "Time value for ceiling turret muzzle flash light.",
        FCVAR_NONE);
		
	sv_hcad_sentry_ceiling_muzzle_dlight_decay = CreateConVar(
        "sv_hcad_sentry_ceiling_muzzle_dlight_decay",
        "0.25",
        "Decay value for ceiling turret muzzle flash light.",
        FCVAR_NONE);
		
	sv_hcad_sentry_ceiling_muzzle_dlight_enabled = CreateConVar(
        "sv_hcad_sentry_ceiling_muzzle_dlight_enabled",
        "1",
        "Allow ceiling turret muzzle flash light creation.",
        FCVAR_NONE,
        true,
        0.0,
        true,
        1.0
    );
	
	sv_hcad_sentry_ground_fixbbox = CreateConVar(
        "sv_hcad_sentry_ground_fixbbox",
        "1",
        "Fix Bounding Box values for ground turret.",
        FCVAR_NONE,
        true,
        0.0,
        true,
        1.0
    );
	
	sv_hcad_sentry_ground_hl2_styled_pickup = CreateConVar(
        "sv_hcad_sentry_ground_hl2_styled_pickup",
        "1",
        "Use custom preferred carry angles so the ground turret will always look forward.",
        FCVAR_NONE,
        true,
        0.0,
        true,
        1.0
    );
}

//-----------------------------------------------------------------------------
// Purpose: Hook turret creatiion.
//-----------------------------------------------------------------------------
public void OnEntityCreated(int entity, const char[] classname) 
{
	if (StrEqual(classname, "npc_sentry_ceiling"))
	{
		PrecacheSound("npc/sentry_ground/die.wav", true); //precache sound so it can be played
		
		/*
		DHookEntity(hkBaseSentryDeploySound, false, entity, _, Hook_SentryCeilingDeploySound);
		*/
		
		DHookEntity(hkBaseEntityEvent_Killed, true, entity, _, Hook_SentryCeilingEventKilledPost);
		DHookEntity(hkBaseSentryAimGun, false, entity, _, Hook_SentryCeilingAimGun);
		DHookEntity(hkBaseNPCRunTask, false, entity, _, Hook_SentryCeilingRunTask);
		DHookEntity(hkBaseSentryMotorSound, false, entity, _, Hook_SentryCeilingMotorSound);
		DHookEntity(hkBaseSentryRetractSound, false, entity, _, Hook_SentryCeilingRetractSound);
		DHookEntity(hkBaseSentryShootSound, false, entity, _, Hook_SentryCeilingShootSound);
		DHookEntity(hkBaseEntityOnRestore, false, entity, _, Hook_SentryCeilingOnRestore);
		
		SDKHook(entity, SDKHook_OnTakeDamagePost, Hook_SentryOnTakeDamagePost);
		
		RequestFrame(Hook_SentryCeilingSpawnPost, EntIndexToEntRef(entity));
		
		return;
	}
	else if (StrEqual(classname, "npc_sentry_ground"))
	{	
		//DHookEntity(hkBaseSentryDeploySound, false, entity, _, Hook_SentryGroundDeploySound);
		DHookEntity(hkBaseEntityEvent_Killed, true, entity, _, Hook_SentryGroundEventKilledPost);
		DHookEntity(hkBaseSentryRetractSound, false, entity, _, Hook_SentryGroundRetractSound);
		DHookEntity(hkBaseSentryMotorSound, false, entity, _, Hook_SentryGroundMotorSound);
		DHookEntity(hkBaseNPCRunTask, false, entity, _, Hook_SentryGroundRunTask);
		DHookEntity(hkBaseNPCRunAI, true, entity, _, Hook_SentryGroundRunAIPost); //i wasted 6 hours to find out what makes it wrong...
		DHookEntity(hkUpdateOnRemove, false, entity, _, Hook_SentryGroundUpdateOnRemove);
		DHookEntity(hkBaseEntityOnRestore, false, entity, _, Hook_SentryGroundOnRestore);
		DHookEntity(hkBaseNPCShouldSavePhysics, false, entity, _, Hook_SentryGroundShouldSavePhysics);
		
		SDKHook(entity, SDKHook_OnTakeDamage, Hook_SentryGroundOnTakeDamage);
		SDKHook(entity, SDKHook_OnTakeDamagePost, Hook_SentryOnTakeDamagePost);
		
		RequestFrame(Hook_SentryGroundSpawnPost, EntIndexToEntRef(entity));
		
		return;
	}
}

//-----------------------------------------------------------------------------
// Purpose: npc_sentry_ground spawn post hook.
//-----------------------------------------------------------------------------
public void Hook_SentryGroundSpawnPost(int iEntRef)
{
	int iEntIndex = EntRefToEntIndex(iEntRef);
	
	//REPORT ME IF THIS WON'T BE ENOUGH!
	if (!IsValidEntity(iEntIndex) || iEntIndex == -1 || GetEntPropFloat(iEntIndex, Prop_Data, "m_flFriction") == 42.0)
		return;
	
	SetEntPropFloat(iEntIndex, Prop_Data, "m_flFriction", 42.0);
		
	if (sv_hcad_sentry_ground_sprite.BoolValue)
	{
		//create new sprite entity
		int sprite = CreateEntityByName("env_sprite");
		
		if (sprite != -1)
		{
			PrecacheModel("sprites/light_glow01.vmt", true);
			DispatchKeyValue(sprite, "model", "sprites/light_glow01.vmt"); //texture. alt:sprites/glow1.vmt
			DispatchKeyValue(sprite, "rendercolor", "255 0 0"); //color
			DispatchKeyValue(sprite, "renderamt", "255"); //alpha
			DispatchKeyValue(sprite, "rendermode", "9"); //World Space Glow
			DispatchKeyValue(sprite, "scale", "0.10"); //sprite scale
			DispatchKeyValue(sprite, "hdrcolorscale", "1.0"); //brightness 
			DispatchKeyValue(sprite, "glowproxysize", "1.0"); //glow proxy size
			DispatchKeyValue(sprite, "spawnflags", "0"); //disabled
			
			SetEntPropFloat(sprite, Prop_Data, "m_flFriction", SENTRY_FRICTION_MARKER);
			
			DHookEntity(hkBasEntityObjectCaps, true, sprite, _, Hook_SpriteObjectCaps);
			
			DispatchSpawn(sprite); //spawn new sprite

			//the name is the new name for sprite + turret's index
			char name[64];
			Format(name, sizeof(name), "sprite_SentryGround_%d", iEntRef);
			DispatchKeyValue(sprite, "targetname", name);

			//attach entity to activator (turret)
			SetVariantString("!activator");
			AcceptEntityInput(sprite, "SetParent", iEntIndex);

			//set parent attachment via AddOutput + FireUser1
			char output[128];
			Format(output, sizeof(output), "OnUser1 %s,SetParentAttachment,alarm,0.00,1", name);
			SetVariantString(output);
			AcceptEntityInput(sprite, "AddOutput");
			Format(output, sizeof(output), "OnUser1 %s,HideSprite,,0.00,1", name);
			SetVariantString(output);
			AcceptEntityInput(sprite, "AddOutput");
			
			AcceptEntityInput(sprite, "FireUser1");
		}
	}

	if (sv_hcad_sentry_lensflare.BoolValue)
	{
		CreateLensflare(iEntIndex);
	}
	
	int iBeam = GetEntPropEnt(iEntIndex, Prop_Data, "m_hBeam");
	
	if (iBeam != -1)
	{
		DHookEntity(hkBasEntityObjectCaps, true, iBeam, _, Hook_BeamObjectCaps);
	}
	
	int iBeamEnd = GetEntPropEnt(iEntIndex, Prop_Data, "m_hBeamEnd");
	
	if (iBeamEnd != -1)
	{
		DHookEntity(hkBasEntityObjectCaps, true, iBeamEnd, _, Hook_SpriteObjectCaps);
	}
	
	int iBeamGlow = GetEntPropEnt(iEntIndex, Prop_Data, "m_hBeamGlow");
	
	if (iBeamGlow != -1)
	{
		DHookEntity(hkBasEntityObjectCaps, true, iBeamGlow, _, Hook_SpriteObjectCaps);
	}
	
	if (sv_hcad_sentry_ground_hl2_styled_pickup.BoolValue)
	{
		InstallGroundPreferredCarryAnglesHook(iEntIndex);
	}
}

//-----------------------------------------------------------------------------
// Purpose: npc_sentry_ceiling spawn post hook.
//-----------------------------------------------------------------------------
public void Hook_SentryCeilingSpawnPost(int iEntRef)
{
	int iEntIndex = EntRefToEntIndex(iEntRef);
	
	//REPORT ME IF THIS WON'T BE ENOUGH!
	if (!IsValidEntity(iEntIndex) || iEntIndex == -1 || GetEntPropFloat(iEntIndex, Prop_Data, "m_flFriction") == 42.0)
		return;
	
	SetEntPropFloat(iEntIndex, Prop_Data, "m_flFriction", 42.0);
	
	SetEntProp(iEntIndex, Prop_Send, "m_nSkin", 1); //set disabled turret skin for spawned turret
	
	//remove the barely visible newlight_spot
	int iLight = GetEntPropEnt(iEntIndex, Prop_Data, "m_hLight");
	if(iLight != -1)
	{
		AcceptEntityInput(iLight, "Kill");
	}
	
	if (sv_hcad_sentry_ceiling_spotlight.BoolValue)
	{
		//create new spotlight entity
		int spotlight = CreateEntityByName("point_spotlight");
		if (spotlight != -1)
		{
			//we need to get turret's pos and shift the last pos value by -7, so we will attach entity properly
			//because the attachment's view angle isn't proper for some reason
			float origin[3];
			GetEntPropVector(iEntIndex, Prop_Send, "m_vecOrigin", origin);

			origin[2] -= 7;

			float angles[3] = {90.0, 0.0, 0.0};
			
			//set vectors we need
			TeleportEntity(spotlight, origin, angles, NULL_VECTOR);

			DispatchKeyValue(spotlight, "rendercolor", "255 0 0"); //color
			DispatchKeyValue(spotlight, "spotlightlength", "20"); //beam length
			DispatchKeyValue(spotlight, "spotlightwidth", "15"); //beam width
			DispatchKeyValue(spotlight, "hdrcolorscale", "0.3"); //transparency 
			DispatchKeyValue(spotlight, "spawnflags", "2"); //no dlight
			
			SetEntPropFloat(spotlight, Prop_Data, "m_flFriction", SENTRY_FRICTION_MARKER);
			
			DispatchSpawn(spotlight); //spawn new spotlight

			//the name is the new name for spotlight + turret's index
			char name[64];
			Format(name, sizeof(name), "Spotlight_SentryCeiling_%d", iEntRef);
			DispatchKeyValue(spotlight, "targetname", name);

			//attach entity to activator (turret)
			SetVariantString("!activator");
			AcceptEntityInput(spotlight, "SetParent", iEntIndex);

			//set parent attachment maintain offset via AddOutput + FireUser1
			char output[128];
			Format(output, sizeof(output), "OnUser1 %s,SetParentAttachmentMaintainOffset,alarm,0.00,1", name);
			SetVariantString(output);
			AcceptEntityInput(spotlight, "AddOutput");
			
			AcceptEntityInput(spotlight, "FireUser1");
		}
	}
	
	if (sv_hcad_sentry_lensflare.BoolValue)
	{
		CreateLensflare(iEntIndex);
	}
}

//-----------------------------------------------------------------------------
// Purpose: Stop think to prevent endless sparks appear once the animation is finished.
//-----------------------------------------------------------------------------
public void Hook_SentryThink(int iEntIndex)
{
	if (GetEntPropFloat(iEntIndex, Prop_Data, "m_flCycle") < 1.0)
	{
		return;
	}

	SetEntProp(iEntIndex, Prop_Data, "m_nNextThinkTick", -1); //don't think
	
	//set null for think func prt
	int iThinkFuncPrtOffet = FindDataMapInfo(iEntIndex, "m_pfnThink");
	SetEntData(iEntIndex, iThinkFuncPrtOffet, 0);
	
	//this hook is not needed anymore
	SDKUnhook(iEntIndex, SDKHook_Think, Hook_SentryThink);
}

//-----------------------------------------------------------------------------
// Purpose: Prevent crush death by player.
//-----------------------------------------------------------------------------
public Action Hook_SentryGroundOnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damagetype)
{
	//can't really do anything better, just prevent this dmg type
	//ents who deal crush dmg are not saved for the info,
	//maybe i could recreate the entire func that transfers the info
	if (damagetype != 1)
		return Plugin_Continue;
		
	return Plugin_Handled;
}

//-----------------------------------------------------------------------------
// Purpose: Break turret to pieces.
//-----------------------------------------------------------------------------
public Action Hook_SentryOnTakeDamagePost(int victim, int &attacker, int &inflictor, float &damage, int &damagetype)
{
	int health = GetEntProp(victim, Prop_Data, "m_iHealth");
	
	if(!(health <= -20))
		return Plugin_Continue;
		
	char classname[64];
	GetEntityClassname(victim,classname,sizeof(classname));
	
	bool bGroundTurret = StrEqual(classname, "npc_sentry_ground");
	
	if (bGroundTurret)
	{
		AcceptEntityInput(victim, "Kill");
	}
	else
	{
		int spotlight = FindEffect(victim, TURRET_SPOTLIGHT);
		
		if (spotlight != -1)
		{
			AcceptEntityInput(spotlight, "LightOff");
			AcceptEntityInput(spotlight, "ClearParent");
			
			//must be killed with a delay, otherwise it will left the beam
			char newInput[64];
			
			Format(newInput, sizeof(newInput), "OnUser4 !self,Kill,,1.0,1");
			SetVariantString(newInput);
			AcceptEntityInput(spotlight, "AddOutput");
			
			AcceptEntityInput(spotlight, "FireUser4");
		}
		
		AcceptEntityInput(victim, "Kill");
	}
		
	int explosion = CreateEntityByName("env_explosion");
	int shooter = CreateEntityByName("env_shooter");
	if (explosion == -1 || shooter == -1)
		return Plugin_Continue;

	DispatchKeyValue(explosion, "damageforce", "30");
	DispatchKeyValue(explosion, "imagnitude", "60");
	DispatchKeyValue(explosion, "spawnflags", "2");
	DispatchKeyValue(explosion, "fireballsprite", "sprites/zerogxplode.vmt");
	DispatchKeyValue(explosion, "iradiusoverride", "0");
	DispatchKeyValue(explosion, "rendermode", "5");
			
	DispatchKeyValue(shooter, "m_flgiblife", "6");
	DispatchKeyValue(shooter, "m_flvariance", "1");
	DispatchKeyValue(shooter, "m_igibs", "9");
	DispatchKeyValue(shooter, "shootmodel", "models/gibs/metal_gib1.mdl");
	DispatchKeyValue(shooter, "simulation", "1");
	DispatchKeyValue(shooter, "spawnflags", "6");
	DispatchKeyValue(shooter, "shootsounds", "2");
			
	DispatchSpawn(explosion);
	DispatchSpawn(shooter);
			
	float origin[3], angles[3];
	GetEntPropVector(victim, Prop_Send, "m_vecOrigin", origin);
	GetEntPropVector(victim, Prop_Data, "m_angRotation", angles);

	if (bGroundTurret)
	{
		float offset[3] = {0.0, 0.0, 6.0};
			
		float fwd[3], right[3], up[3];
		GetAngleVectors(angles, fwd, right, up);

		float newPos[3];
		newPos[0] = origin[0] + offset[0] * fwd[0] + offset[1] * right[0] + offset[2] * up[0];
		newPos[1] = origin[1] + offset[0] * fwd[1] + offset[1] * right[1] + offset[2] * up[1];
		newPos[2] = origin[2] + offset[0] * fwd[2] + offset[1] * right[2] + offset[2] * up[2];

		TeleportEntity(explosion, newPos, angles, NULL_VECTOR);
		TeleportEntity(shooter, newPos, angles, NULL_VECTOR);
	}
	else
	{	
		TeleportEntity(explosion, origin, angles, NULL_VECTOR);
		TeleportEntity(shooter, origin, angles, NULL_VECTOR);
	}
			
	AcceptEntityInput(explosion, "Explode");
	AcceptEntityInput(shooter, "Shoot");
	
    return Plugin_Continue;
}

//-----------------------------------------------------------------------------
// Purpose: Return custom preferred carry angles value via the same code the hl2 npc_turret_floor runs.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SentryGroundPreferredCarryAngles(Address pThis, DHookReturn hReturn)  
{
    // Use m_angEyeAngles instead of GetClientEyeAngles (broken in SP after save loads)  
    float eyeAngles[3];  
    GetEntPropVector(1, Prop_Data, "m_angEyeAngles", eyeAngles);  
  
    float vecForward[3];  
    GetAngleVectors(eyeAngles, vecForward, NULL_VECTOR, NULL_VECTOR);  
  
    // Negate pitch only; yaw and roll stay 0  
	float prefAngles[3];  
	prefAngles[0] = -eyeAngles[0];  
	prefAngles[1] = 0.0;  
	prefAngles[2] = 0.0;  
	hReturn.SetVector(prefAngles);
    return MRES_Supercede;  
}

//-----------------------------------------------------------------------------
// Purpose: Raw hooks are attached to a secondary object pointer, so remove
//          them explicitly when the owning entity is destroyed.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SentryGroundUpdateOnRemove(int iEntIndex, DHookParam hParams)
{
	int iHookId = GetGroundHook(iEntIndex);  
	if (iHookId == INVALID_HOOK_ID)  
		return MRES_Ignored;  
	  
	DynamicHook.RemoveHook(iHookId);  
	SetGroundHook(iEntIndex, INVALID_HOOK_ID);
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: 
//-----------------------------------------------------------------------------
public MRESReturn Hook_SentryGrounUpdateOnRemove(int iEntIndex, DHookParam hParams)
{
	int iHookId = GetGroundHook(iEntIndex);  
	if (iHookId == INVALID_HOOK_ID)  
		return MRES_Ignored;  
	  
	DynamicHook.RemoveHook(iHookId);  
	SetGroundHook(iEntIndex, INVALID_HOOK_ID);
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Fix the player not controlling the ground turret after save load.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SentryGroundShouldSavePhysics(int iEntIndex, DHookReturn hReturn, DHookParam hParams)
{
	DHookSetReturn(hReturn, true);
	return MRES_Supercede;
}

//-----------------------------------------------------------------------------
// Purpose: Restore death null think set for ground turret.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SentryGroundOnRestore(int iEntIndex, DHookParam hParams)
{
	if (sv_hcad_sentry_ground_hl2_styled_pickup.BoolValue)
		InstallGroundPreferredCarryAnglesHook(iEntIndex);
		
	int iBeam = GetEntPropEnt(iEntIndex, Prop_Data, "m_hBeam");
	
	if (iBeam != -1)
	{
		DHookEntity(hkBasEntityObjectCaps, true, iBeam, _, Hook_BeamObjectCaps);
	}
	
	int iBeamEnd = GetEntPropEnt(iEntIndex, Prop_Data, "m_hBeamEnd");
	
	if (iBeamEnd != -1)
	{
		DHookEntity(hkBasEntityObjectCaps, true, iBeamEnd, _, Hook_SpriteObjectCaps);
	}
	
	int iBeamGlow = GetEntPropEnt(iEntIndex, Prop_Data, "m_hBeamGlow");
	
	if (iBeamGlow != -1)
	{
		DHookEntity(hkBasEntityObjectCaps, true, iBeamGlow, _, Hook_SpriteObjectCaps);
	}
		
	int sprite = FindEffect(iEntIndex, TURRET_SPRITE); //get parented sprite created by this plugin
	int flare = FindEffect(iEntIndex, TURRET_FLARE); //get parented flare created by this plugin
	
	if (sprite != -1)
	{
		DHookEntity(hkBasEntityObjectCaps, true, sprite, _, Hook_SpriteObjectCaps);
	}

	if (flare != -1)
	{
		DHookEntity(hkBasEntityObjectCaps, true, flare, _, Hook_SpriteObjectCaps);
	}

	bool bDead = GetEntProp(iEntIndex, Prop_Send, "m_lifeState") == view_as<int>(LIFE_DEAD);
	
	//not dead yet
	if (!bDead)
		return MRES_Ignored;
	
	bool bAnimNotFinished = GetEntPropFloat(iEntIndex, Prop_Data, "m_flCycle") < 1.0;
	bool bNotNullThink = GetEntProp(iEntIndex, Prop_Data, "m_nNextThinkTick") != 0;
	
	//dead, but anim not finished yet OR think isn't null, hook
	if (bAnimNotFinished || bNotNullThink)
	{
		SDKHook(iEntIndex, SDKHook_Think, Hook_SentryThink);
	}
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Restore death null think set for ceiling turret.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SentryCeilingOnRestore(int iEntIndex, DHookParam hParams)
{
	bool bDead = GetEntProp(iEntIndex, Prop_Send, "m_lifeState") == view_as<int>(LIFE_DEAD);
	
	//not dead yet
	if (!bDead)
		return MRES_Ignored;
	
	bool bAnimNotFinished = GetEntPropFloat(iEntIndex, Prop_Data, "m_flCycle") < 1.0;
	bool bNotNullThink = GetEntProp(iEntIndex, Prop_Data, "m_nNextThinkTick") != 0;
	
	//dead, but anim not finished yet OR think isn't null, hook
	if (bAnimNotFinished || bNotNullThink)
	{
		SDKHook(iEntIndex, SDKHook_Think, Hook_SentryThink);
	}
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Fix BBox value back to what it should be after TryRestoreHull() messed it up in this call.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SentryGroundRunAIPost(int iEntIndex, DHookParam hParams)
{
	if (!sv_hcad_sentry_ground_fixbbox.BoolValue)
		return MRES_Ignored;
		
    float newMins[3] = { -13.79, -10.06, -0.24 };
    float newMaxs[3] = {  29.6,    9.84, 59.17 };
	
    SetEntPropVector(iEntIndex, Prop_Send, "m_vecMins", newMins);
    SetEntPropVector(iEntIndex, Prop_Send, "m_vecMinsPreScaled", newMins);
    SetEntPropVector(iEntIndex, Prop_Send, "m_vecMaxs", newMaxs);
    SetEntPropVector(iEntIndex, Prop_Send, "m_vecMaxsPreScaled", newMaxs);
	
    return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Create muzzle dlight.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SentryCeilingShootSound(int iEntIndex, DHookParam hParams)
{	
	if (!sv_hcad_sentry_ceiling_muzzle_dlight_enabled.BoolValue)
		return MRES_Ignored;

	//get muzzle pos
    float origin[3];
	int iMuzzleAttachIndex = LookupEntityAttachment(iEntIndex, "muzzle");
	GetEntityAttachment(iEntIndex, iMuzzleAttachIndex, origin, NULL_VECTOR);
	
	TE_Start("Dynamic Light");
	TE_WriteNum("r", sv_hcad_sentry_ceiling_muzzle_dlight_r.IntValue);
	TE_WriteNum("g", sv_hcad_sentry_ceiling_muzzle_dlight_g.IntValue);
	TE_WriteNum("b", sv_hcad_sentry_ceiling_muzzle_dlight_b.IntValue);
	TE_WriteNum("exponent", sv_hcad_sentry_ceiling_muzzle_dlight_exponent.IntValue);
	TE_WriteFloat("m_fRadius", sv_hcad_sentry_ceiling_muzzle_dlight_radius.FloatValue);
	TE_WriteFloat("m_fTime", sv_hcad_sentry_ceiling_muzzle_dlight_time.FloatValue);
	TE_WriteFloat("m_fDecay", sv_hcad_sentry_ceiling_muzzle_dlight_decay.FloatValue);
	TE_WriteVector("m_vecOrigin", origin);
	TE_SendToAll(0.0);
	
    return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Show effects when open for ground turret.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SentryGroundMotorSound(int iEntIndex, DHookParam hParams)
{
	int sprite = FindEffect(iEntIndex, TURRET_SPRITE); //get parented sprite created by this plugin
	int flare = FindEffect(iEntIndex, TURRET_FLARE); //get parented flare created by this plugin
		
	if (sprite != -1)
	{
		AcceptEntityInput(sprite, "ShowSprite");
	}

	if (flare != -1)
	{
		AcceptEntityInput(flare, "ShowLensFlare");
	}
	
    return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Show effects when open for ceiling turret.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SentryCeilingMotorSound(int iEntIndex, DHookParam hParams)
{
	SetEntProp(iEntIndex, Prop_Send, "m_nSkin", 0); //set enabled skin
	int spotlight = FindEffect(iEntIndex, TURRET_SPOTLIGHT); //get parented sprite created by this plugin
	int flare = FindEffect(iEntIndex, TURRET_FLARE); //get parented flare created by this plugin
		
	if (spotlight != -1)
	{
		AcceptEntityInput(spotlight, "LightOn");
	}

	if (flare != -1)
	{
		AcceptEntityInput(flare, "ShowLensFlare");
	}
	
    return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Hide effects and set disabled skin on retract for ground turret.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SentryGroundRetractSound(int iEntIndex, DHookParam hParams)
{	
	int sprite = FindEffect(iEntIndex, TURRET_SPRITE); //get parented sprite created by this plugin
	int flare = FindEffect(iEntIndex, TURRET_FLARE); //get parented flare created by this plugin
		
	if (sprite != -1)
	{
		AcceptEntityInput(sprite, "HideSprite");
	}

	if (flare != -1)
	{
		AcceptEntityInput(flare, "HideLensFlare");
	}
	
    return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Hide effects and set disabled skin on retract for ceiling turret.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SentryCeilingRetractSound(int iEntIndex, DHookParam hParams)
{
	SetEntProp(iEntIndex, Prop_Send, "m_nSkin", 1); //set disabled skin
	
	int spotlight = FindEffect(iEntIndex, TURRET_SPOTLIGHT); //get parented sprite created by this plugin
	int flare = FindEffect(iEntIndex, TURRET_FLARE); //get parented flare created by this plugin
		
	if (spotlight != -1)
	{
		AcceptEntityInput(spotlight, "LightOff");
	}

	if (flare != -1)
	{
		AcceptEntityInput(flare, "HideLensFlare");
	}
	
    return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Custom task die for npc_sentry_ground.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SentryGroundRunTask(int iEntIndex, DHookParam hParams)
{
    Address pTask = hParams.GetAddress(1);

    if (pTask == Address_Null)
	{
        return MRES_Ignored;
	}

    int taskID = LoadFromAddress(pTask, NumberType_Int32);

    if (taskID != TASK_DIE)
        return MRES_Ignored;
		
	SetTaskDie(iEntIndex, sv_hcad_sentry_ground_broken_anim_num.IntValue);
	
	return MRES_Supercede;
}

//-----------------------------------------------------------------------------
// Purpose: Custom task die for npc_sentry_ceiling.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SentryCeilingRunTask(int iEntIndex, DHookParam hParams)
{
    Address pTask = hParams.GetAddress(1);

    if (pTask == Address_Null)
	{
        return MRES_Ignored;
	}

    int taskID = LoadFromAddress(pTask, NumberType_Int32);

    if (taskID != TASK_DIE)
        return MRES_Ignored;

	SetTaskDie(iEntIndex, sv_hcad_sentry_ceiling_broken_anim_num.IntValue);
	
	return MRES_Supercede;
}

//-----------------------------------------------------------------------------
// Purpose: Remove effects for ground turret.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SentryGroundEventKilledPost(int iEntIndex, DHookParam hParams)
{
	int sprite = FindEffect(iEntIndex, TURRET_SPRITE); //get parented sprite created by this plugin
	int flare = FindEffect(iEntIndex, TURRET_FLARE); //get parented flare created by this plugin
	
	if (sprite != -1)
	{
		AcceptEntityInput(sprite, "Kill");
	}

	if (flare != -1)
	{
		AcceptEntityInput(flare, "Kill");
	}
	
	float flSmokeLifeTime = sv_hcad_sentry_smoke_life_time.FloatValue;
	
	//Get env_smoketrail used by this turret and kill it after a specified amount of time
	if(flSmokeLifeTime > 0.0) //don't kill if we don't want
	{
		int smoke = GetEntPropEnt(iEntIndex, Prop_Data, "m_hSmoke"); //get env_smoketrail used by this entity
		
		//if is valid - kill input and get the amount of time from the cvar
		if (smoke != -1)
		{
			char killInput[64];
			Format(killInput, sizeof(killInput), "OnUser4 !self,Kill,,%.2f,1", flSmokeLifeTime);
			SetVariantString(killInput);
				
			AcceptEntityInput(smoke, "AddOutput");
			AcceptEntityInput(smoke, "FireUser4");
		}
	}
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Prevent the bugged single bullet shoot on death by disabling shooting via input.
//			Also remove effects. Everything for ceiling turret.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SentryCeilingEventKilledPost(int iEntIndex, DHookParam hParams)
{
	AcceptEntityInput(iEntIndex, "DisableShooting");
	
	SetEntProp(iEntIndex, Prop_Send, "m_nSkin", 1); //set enabled skin
	int spotlight = FindEffect(iEntIndex, TURRET_SPOTLIGHT); //get parented sprite created by this plugin
	int flare = FindEffect(iEntIndex, TURRET_FLARE); //get parented flare created by this plugin
	
	if (spotlight != -1)
	{
		AcceptEntityInput(spotlight, "LightOff"); //turn off first
		
		//must be killed with a delay, otherwise it will left the beam
		char killInput[64];
		Format(killInput, sizeof(killInput), "OnUser4 !self,Kill,,1.0,1");
		SetVariantString(killInput);
		AcceptEntityInput(spotlight, "AddOutput");
		AcceptEntityInput(spotlight, "FireUser4");
	}

	if (flare != -1)
	{
		AcceptEntityInput(flare, "Kill");
	}
	
	float flSmokeLifeTime = sv_hcad_sentry_smoke_life_time.FloatValue;
	
	//Get env_smoketrail used by this turret and kill it after a specified amount of time
	if(flSmokeLifeTime > 0.0) //don't kill if we don't want
	{
		int smoke = GetEntPropEnt(iEntIndex, Prop_Data, "m_hSmoke"); //get env_smoketrail used by this entity
		
		//if is valid - kill input and get the amount of time from the cvar
		if (smoke != -1)
		{
			char killInput[64];
			Format(killInput, sizeof(killInput), "OnUser4 !self,Kill,,%.2f,1", flSmokeLifeTime);
			SetVariantString(killInput);
				
			AcceptEntityInput(smoke, "AddOutput");
			AcceptEntityInput(smoke, "FireUser4");
		}
	}
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Don't create beams and sprites if already dead.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SentryCeilingAimGun(int iEntIndex, DHookParam hParams)
{
	int iHp = GetEntProp(iEntIndex, Prop_Data, "m_iHealth");
			
	if (iHp < 1)
	{
		return MRES_Supercede;
	}
	
	return MRES_Ignored;
}

//-----------------------------------------------------------------------------
// Purpose: Allow level transitions for turret sprites and flares.
//-----------------------------------------------------------------------------
public MRESReturn Hook_SpriteObjectCaps(int iEntIndex, DHookReturn hReturn)  
{  
    // Strip FCAP_DONT_SAVE (set by IsTemporary() sprites) and add FCAP_ACROSS_TRANSITION  
    hReturn.Value = (hReturn.Value & ~FCAP_DONT_SAVE) | FCAP_ACROSS_TRANSITION;  
    return MRES_Override;  
}

//-----------------------------------------------------------------------------
// Purpose: Allow level transitions for turret beam.
//-----------------------------------------------------------------------------
public MRESReturn Hook_BeamObjectCaps(int iEntIndex, DHookReturn hReturn)  
{  
    hReturn.Value = (hReturn.Value & ~FCAP_DONT_SAVE) | FCAP_ACROSS_TRANSITION;  
    return MRES_Override;   
}

//-----------------------------------------------------------------------------
// Purpose: Create lensflare for given entity (turret).
//-----------------------------------------------------------------------------
void CreateLensflare(int entity)
{
    int flare = CreateEntityByName("env_lensflare");
    if (flare == -1)
        return;

    // A unique name is required by the temporary AddOutput used below.
    char name[64];
    Format(name, sizeof(name), "Flare_Sentry_%d", EntIndexToEntRef(entity));

    DispatchKeyValue(flare, "targetname", name);

    // General lens flare settings.
    DispatchKeyValue(flare, "flarestyle", "0");
    DispatchKeyValue(flare, "flaretype", "0");
    DispatchKeyValue(flare, "glowproxysize", "2");
    DispatchKeyValue(flare, "spawnflags", "1");
    DispatchKeyValue(flare, "FlareAttenuation", "600");

    // Flare 01
    DispatchKeyValue(flare, "Flare01_color", "255 0 0");
    DispatchKeyValue(flare, "Flare01_intensity", "2 1 0.7");
    DispatchKeyValue(flare, "Flare01_params", "RAY 10 1");
    DispatchKeyValue(flare, "Flare01_sizes", "18 16 15");
    DispatchKeyValue(flare, "Flare01_texture", "effects/lensflare/crossglow_1");

    // Flare 02
    DispatchKeyValue(flare, "Flare02_color", "255 0 0");
    DispatchKeyValue(flare, "Flare02_intensity", "0.5 0.38 0");
    DispatchKeyValue(flare, "Flare02_params", "DISK 1.2 10 10");
    DispatchKeyValue(flare, "Flare02_sizes", "1.3 0.8 0.4");
    DispatchKeyValue(flare, "Flare02_texture", "effects/lensflare/spot");

    // Flare 03
    DispatchKeyValue(flare, "Flare03_color", "255 0 0");
    DispatchKeyValue(flare, "Flare03_intensity", "0.5 0.38 0");
    DispatchKeyValue(flare, "Flare03_params", "DISK 1.25 10 10");
    DispatchKeyValue(flare, "Flare03_sizes", "1.3 0.7 0.4");
    DispatchKeyValue(flare, "Flare03_texture", "effects/lensflare/spot");

    // Flare 04
    DispatchKeyValue(flare, "Flare04_color", "255 0 0");
    DispatchKeyValue(flare, "Flare04_intensity", "0.45 0.3 0");
    DispatchKeyValue(flare, "Flare04_params", "DISK 1.6 10 10");
    DispatchKeyValue(flare, "Flare04_sizes", "1.3 0.8 0.4");
    DispatchKeyValue(flare, "Flare04_texture", "effects/lensflare/spot");

    // Flare 05
    DispatchKeyValue(flare, "Flare05_color", "255 0 0");
    DispatchKeyValue(flare, "Flare05_intensity", "0.45 0.3 0");
    DispatchKeyValue(flare, "Flare05_params", "DISK 1.65 10 10");
    DispatchKeyValue(flare, "Flare05_sizes", "1.3 0.7 0.4");
    DispatchKeyValue(flare, "Flare05_texture", "effects/lensflare/spot");

    // Flare 06
    DispatchKeyValue(flare, "Flare06_color", "255 0 0");
    DispatchKeyValue(flare, "Flare06_intensity", "0.9 0.6 0");
    DispatchKeyValue(flare, "Flare06_params", "DISK 1.6 10 20");
    DispatchKeyValue(flare, "Flare06_sizes", "1.1 0.8 0.4");
    DispatchKeyValue(flare, "Flare06_texture", "effects/lensflare/crossglow_1");

    // Flare 07
    DispatchKeyValue(flare, "Flare07_color", "255 0 0");
    DispatchKeyValue(flare, "Flare07_intensity", "0.9 0.6 0");
    DispatchKeyValue(flare, "Flare07_params", "DISK 1.62 3 3");
    DispatchKeyValue(flare, "Flare07_sizes", "1.1 0.8 0.4");
    DispatchKeyValue(flare, "Flare07_texture", "effects/lensflare/disk_12");

    // Flare 08
    DispatchKeyValue(flare, "Flare08_color", "255 0 0");
    DispatchKeyValue(flare, "Flare08_intensity", "0.9 0.6 0");
    DispatchKeyValue(flare, "Flare08_params", "DISK 1.65 2.5 2.5");
    DispatchKeyValue(flare, "Flare08_sizes", "1.1 0.8 0.4");
    DispatchKeyValue(flare, "Flare08_texture", "effects/lensflare/disk_12");

    // Flare 09
    DispatchKeyValue(flare, "Flare09_color", "255 0 0");
    DispatchKeyValue(flare, "Flare09_intensity", "0.9 0.6 0");
    DispatchKeyValue(flare, "Flare09_params", "DISK 1.75 2.5 2.5");
    DispatchKeyValue(flare, "Flare09_sizes", "1.1 0.8 0.4");
    DispatchKeyValue(flare, "Flare09_texture", "effects/lensflare/disk_12");

    // Flare 10
    DispatchKeyValue(flare, "Flare10_color", "255 0 0");
    DispatchKeyValue(flare, "Flare10_intensity", "0.9 0.6 0");
    DispatchKeyValue(flare, "Flare10_params", "DISK 1.86 1.8 1.8");
    DispatchKeyValue(flare, "Flare10_sizes", "1.1 0.8 0.4");
    DispatchKeyValue(flare, "Flare10_texture", "effects/lensflare/disk_12");

    // Flare 11
    DispatchKeyValue(flare, "Flare11_color", "255 0 0");
    DispatchKeyValue(flare, "Flare11_intensity", "0.9 0.6 0");
    DispatchKeyValue(flare, "Flare11_params", "DISK 1.91 1.8 1.8");
    DispatchKeyValue(flare, "Flare11_sizes", "1.1 0.8 0.4");
    DispatchKeyValue(flare, "Flare11_texture", "effects/lensflare/disk_12");

    // Flare 12
    DispatchKeyValue(flare, "Flare12_color", "251 46 46");
    DispatchKeyValue(flare, "Flare12_intensity", "2 1 0.7");
    DispatchKeyValue(flare, "Flare12_params", "RAY 1 1");
    DispatchKeyValue(flare, "Flare12_sizes", "18 16 15");
    DispatchKeyValue(flare, "Flare12_texture", "effects/lensflare/interdimensional_4_ray");

    // Flare 13
    DispatchKeyValue(flare, "Flare13_color", "255 0 0");
    DispatchKeyValue(flare, "Flare13_intensity", "0.9 0.6 0");
    DispatchKeyValue(flare, "Flare13_params", "DISK -0.24 3 3");
    DispatchKeyValue(flare, "Flare13_sizes", "1.1 0.8 0.4");
    DispatchKeyValue(flare, "Flare13_texture", "effects/lensflare/disk_7");

    // Flare 14
    DispatchKeyValue(flare, "Flare14_color", "255 0 0");
    DispatchKeyValue(flare, "Flare14_intensity", "0.9 0.6 0");
    DispatchKeyValue(flare, "Flare14_params", "DISK -0.4 3 3");
    DispatchKeyValue(flare, "Flare14_sizes", "1.1 0.8 0.4");
    DispatchKeyValue(flare, "Flare14_texture", "effects/lensflare/disk_12");

    // Flare 15
    DispatchKeyValue(flare, "Flare15_color", "255 0 0");
    DispatchKeyValue(flare, "Flare15_intensity", "0.2 0.1 0");
    DispatchKeyValue(flare, "Flare15_params", "BOW 3");
    DispatchKeyValue(flare, "Flare15_sizes", "1.1 0.8 0.4");
    DispatchKeyValue(flare, "Flare15_texture", "effects/lensflare/disk_7");

    // Flare 16
    DispatchKeyValue(flare, "Flare16_color", "255 0 0");
    DispatchKeyValue(flare, "Flare16_intensity", "0.4 0.2 0");
    DispatchKeyValue(flare, "Flare16_params", "DISK 1.62 20 20");
    DispatchKeyValue(flare, "Flare16_sizes", "1.1 0.8 0.4");
    DispatchKeyValue(flare, "Flare16_texture", "effects/lensflare/flare_round02");

    // Flare 17
    DispatchKeyValue(flare, "Flare17_color", "255 0 0");
    DispatchKeyValue(flare, "Flare17_intensity", "0.1 0.2 0");
    DispatchKeyValue(flare, "Flare17_params", "DISK 1.2 20 20");
    DispatchKeyValue(flare, "Flare17_sizes", "1.1 0.8 0.4");
    DispatchKeyValue(flare, "Flare17_texture", "effects/lensflare/flare_round02");

    // Flare 18
    DispatchKeyValue(flare, "Flare18_color", "255 0 0");
    DispatchKeyValue(flare, "Flare18_intensity", "0.1 0.2 0");
    DispatchKeyValue(flare, "Flare18_params", "DISK 1.9 14 14");
    DispatchKeyValue(flare, "Flare18_sizes", "1.1 0.8 0.4");
    DispatchKeyValue(flare, "Flare18_texture", "effects/lensflare/flare_round02");

    // Flare 19
    DispatchKeyValue(flare, "Flare19_color", "255 0 0");
    DispatchKeyValue(flare, "Flare19_intensity", "0.1 0.2 0");
    DispatchKeyValue(flare, "Flare19_params", "DISK -0.28 18 18");
    DispatchKeyValue(flare, "Flare19_sizes", "1.1 0.8 0.4");
    DispatchKeyValue(flare, "Flare19_texture", "effects/lensflare/flare_round02");

    // Flare 20
    DispatchKeyValue(flare, "Flare20_color", "255 0 0");
    DispatchKeyValue(flare, "Flare20_intensity", "0.26 0.26 0");
    DispatchKeyValue(flare, "Flare20_params", "DISK 1 45 45");
    DispatchKeyValue(flare, "Flare20_sizes", "1.1 0.8 0.4");
    DispatchKeyValue(flare, "Flare20_texture", "effects/lensflare/disk_6");
	
	SetEntPropFloat(flare, Prop_Data, "m_flFriction", SENTRY_FRICTION_MARKER);
	
	DHookEntity(hkBasEntityObjectCaps, true, flare, _, Hook_SpriteObjectCaps);

    DispatchSpawn(flare);

    // Attach the flare to the turret.
    SetVariantString("!activator");
    AcceptEntityInput(flare, "SetParent", entity);

    char output[128];
    Format(output, sizeof(output), "OnUser1 %s,SetParentAttachment,laser,0.00,1", name);

    SetVariantString(output);
    AcceptEntityInput(flare, "AddOutput");
    AcceptEntityInput(flare, "FireUser1");

    // Keep the flare hidden until the turret logic explicitly enables it.
    // This remains necessary because the spawn flag is unreliable here.
    AcceptEntityInput(flare, "HideLensflare");
}

//Used to get spotlight or lensflare when we need, num defines what we are looking for, 0 - spot light, 1 - lensflare, 2 - sprite
int FindEffect(int iEntIndex, TurretCustomEffects_t effect)
{	
	int child = GetEntPropEnt(iEntIndex, Prop_Data, "m_hMoveChild"); //get first child by getting a value from  m_hMoveChild
	char classname[64]; //classname to check
	
	while (child != -1) //while child is valid/exists - check it
	{
		GetEntityClassname(child, classname, sizeof(classname)); //get classname of the child
		
		if(StrEqual(classname, "point_spotlight") && effect == TURRET_SPOTLIGHT)
		{
			//if no HammerID and the friction value is what we need - we found it
			if(GetEntPropFloat(child, Prop_Data, "m_flFriction") == SENTRY_FRICTION_MARKER) 
			{	
				return child;
			}
		}
		
		if(StrEqual(classname, "env_lensflare") && effect == TURRET_FLARE)
		{
			if(GetEntPropFloat(child, Prop_Data, "m_flFriction") == SENTRY_FRICTION_MARKER) 
			{
				return child;
			}
		}
		
		if(StrEqual(classname, "env_sprite") && effect == TURRET_SPRITE)
		{
			if(GetEntPropFloat(child, Prop_Data, "m_flFriction") == SENTRY_FRICTION_MARKER) 
			{		
				return child;
			}
		}
		
		child = GetEntPropEnt(child, Prop_Data, "m_hMovePeer");
	}

	return -1; //if nothing what we need was found	
}

void SetTaskDie(const int iEntIndex, const int iSeqNum)
{
	//so, why this works ? the orig die anim sets activity, this activity is the reason	
	//why bbox breaks, the server code does a trick for ragdolls once the anim with this
	//activity is finished, but turrets don't use ragdolls, the fix is simple, use the
	//same anim, but without the activity written in the QC, the downside is that needed a
	//custom model version, and this is what i did
	//this stupid hack taked for me 5 days of my life to find full fix!!!!!
	
	SetEntProp(iEntIndex, Prop_Send, "m_nSequence", iSeqNum);
	SetEntProp(iEntIndex, Prop_Send, "m_lifeState", LIFE_DEAD, 1); //mark as dead
	SetEntProp(iEntIndex, Prop_Data, "m_bSequenceLoops", 0); //don't loop anim
	SetEntPropFloat(iEntIndex, Prop_Send, "m_flCycle", 0.0);
	SetEntPropFloat(iEntIndex, Prop_Send, "m_flPlaybackRate", 1.0);
	
	//we need to stop think after anim is finished to stop sparks appear
	SDKHook(iEntIndex, SDKHook_Think, Hook_SentryThink);
}

int GetGroundHook(int iEntIndex)  
{  
    if (iEntIndex >= g_iGroundPreferredCarryAnglesHook.Length)  
        return INVALID_HOOK_ID;  
    return g_iGroundPreferredCarryAnglesHook.Get(iEntIndex);  
}  
  
void SetGroundHook(int iEntIndex, int iHookId)  
{  
    // Grow the list if needed, filling gaps with INVALID_HOOK_ID  
    while (g_iGroundPreferredCarryAnglesHook.Length <= iEntIndex)  
        g_iGroundPreferredCarryAnglesHook.Push(INVALID_HOOK_ID);  
    g_iGroundPreferredCarryAnglesHook.Set(iEntIndex, iHookId);  
}

//-----------------------------------------------------------------------------
// Purpose: Hook the secondary CDefaultPlayerPickupVPhysics vtable used by npc_sentry_ground.
//-----------------------------------------------------------------------------
void InstallGroundPreferredCarryAnglesHook(int iEntIndex)
{
	if (GetGroundHook(iEntIndex) != INVALID_HOOK_ID)  
		return;  

	Address pEntity = GetEntityAddress(iEntIndex);
	if (pEntity == Address_Null)
	{
		LogError("Could not obtain entity address for npc_sentry_ground %d", iEntIndex);
		return;
	}

	Address pPickupInterface = pEntity + g_iGroundPickupInterfaceOffset;
	
	// The secondary object must begin with its own vtable pointer.
	// Windows CNPC_Sentry_Ground uses +0xEB8; Linux uses +0xEC8.
	Address pVTable = LoadAddressFromAddress(pPickupInterface);
	if (pVTable == Address_Null)
	{
		LogError(
			"CDefaultPlayerPickupVPhysics vtable is null for npc_sentry_ground %d " ...
			"(entity=%08X interface=%08X offset=%d)",
			iEntIndex,
			view_as<int>(pEntity),
			view_as<int>(pPickupInterface),
			g_iGroundPickupInterfaceOffset
		);
		return;
	}

	int iHookId = hkGroundPreferredCarryAngles.HookRaw(Hook_Pre, pPickupInterface, Hook_SentryGroundPreferredCarryAngles);

	if (iHookId == INVALID_HOOK_ID)
	{
		LogError(
			"Could not hook PreferredCarryAngles for npc_sentry_ground %d (entity=%08X interface=%08X offset=%d)",
			iEntIndex,
			view_as<int>(pEntity),
			view_as<int>(pPickupInterface),
			g_iGroundPickupInterfaceOffset
		);
		return;
	}

	SetGroundHook(iEntIndex, iHookId);
}