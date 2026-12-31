//TODO:
//find out if you can use GetGameFrameTime Function to find if the game is paused


//Notes:
//Friction values used:
//m_flFriction 1.00 - we are simple turret
//m_flFriction 2.00 - we are turret that is prevented from changes
//m_flFriction 1.01 - we are turret which is processed and is alive
//m_flFriction 1.02 - we are turret which is dead

//Some turret's fields
//All:
//m_hBeam - the beam created by this entity
//m_hBeamEnd - the sprite and the end of the beam 
//m_hBeamGlow - the eye glow sprite
//m_hSmoke - the smoketrail created by this entity when dead

//Ceiling:
//m_hLight - the newlight_spot created by this entity
//m_hEmitter - the fire particle effects created by this entity

//Ground:
//m_bHackedByPlayer - hacked by player or not
//m_hKeepUpright - phys_keepupright used when spawned
//m_iMuzzle - muzzle attachment num
//m_iAmmoType - ammo type used

//Hitbox scale when spawned
//ceiling
//Bounds: mins (-15.13 -15.13 -26.76), maxs (18.27 15.13 18.25)
//ground
//Bounds: mins (-13.79, -10.06, -0.24), maxs (29.6, 9.84, 59.17)

//Hitbox scale when pathed by something
//ground
//Bounds: mins (-13.00, -13.00, -0.00), maxs (13.00, 13.00, 72.00)


//npc_sentry_ceiling.Retract
//npc_sentry_ceiling.Deploy


//COLLISION_GROUP_PUSHAWAY	17


#include <sourcemod>
#include <sdkhooks>
#include <sdktools>
#include <sdktools_functions>
#include <dhooks>

ConVar g_bTurretSpotlightAllowed; //convar for allowed spotlight (ceiling)
ConVar g_flTurretSmokeLifeTime;   //convar for amount of time before killing the smoketrail
ConVar g_bTurretLensflareAllowed; //convar for allowed lensflare
ConVar g_bTurretSpriteAllowed;    //convar for allowed alarm sprite (ground)

DynamicHook hkRetractDetour; //handle for retract sound hook
DynamicHook hkDeployDetour;	//handle for deploy sound hook
DynamicHook hkShootDetour;	//handle for shoot sound hook
DynamicHook hkDeathDetour;	//handle for death sound hook
DynamicHook hkMotorDetour;	//handle for motor sound hook

/////////
//SHARED
/////////

//funcs used by dhooks
#include "hcad_sentryfix/OnDeathSound"
#include "hcad_sentryfix/OnDeploySound"
#include "hcad_sentryfix/OnRetractSound"
#include "hcad_sentryfix/OnTakeDamage"


//effects
#include "hcad_sentryfix/CreateLenflare"
#include "hcad_sentryfix/CheckGlow"         //check turret's sprite (eye) and do stuff
#include "hcad_sentryfix/FindEffect"        //func to get spotlight, flare or sprite

//death
#include "hcad_sentryfix/CheckAnim"         //death anim check if is finished (used only when turret is dead)
#include "hcad_sentryfix/CheckAnim"         //death anim check if is finished (used only when turret is dead)
#include "hcad_sentryfix/DeathEffects"      //main func when turret is dead
#include "hcad_sentryfix/FrameA-D"          //stupid delay we need (fix the code)
#include "hcad_sentryfix/TurretPostDeath"   //remove things and fix bbox when turret is fully dead

/////////
//CEILING
/////////

//funcs used by dhooks
#include "hcad_sentryfix/OnShootSound"		//create dlight on shoot

//effects
#include "hcad_sentryfix/CreateSpotlight"

//pathes
#include "hcad_sentryfix/SpritePath"        //end beam sprite pathing func

/////////
//GROUND
/////////

//funcs used by dhooks
#include "hcad_sentryfix/OnMotorSound"		//showsprite when in hands

//effects
#include "hcad_sentryfix/CreateAlarmSprite"  //new alarm sprite

//pathes
#include "hcad_sentryfix/HitboxPath"          //hitbox sizes pathing func

public Plugin myinfo = {
    name = "[HCAD] Improved Turrets",
    author = "MyGamepedia",
    description = "Improves turrets and fixes multiple bugs and issues I hated.",
    version = "1.0",
    url = ""
};

