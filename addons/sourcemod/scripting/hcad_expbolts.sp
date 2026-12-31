#include <sourcemod>
#include <sdktools>
#include <sdkhooks>

public Plugin myinfo =
{
    name = "[HCAD] Multiplayer Bolts",
    author = "MyGamepedia",
    description = "Multiplayer bolts.",
    version = "1.0",
    url = ""
};

public void OnEntityCreated(int entity, const char[] classname)
{
	if (StrEqual(classname, "grenade_bolt"))
    {
		SDKHook(entity, SDKHook_SpawnPost, SetToExplodeInput);
    }
}

public void SetToExplodeInput(int entity)
{
	AcceptEntityInput(entity, "SetToExplode");
}