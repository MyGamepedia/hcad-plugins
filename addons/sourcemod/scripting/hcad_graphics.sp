//See LightGenerate_RPG() for more context and details

//Notes:
//m_flFriction 1.00 - we are spawned entity which don't have dlight yet
//m_flFriction 1.50 - we are entity and we have the dlight
//m_flFriction 1.60 - we are tripmine which is not activated and we have dlight
//m_flFriction 1.70 - we are fully activated tripmine with dlight

//nihiballz
//models/effects/combineball.mdl 
//m_nBallTypeNum 0 - The launched electric balls.
//m_nBallTypeNum 9 - The shock wave.
//m_nBallTypeNum 10 - The shock wave.
//m_nBallTypeNum 5 - The 22 electric balls.

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <sdktools_functions>

ConVar sv_hcad_more_lights;

//Create effects for these ents
#include "hcad_graphics/entityflame"
#include "hcad_graphics/env_fire_trail"

#include "hcad_graphics/grenade_rpg" //also grenade_apache_rpg
#include "hcad_graphics/grenade_spit"
#include "hcad_graphics/grenade_tank_shell"
#include "hcad_graphics/grenade_tow"
#include "hcad_graphics/grenade_tripmine"

#include "hcad_graphics/projectile_electric_ball_large"
#include "hcad_graphics/projectile_electric_ball"
#include "hcad_graphics/projectile_electrocluster_chunk"
#include "hcad_graphics/projectile_electrocluster_intermediate"
#include "hcad_graphics/projectile_electrocluster_parent"

public Plugin myinfo =
{
    name = "[HCAD] More Lights",
    author = "MyGamepedia",
    description = "Now more entities will cast dynamic lights, wow!!!",
    version = "1.0",
    url = ""
};


public void OnPluginStart()
{
    sv_hcad_more_lights = CreateConVar("sv_hcad_more_lights", "1.0", "Enable more lights.", FCVAR_NONE, true, 0.0, true, 1.0);
}

//detect entity spawn and find what it is
public void OnEntityCreated(int entity, const char[] classname)
{
	//don't create lights when we don't want
	if (!sv_hcad_more_lights.BoolValue)
		return;

	//see "grenade_rpg.inc"
	if (StrEqual(classname, "grenade_rpg"))
    {
		//here is what i learned, my dear reader:
		//DON'T SPAWN ANYTHING IF IN OnEntityCreated()!!!!
		//The reason why is because the entity can shift edict slot
		//after spawn, so if created light HERE - it may be attached to
		//wrong ent.
		//Before I used RequestFrame() + classname double check, and it was
		//dirty trick that worked, cuz I had no idea back when how to do it
		//properly.
		//So, my advice, if something relies on ent params (e.g. entindex),
		//and don't use raw C++ pointer (e.g. for dhooks), use pre/post spawn hook,
		//and you are fine, my dear reader, unless needed ^_^
		SDKHook(entity, SDKHook_SpawnPost, LightGenerate_RPG);
		return;
    }
	
	if (StrEqual(classname, "grenade_apache_rpg"))
    {
		SDKHook(entity, SDKHook_SpawnPost, LightGenerate_RPG); //both are rpg grenades, this is why
		return;
    }

	if (StrEqual(classname, "entityflame")) //dlight for entityflame doesn't appear for "On fire" flagged gib entity, so we need to do it by hand 
    {
		//needed RequestFrame() cuz we don't have parent on spawn
		RequestFrame(LightGenerate_GibFlame, EntIndexToEntRef(entity));
		return;
    }
	
	if (StrEqual(classname, "env_fire_trail"))
    {
		//gib flame reason
		RequestFrame(LightGenerate_FireTrail, EntIndexToEntRef(entity));
		return;
    }
	
	if (StrEqual(classname, "grenade_spit"))
    {
		SDKHook(entity, SDKHook_SpawnPost, LightGenerate_spit);
		return;
    }
	
	if (StrEqual(classname, "grenade_tank_shell"))
    {
		SDKHook(entity, SDKHook_SpawnPost, LightGenerate_TankShell);
		return;
    }
	
	if (StrEqual(classname, "grenade_tow"))
    {
		SDKHook(entity, SDKHook_SpawnPost, LightGenerate_Tow);
		return;
    }
	
	if (StrEqual(classname, "grenade_tripmine"))
	{
		//needed cuz sm doesn't let me to spawn ents during map load
		RequestFrame(LightGenerate_tripmine, EntIndexToEntRef(entity));
		return;
    }
	
	if (StrEqual(classname, "projectile_electric_ball_large"))
    {
		SDKHook(entity, SDKHook_SpawnPost, LightGenerate_ElectricBallLarge);
		return;
    }
	
	if (StrEqual(classname, "projectile_electrocluster_parent"))
    {
		SDKHook(entity, SDKHook_SpawnPost, LightGenerate_ElectroClusterParent);
		return;
    }

	if (StrEqual(classname, "projectile_electric_ball"))
    {
		SDKHook(entity, SDKHook_SpawnPost, LightGenerate_ElectricBallSmall);
		return;
    }
	
	if (StrEqual(classname, "projectile_electrocluster_intermediate"))
    {
		SDKHook(entity, SDKHook_SpawnPost, LightGenerate_ElectroClusterIntermediate);
		return;
    }

	if (StrEqual(classname, "projectile_electrocluster_chunk"))
    {
		SDKHook(entity, SDKHook_SpawnPost, LightGenerate_ElectroClusterChunk);
		return;
    }
}