public void OnPluginStart()
{
	//load config and check if is valid
    Handle hGameConf = LoadGameConfigFile("hcad_custom_gamedata");
    if (hGameConf == null)
        SetFailState("Failed to load gamedata: hcad_custom_gamedata.txt");
		
	LoadDHookVirtual(gameConfig, hkBlackMesaBaseWeaponWeaponIdle,"CBlackMesaBaseWeapon::WeaponIdle");
    LoadDHookVirtual(gameConfig, hkBlackMesaBaseWeaponMeleeItemPostFrame, "CBlackMesaBaseWeaponMelee::ItemPostFrame");
    LoadDHookVirtual(gameConfig, hkBaseCombatWeaponSendWeaponAnim, "CBaseCombatWeapon::SendWeaponAnim");
    LoadDHookVirtual(gameConfig, hkBlackMesaBaseWeaponMeleeGetMeleeDamage, "CBlackMesaBaseWeaponMelee::GetMeleeDamage");
    LoadDHookVirtual(gameConfig, hkBlackMesaBaseWeaponMeleeGetMeleeForce, "CBlackMesaBaseWeaponMelee::GetMeleeForce");
	LoadDHookVirtual(gameConfig, hkBaseCombatWeaponHolster, "CBaseCombatWeapon::Holster");

	//get offsets for hooks to hook methods from the class and check if is valid
    int retractOffset = GameConfGetOffset(hGameConf, "RetractSound");
    if (retractOffset == -1)
        SetFailState("Failed to get offset for RetractSound");

    g_hRetractDetour = DHookCreate(retractOffset, HookType_Entity, ReturnType_Void, ThisPointer_CBaseEntity, OnRetractSound);
    if (g_hRetractDetour == null)
        SetFailState("Failed to create DHooks hook for RetractSound");

    int deployOffset = GameConfGetOffset(hGameConf, "DeploySound");
    if (deployOffset == -1)
        SetFailState("Failed to get offset for DeploySound");

    g_hDeployDetour = DHookCreate(deployOffset, HookType_Entity, ReturnType_Void, ThisPointer_CBaseEntity, OnDeploySound);
    if (g_hDeployDetour == null)
        SetFailState("Failed to create DHooks hook for DeploySound");

    int shootOffset = GameConfGetOffset(hGameConf, "ShootSound");
	if (shootOffset == -1)
       SetFailState("Failed to get offset for ShootSound");

    g_hShootDetour = DHookCreate(shootOffset, HookType_Entity, ReturnType_Void, ThisPointer_CBaseEntity, OnShootSound);
    if (g_hShootDetour == null)
        SetFailState("Failed to create DHooks hook for ShootSound");
	
	int deathOffset = GameConfGetOffset(hGameConf, "ShouldPickADeathPose");
	if (deathOffset == -1)
		SetFailState("Failed to get offset for ShouldPickADeathPose");
	
	g_hDeathDetour = DHookCreate(deathOffset, HookType_Entity, ReturnType_Void, ThisPointer_CBaseEntity, OnDeathSound);
	if (g_hDeathDetour == null)
		SetFailState("Failed to create DHooks hook for ShouldPickADeathPose");
	
	int motorOffset = GameConfGetOffset(hGameConf, "MotorSound");
	if (motorOffset == -1)
		SetFailState("Failed to get offset for MotorSound");
	
	g_hMotorDetour = DHookCreate(motorOffset, HookType_Entity, ReturnType_Void, ThisPointer_CBaseEntity, OnMotorSound);
	if (g_hMotorDetour == null)
		SetFailState("Failed to create DHooks hook for MotorSound");

	//new convars
    g_bTurretSpotlightAllowed = CreateConVar("sv_hcad_sentry_ceiling_spotlight", "1", "Enable/disable alarm light's halo and beam for ceiling turret.", FCVAR_NONE, true, 0.0, true, 1.0);
    g_bTurretSpriteAllowed = CreateConVar("sv_hcad_sentry_ground_alarmsprite", "1", "Enable/disable alarm sprite for ground turret.", FCVAR_NONE, true, 0.0, true, 1.0);
    g_flTurretSmokeLifeTime = CreateConVar("sv_hcad_sentry_smokelifetime", "10.00", "Amount of time in seconds before the smoke trail disappears.");
    g_bTurretLensflareAllowed = CreateConVar("sv_hcad_sentry_lensflare", "1", "Enable/disable lens flare at the start of the beam.", FCVAR_NONE, true, 0.0, true, 1.0);

	delete hGameConf;
}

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

