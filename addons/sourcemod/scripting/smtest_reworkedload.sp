#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>

public Plugin myinfo =
{
	name = "SMTest Reworked Load",
	author = "SourceMod Project",
	description = "Prints the reworked SourceMod load lifecycle to the server console",
	version = "1.0.0",
	url = ""
};

int g_Sequence;

void Mark(const char[] callback)
{
	PrintToServer("[SMTEST reworkedload #%02d] %s", ++g_Sequence, callback);
}

public void OnPluginStart()
{
	Mark("OnPluginStart");
}

public void OnAllPluginsLoaded()
{
	Mark("OnAllPluginsLoaded");
}

public void OnSourceModEngineReady()
{
	Mark("OnSourceModEngineReady");
}

public void OnAutoConfigsBuffered()
{
	Mark("OnAutoConfigsBuffered");
}

public void OnConfigsExecuted()
{
	Mark("OnConfigsExecuted");
}

public void OnMapInit(const char[] mapName)
{
	PrintToServer("[SMTEST reworkedload #%02d] OnMapInit: %s", ++g_Sequence, mapName);
}

public void OnMapStart()
{
	Mark("OnMapStart");
}

public void OnMapEnd()
{
	Mark("OnMapEnd");
}

public void OnPluginEnd()
{
	Mark("OnPluginEnd");
}
