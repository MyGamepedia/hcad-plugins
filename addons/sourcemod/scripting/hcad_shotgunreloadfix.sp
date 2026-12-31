#include <sourcemod>  
#include <sdkhooks>  
#include <sdktools>  
#include <dhooks>  
  
// CUserCmd byte offsets  
#define UCMD_BUTTONS         36  
#define UCMD_VIEWANGLES      12  
#define UCMD_FORWARDMOVE     24  
#define UCMD_SIDEMOVE        28  
#define UCMD_UPMOVE          32  
#define UCMD_IMPULSE         40   // byte  - mask with 0xFF  
#define UCMD_WEAPONSELECT    44  
#define UCMD_RANDOM_SEED     52  
#define UCMD_MOUSEDX         56   // short - mask with 0xFFFF  
#define UCMD_MOUSEDY         58   // short - mask with 0xFFFF  
  
// Shotgun marker value stored in m_flFriction  
#define SHOTGUN_MARKER       42.0
  
public Plugin myinfo = {  
    name        = "[HCAD] Fast Shotgun Fire",  
    author      = "MyGamepedia",  
    description = "A better version of npc_pigeon's Shotgun Reload Interrupt Fix plugin.",  
    version     = "1.0",  
    url         = ""  
};
  
//-----------------------------------------------------------------------------  
// Purpose: Mark shotgun entities on spawn.  
//-----------------------------------------------------------------------------  
public void OnEntityCreated(int entity, const char[] classname)  
{  
    if (StrEqual(classname, "weapon_shotgun"))  
        SDKHook(entity, SDKHook_SpawnPost, Hook_ShotgunSpawnPost);  
}  
  
public void Hook_ShotgunSpawnPost(int iEntIndex)  
{  
    // Use m_flFriction as a marker so we avoid string compares every frame  
    SetEntPropFloat(iEntIndex, Prop_Data, "m_flFriction", SHOTGUN_MARKER);  
}
  
//-----------------------------------------------------------------------------  
// Purpose: Force shotgun fire even during reload animation.  
//          Credit: npc_pigeon (aka kyuugryphon) for the original solution.  
//-----------------------------------------------------------------------------  
public Action OnPlayerRunCmd(int client, int& buttons, int& impulse, float vel[3], float angles[3], int& weapon, 
						   int& subtype, int& cmdnum, int& tickcount, int& seed, int mouse[2])
{
    // Only care about attack inputs  
    if (!(buttons & IN_ATTACK) && !(buttons & IN_ATTACK2))  
        return Plugin_Continue;
		
	int iActiveWeapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
	
	if (iActiveWeapon == -1)
	{
		return Plugin_Continue;
	}
		
	bool bIsShotgun = (GetEntPropFloat(iActiveWeapon, Prop_Data, "m_flFriction") == SHOTGUN_MARKER);
	
	if (!bIsShotgun)
	{
		return Plugin_Continue;
	}
  
    int iSeq = GetEntProp(iActiveWeapon, Prop_Send, "m_nSequence");  
  
    // Sequences 11-14 are reload animations that block firing  
    if (iSeq >= 11 && iSeq <= 14)  
    {  
        float flCurTime = GetGameTime();  
        SetEntPropFloat(client,        Prop_Data, "m_flNextAttack",           flCurTime);  
        SetEntPropFloat(iActiveWeapon,  Prop_Send, "m_flNextPrimaryAttack",    flCurTime);  
        SetEntPropFloat(iActiveWeapon,  Prop_Send, "m_flNextSecondaryAttack",  flCurTime);
    }  
  
    return Plugin_Continue;
}