//detect entity spawn and find what it is
public void OnEntityCreated(int entity, const char[] classname) 
{
    if (StrEqual(classname, "beam")) //if is beam - do complex algorithm for finding turret's sprites
    {
        RequestFrame(SpritePath, entity);
    }
	
    if (StrEqual(classname, "npc_sentry_ceiling") || StrEqual(classname, "npc_sentry_ground"))
    {
		DHookEntity(g_hRetractDetour, false, entity);
		DHookEntity(g_hDeployDetour, false, entity);
		DHookEntity(g_hDeathDetour, true, entity);
		SDKHook(entity, SDKHook_OnTakeDamage, OnTakeDamage);
		
		if(StrEqual(classname, "npc_sentry_ground"))
		{
			DHookEntity(g_hMotorDetour, false, entity);
			SDKHook(entity, SDKHook_SpawnPost, Hook_SentryGroundSpawnPost);
		}
		else
		{
			PrecacheSound("npc/sentry_ground/die.wav", true); //precache sound so it can be played
			DHookEntity(g_hShootDetour, false, entity);   //shoot sound hook
			SDKHook(entity, SDKHook_SpawnPost, Hook_SentryCeilingSpawnPost);
		}
    }
}

public void Hook_SentryGroundSpawnPost(const int iEntIndex)
{	

	

	if(GetConVarInt(g_bTurretSpotlightAllowed) == 1)
	{
		CreateSpotlight(entity); //create and attach spotlight
	}
		
	//Get and 

		
	if(GetConVarInt(g_bTurretLensflareAllowed) == 1)
	{
		CreateLensflare(entity); //create and attach flare
	}
}

public void Hook_SentryCeilingSpawnPost(const int iEntIndex)
{
	if(GetConVarInt(g_bTurretSpriteAllowed) == 1)
	{
		CreateAlarmSprite(entity); //create and attach alarm sprite
	}
	
	if(GetConVarInt(g_bTurretLensflareAllowed) == 1)
	{
		CreateLensflare(entity); //create and attach flare
	}
	
	
	//fix bbox
		
	float vecMins[3], vecMinsPre[3];
	float vecMaxs[3], vecMaxsPre[3];

	GetEntPropVector(entity, Prop_Send, "m_vecMins", vecMins);
	GetEntPropVector(entity, Prop_Send, "m_vecMinsPreScaled", vecMinsPre);
	GetEntPropVector(entity, Prop_Send, "m_vecMaxs", vecMaxs);
	GetEntPropVector(entity, Prop_Send, "m_vecMaxsPreScaled", vecMaxsPre);

	float defMins[3] = { -13.0, -13.0, -0.0 };
	float defMaxs[3] = {  13.0,  13.0, 72.0 };

	float newMins[3] = { -13.79, -10.06, -0.24 };
	float newMaxs[3] = {  29.6,    9.84, 59.17 };

	bool isDefault = true;
	for (int i = 0; i < 3; i++)
	{
		if (vecMins[i] != defMins[i] || vecMinsPre[i] != defMins[i] ||
			vecMaxs[i] != defMaxs[i] || vecMaxsPre[i] != defMaxs[i])
		{
			isDefault = false;
			break;
		}
	}

	if (isDefault)
	{
		SetEntPropVector(entity, Prop_Send, "m_vecMins", newMins);
		SetEntPropVector(entity, Prop_Send, "m_vecMinsPreScaled", newMins);
		SetEntPropVector(entity, Prop_Send, "m_vecMaxs", newMaxs);
		SetEntPropVector(entity, Prop_Send, "m_vecMaxsPreScaled", newMaxs);

		RequestFrame(HitboxPath, entity);
	}
	else
	{
		float flGravity = GetEntPropFloat(entity, Prop_Data, "m_flGravity");

		//needs to be fixed, RequestFrame() works even if the game is paused
		if (flGravity < 22)
		{
			char buffer[32];
			FloatToString(flGravity + 1.0, buffer, sizeof(buffer));
				
			DispatchKeyValue(entity, "gravity", buffer); 
			RequestFrame(HitboxPath, entity);
		}
	}
}

