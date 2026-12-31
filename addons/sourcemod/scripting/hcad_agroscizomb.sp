#pragma newdecls required
#pragma semicolon 1

#include <sourcemod>
#include <sdkhooks>
#include <sdktools>

ConVar sv_hcad_zombie_scie_agro_chance_skill_1;
ConVar sv_hcad_zombie_scie_agro_chance_skill_2;
ConVar sv_hcad_zombie_scie_agro_chance_skill_3;
ConVar skill;

public Plugin myinfo = {
    name = "[HCAD] Agro Scie Zomb",
    author = "MyGamepedia",
    description = "Agro Scie Zomb",
    version = "1.0",
    url = ""
};

//-----------------------------------------------------------------------------
// Purpose: Init plugin.
//-----------------------------------------------------------------------------
public void OnPluginStart()
{
    sv_hcad_zombie_scie_agro_chance_skill_1 = CreateConVar(
        "sv_hcad_zombie_scie_agro_chance_skill_1",
        "10",
        "Agro scientist zombie chance, skill 1.",
        FCVAR_NONE,
        true,
        1.0,
        true,
        100.0
    );
	
    sv_hcad_zombie_scie_agro_chance_skill_2 = CreateConVar(
        "sv_hcad_zombie_scie_agro_chance_skill_2",
        "20",
        "Agro scientist zombie chance, skill 2.",
        FCVAR_NONE,
        true,
        1.0,
        true,
        100.0
    );
	
    sv_hcad_zombie_scie_agro_chance_skill_3 = CreateConVar(
        "sv_hcad_zombie_scie_agro_chance_skill_3",
        "40",
        "Agro scientist zombie chance, skill 3.",
        FCVAR_NONE,
        true,
        1.0,
        true,
        100.0
    );
	
	//get skill var ref
	skill = FindConVar("skill");
}

//-----------------------------------------------------------------------------
// Purpose: Hook ragdolls creatiion.
//-----------------------------------------------------------------------------
public void OnEntityCreated(int entity, const char[] classname) 
{
	if (StrEqual(classname, "npc_zombie_scientist"))
	{
		SDKHook(entity, SDKHook_Spawn, Hook_ZombieScientistSpawnPost);
	}
}

//-----------------------------------------------------------------------------
// Purpose: Make agro with certain chance.
//-----------------------------------------------------------------------------
public void Hook_ZombieScientistSpawnPost(int iEntIndex)
{
	int iChance = 0;
	
	if (skill.IntValue == 1)
	{
		iChance = sv_hcad_zombie_scie_agro_chance_skill_1.IntValue;
	}
	else if (skill.IntValue == 2)
	{
		iChance = sv_hcad_zombie_scie_agro_chance_skill_2.IntValue;
	}
	else
	{
		iChance = sv_hcad_zombie_scie_agro_chance_skill_3.IntValue;
	}
	
	if (iChance < 1)
		return;
		
	int iRoll = GetRandomInt(1, 100);

	if (iRoll <= iChance)
	{
		PrecacheModel("models/zombies/aggressive/zombie_sci.mdl", 1);
		SetEntityModel(iEntIndex, "models/zombies/aggressive/zombie_sci.mdl");
	}
}