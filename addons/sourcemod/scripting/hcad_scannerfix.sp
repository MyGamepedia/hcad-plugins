#include <sourcemod>
#include <sdkhooks>
#include <sdktools>
#include <sdktools_functions>
#include <dhooks>

public void OnEntityCreated(int iEntIndex, const char[] classname)
{
	if (StrEqual(classname, "prop_retinalscanner"))
	{
		SDKHook(iEntIndex, SDKHook_SpawnPost, Hook_PropRetinalscannerSpawnPost);
	}
}

public void Hook_PropRetinalscannerSpawnPost(const int iEntIndex)
{
	DispatchKeyValue(iEntIndex, "classname", "prop_retinalscanner"); 
}