//when method DeathSound is called
public MRESReturn OnDeathSound(int entity)
{
	DeathEffects(entity);
	
    return MRES_Ignored;
}

//when method RetractSound is called
public MRESReturn OnRetractSound(int entity)
{
	char classname[64];
	GetEntityClassname(entity, classname, sizeof(classname));

	if (StrEqual(classname, "npc_sentry_ceiling"))
	{
		SetEntProp(entity, Prop_Send, "m_nSkin", 1); //set disabled skin
		
		int spotlight = FindEffect(entity, 0); //get spotlight
		
		//if is valied - light off
		if(IsValidEntity(spotlight))
		{
			AcceptEntityInput(spotlight, "LightOff");
		}
	}
	else
	{
		int sprite = FindEffect(entity, 2); //get sprite
		
		//if is valied - light off
		if(IsValidEntity(sprite))
		{
			AcceptEntityInput(sprite, "HideSprite");
		}
	}
	
	int flare = FindEffect(entity, 1); //get lensflare
	
	//if is valied - hide lensflare
	if(IsValidEntity(flare))
	{
		AcceptEntityInput(flare, "HideLensFlare");
	}
	
    return MRES_Ignored; //we don't want to change anything, return ignore
}

//when method CNPC_Sentry_Ceiling::ShootSound is called
public MRESReturn OnShootSound(int entity)
{
	int particle = GetEntPropEnt(entity, Prop_Data, "m_hEmitter"); //get the fire particle entity
	
	//return and ignore if no particle entity
	if (!IsValidEntity(particle))
		return MRES_Ignored;

	//create newlight_point entity
    int newlightpoint = CreateEntityByName("newlight_point");
    if (newlightpoint == -1)
		return MRES_Ignored;

    DispatchKeyValue(newlightpoint, "lightcolor", "255 192 64 255"); //color
    DispatchKeyValue(newlightpoint, "intensity", "512"); //intensity
    DispatchKeyValue(newlightpoint, "range", "100"); //range
    DispatchKeyValue(newlightpoint, "specmultiplier", "0"); //specular is disabled, just like with sentry ground
    DispatchKeyValue(newlightpoint, "style", "1"); //Flicker A
	DispatchKeyValue(newlightpoint, "lighttype", "2"); //dynamic

    DispatchSpawn(newlightpoint); //spawn new newlight_point
	
	//get particle pos
    float origin[3];
    GetEntPropVector(particle, Prop_Send, "m_vecOrigin", origin);
	
	//teleport newlight_point to the particle entity
    TeleportEntity(newlightpoint, origin, NULL_VECTOR, NULL_VECTOR);


	//attach entity to turret
	SetVariantString("!activator");
	AcceptEntityInput(newlightpoint, "SetParent", entity);

	//attach to muzzle and kill self after 0.25 seconds
	char output[128];
	
	Format(output, sizeof(output), "OnUser1 !self,SetParentAttachment,muzzle,0.0,1");
	SetVariantString(output);
	AcceptEntityInput(newlightpoint, "AddOutput");
	
	Format(output, sizeof(output), "OnUser1 !self,Kill,,0.25,1");
	SetVariantString(output);
	AcceptEntityInput(newlightpoint, "AddOutput");
	
    AcceptEntityInput(newlightpoint, "FireUser1");
	
    return MRES_Ignored;
}

