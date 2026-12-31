#pragma newdecls required
#pragma semicolon 1

#include <sourcemod>
#include <sdkhooks>
#include <sdktools>

ConVar r_portalsopenall;

//-----------------------------------------------------------------------------
// Purpose: Init plugin.
//-----------------------------------------------------------------------------
public void OnPluginStart()
{
	//get r_portalsopenall var ref
	r_portalsopenall = FindConVar("r_portalsopenall");
}

//-----------------------------------------------------------------------------
// Purpose: There is a hack for hc_t0a1b2 to avoid reflective glass broken reflections by disabling area portals.
//			Set the convar value back on map start, if the map name is not hc_t0a1b2.
//-----------------------------------------------------------------------------
public void OnMapStart()
{
    char map[PLATFORM_MAX_PATH];  
    GetCurrentMap(map, sizeof(map));  
  
    if (!StrEqual(map, "hc_t0a1b2", false))  
    {
		r_portalsopenall.IntValue = 0;
    }  
}