public Action OnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damagetype, int &weapon, float damageForceNPC[3], float damagePosition[3])
{
	int health = GetEntProp(victim, Prop_Data, "m_iHealth");
	
	if(!(health <= -20))
		return Plugin_Continue;

	int entity = victim;
		
	AcceptEntityInput(victim, "Kill");
		
	int explosion = CreateEntityByName("env_explosion");
	int shooter = CreateEntityByName("env_shooter");
	if (explosion == -1 || shooter == -1)
		return;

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

		
	char classname[64];
	GetEntityClassname(victim,classname,sizeof(classname));
	if (StrEqual(classname, "npc_sentry_ground"))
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

//Create spotlight and attach to the turret
void CreateSpotlight(int entity)
{
	//we need to get turret's pos and shift the last pos value by -7, 
	//so we will attach entity properly, because the attachment's view angle isn't proper for some reason
    float origin[3];
    GetEntPropVector(entity, Prop_Send, "m_vecOrigin", origin);

    origin[2] -= 7;

	//create new spotlight entity
    int spotlight = CreateEntityByName("point_spotlight");
    if (spotlight == -1)
		return;
	
    float angles[3] = {90.0, 0.0, 0.0};
	
	//set vectors we need
    TeleportEntity(spotlight, origin, angles, NULL_VECTOR);

    DispatchKeyValue(spotlight, "rendercolor", "255 0 0"); //color
    DispatchKeyValue(spotlight, "spotlightlength", "20"); //beam length
    DispatchKeyValue(spotlight, "spotlightwidth", "15"); //beam width
    DispatchKeyValue(spotlight, "hdrcolorscale", "0.3"); //transparency 
    DispatchKeyValue(spotlight, "spawnflags", "2"); 	//no dlight
	DispatchKeyValue(spotlight, "friction", "4242424242"); //mark that we will use to define if it is the spotlight we want to kill

    DispatchSpawn(spotlight); //spawn new spotlight

	//the name is the new name for spotlight + turret's index
    char name[64];
    Format(name, sizeof(name), "Spotlight_SentryCeiling_%d", entity);
    DispatchKeyValue(spotlight, "targetname", name);

	//attach entity to activator (turret)
	SetVariantString("!activator");
	AcceptEntityInput(spotlight, "SetParent", entity);

	//set parent attachment maintain offset via AddOutput + FireUser1
	char output[128];
	Format(output, sizeof(output), "OnUser1 %s,SetParentAttachmentMaintainOffset,alarm,0.00,1", name);
	SetVariantString(output);
	AcceptEntityInput(spotlight, "AddOutput");
	
    AcceptEntityInput(spotlight, "FireUser1");
}

//Create lens flare and attach it to the turret.


//When death anim is finished and few frames past - set proper hitbox values and kill stuff that we don't need any more
void TurretPostDeath(int entity)
{
	char classname[64];
	GetEntityClassname(entity, classname, sizeof(classname));
	
	//Hitbox values for vector maxs and vector mins to set
	if (StrEqual(classname, "npc_sentry_ceiling"))
	{
		float vecMins[3] = { -15.13, -15.13, -26.76 };
		float vecMaxs[3] = { 18.27, 15.13, 18.25 };
		SetEntPropVector(entity, Prop_Send, "m_vecMins", vecMins);
		SetEntPropVector(entity, Prop_Send, "m_vecMaxs", vecMaxs);
		SetEntPropVector(entity, Prop_Send, "m_vecMaxsPreScaled", vecMins);
		SetEntPropVector(entity, Prop_Send, "m_vecMinsPreScaled", vecMaxs);
	}
	else
	{
		float vecMins[3] = { -13.79, -10.06, -0.24 };
		float vecMaxs[3] = { 29.6, 9.84, 59.17 };
		SetEntPropVector(entity, Prop_Send, "m_vecMins", vecMins);
		SetEntPropVector(entity, Prop_Send, "m_vecMaxs", vecMaxs);
		SetEntPropVector(entity, Prop_Send, "m_vecMaxsPreScaled", vecMins);
		SetEntPropVector(entity, Prop_Send, "m_vecMinsPreScaled", vecMaxs);
	}
	
	//Kill beam, sprites, particles for ceiling turret
	if (StrEqual(classname, "npc_sentry_ceiling"))
	{
		int particle = GetEntPropEnt(entity, Prop_Data, "m_hEmitter"); //particles (sometimes is not removed)
		
		if(IsValidEntity(particle))
		{
			AcceptEntityInput(particle, "Kill");
		}
		
		int beam = GetEntPropEnt(entity, Prop_Data, "m_hBeam"); //beam
		
		if(IsValidEntity(beam))
		{
			AcceptEntityInput(beam, "Kill");
		}
		
		int beamEnd = GetEntPropEnt(entity, Prop_Data, "m_hBeamEnd"); //beam's end sprite
		
		if(IsValidEntity(beamEnd))
		{
			AcceptEntityInput(beamEnd, "Kill");
		}
		
		int beamGlow = GetEntPropEnt(entity, Prop_Data, "m_hBeamGlow"); //turret's sprite
		
		if(IsValidEntity(beamGlow))
		{
			AcceptEntityInput(beamGlow, "Kill");
		}
	}
	else
	{
	}
}

//when turret is "dead"
void DeathEffects(int entity)
{
	char classname[64];
	GetEntityClassname(entity, classname, sizeof(classname));
	
	if(StrEqual(classname, "npc_sentry_ceiling"))
	{
		SetEntProp(entity, Prop_Send, "m_nSkin", 1); //disabled ceiling turret skin
		int spotlight = FindEffect(entity, 0); //get parented spotlight created by this plugin
		
		//light off if is valied 
		if (IsValidEntity(spotlight))
		{
			AcceptEntityInput(spotlight, "LightOff");
		}
		
		//We need to delay kill so we don't get "spotlight teleport" to worldspawn
		if (IsValidEntity(spotlight))
		{
			char newOutput[128];
			Format(newOutput, sizeof(newOutput), "OnUser4 !self,Kill,,1.00,1");
			SetVariantString(newOutput);
			AcceptEntityInput(spotlight, "AddOutput");
		
			AcceptEntityInput(spotlight, "FireUser4");
		}
	}
	else
	{
		int alarmsprite = FindEffect(entity, 2); //get parented sprite created by this plugin
		
		if (IsValidEntity(alarmsprite))
		{
			AcceptEntityInput(alarmsprite, "Kill");
		}
	}
	
	//Cycle the anim check until the anim isn't what we need to remove ents and fix hitbox values
	CheckAnim(entity);
	
	int flare = FindEffect(entity, 1); //the same for lensflare
	
	//kill if is valid
	if (IsValidEntity(flare))
	{	
		AcceptEntityInput(flare, "Kill");
	}
	
	//Get env_smoketrail used by this turret and kill it after a specified amount of time
	
	if(GetConVarFloat(g_flTurretSmokeLifeTime) > 0.0) //don't kill if we don't want
	{
		int smoke = GetEntPropEnt(entity, Prop_Data, "m_hSmoke"); //get env_smoketrail used by this entity
		
		//if is valid - kill input and get the amount of time from the cvar
		if (IsValidEntity(smoke))
		{
			char killInput[64];
			Format(killInput, sizeof(killInput), "OnUser4 !self,Kill,,%.2f,1", GetConVarFloat(g_flTurretSmokeLifeTime));
			SetVariantString(killInput);
				
			AcceptEntityInput(smoke, "AddOutput");
			AcceptEntityInput(smoke, "FireUser4");
		}
	}
}

//Used to get spotlight or lensflare when we need, num defines what we are looking for, 0 - spot light, 1 - lensflare, 2 - sprite
int FindEffect(int entity, int num)
{
	if (!IsValidEntity(entity)) return -1; //if turret doesn't exists or is not valid - return
	
	int child = GetEntPropEnt(entity, Prop_Data, "m_hMoveChild"); //get first child by getting a value from  m_hMoveChild
	char classname[64]; //classname to check
	
	while (child != -1) //while child is valid/exists - check it
	{
		GetEntityClassname(child, classname, sizeof(classname)); //get classname of the child
//		PrintToChatAll("Child entity: %d (%s)", child, classname);
		
		if(StrEqual(classname, "point_spotlight") && num == 0)
		{
			//if no HammerID and the friction value is what we need - we found it
			if(GetEntProp(child, Prop_Data, "m_iHammerID") == 0 || GetEntPropFloat(child, Prop_Data, "m_flFriction") == 4242424242.0) 
			{
//				PrintToChatAll("We get spotlight: %d (%s)", child, classname);			
				return child;
			}
		}
		
		if(StrEqual(classname, "env_lensflare") && num == 1)
		{
			if(GetEntProp(child, Prop_Data, "m_iHammerID") == 0 || GetEntPropFloat(child, Prop_Data, "m_flFriction") == 4242424242.0) 
			{
//				PrintToChatAll("We get flare: %d (%s)", child, classname);			
				return child;
			}
		}
		
		if(StrEqual(classname, "env_sprite") && num == 2)
		{
			if(GetEntProp(child, Prop_Data, "m_iHammerID") == 0 || GetEntPropFloat(child, Prop_Data, "m_flFriction") == 42424242424242424242.0) 
			{
//				PrintToChatAll("We get sprite: %d (%s)", child, classname);			
				return child;
			}
		}
		
		child = GetEntPropEnt(child, Prop_Data, "m_hMovePeer");
	}
//	PrintToChatAll("Nothing FindSpotlight");
	return -1; //if nothing what we need was found	
}