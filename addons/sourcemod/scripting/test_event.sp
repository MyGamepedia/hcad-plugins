#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>

#define LOCAL_EVENT "command_localevent_fired"

public Plugin myinfo =
{
    name = "test_event",
    author = "HCAD",
    description = "Black Mesa client game events and player OnUser outputs",
    version = "1.1"
};

static const char g_Outputs[][] = {"OnUser1", "OnUser2", "OnUser3", "OnUser4"};
bool g_HookMap;
bool g_HookUser;
bool g_HookLocal;

public void OnPluginStart()
{
    for (int i = 0; i < sizeof(g_Outputs); i++)
        HookEntityOutput("player", g_Outputs[i], OnPlayerOutput);

    if (!IsDedicatedServer())
    {
        SubscribeClient();
        // In a listen game this limits the command to the host's console.
        // FCVAR_CLIENTDLL keeps it local to this client.
        RegServerCmd("firelocalclientevent", FireLocalClientEvent, "firelocalclientevent <text>", FCVAR_CLIENTDLL);
        RegServerCmd("sm_test_event", TestPlayerOutput, "sm_test_event <1-4> - fire a real player OnUser output");
    }
}

void SubscribeClient()
{
    if (!g_HookMap)
        g_HookMap = HookEventExClient("game_newmap", OnNewMap);
    if (!g_HookUser)
        g_HookUser = HookEventExClient("player_fired_onuser", OnPlayerEvent);
    if (!g_HookLocal)
        g_HookLocal = HookEventExClient(LOCAL_EVENT, OnLocalEvent);
}

public void OnSourceModEngineReady()
{
    if (!IsDedicatedServer())
        SubscribeClient();
}

public void OnMapStart()
{
    if (IsDedicatedServer())
        return;

    SubscribeClient();
    if (!g_HookMap || !g_HookUser || !g_HookLocal)
        LogError("[test_event] Missing client hooks (game_newmap=%d, player_fired_onuser=%d, command_localevent_fired=%d). Check resource/ModEvents.res.", g_HookMap, g_HookUser, g_HookLocal);
}

public void OnPluginEnd()
{
    if (g_HookMap)
        UnhookEventClient("game_newmap", OnNewMap);
    if (g_HookUser)
        UnhookEventClient("player_fired_onuser", OnPlayerEvent);
    if (g_HookLocal)
        UnhookEventClient(LOCAL_EVENT, OnLocalEvent);
}

public Action FireLocalClientEvent(int args)
{
    if (args == 0)
    {
        PrintToConsole(0, "[test_event] Usage: firelocalclientevent <text>");
        return Plugin_Handled;
    }

    char text[512];
    if (args == 1)
        GetCmdArg(1, text, sizeof(text));
    else
        GetCmdArgString(text, sizeof(text));

    Event event = CreateEvent(LOCAL_EVENT, true);
    if (event == null)
    {
        LogError("[test_event] Cannot create %s. Check resource/ModEvents.res.", LOCAL_EVENT);
        return Plugin_Handled;
    }

    event.SetString("text", text);
    FireEventClient(event);
    return Plugin_Handled;
}

public void OnLocalEvent(Event event, const char[] eventName, bool dontBroadcast)
{
    char text[512];
    event.GetString("text", text, sizeof(text));
    PrintToConsole(0, "[test_event][client] %s text=\"%s\"", eventName, text);
}

public void OnNewMap(Event event, const char[] eventName, bool dontBroadcast)
{
    char map[PLATFORM_MAX_PATH];
    event.GetString("mapname", map, sizeof(map));
    PrintToConsole(0, "[test_event][client] %s mapname=\"%s\"", eventName, map);
}

public void OnPlayerOutput(const char[] output, int caller, int activator, float delay)
{
    // FireUser inputs pass the player itself as caller. The activator can be different.
    if (caller < 1 || caller > MaxClients || !IsValidEntity(caller))
        return;

    int usernum = output[6] - '0';
    if (usernum < 1 || usernum > 4)
        return;

    char targetname[512];
    GetEntPropString(caller, Prop_Data, "m_iName", targetname, sizeof(targetname));

    Event event = CreateEvent("player_fired_onuser", true);
    if (event == null)
    {
        LogError("[test_event] player_fired_onuser is missing from resource/ModEvents.res");
        return;
    }

    event.SetString("name", targetname);
    event.SetInt("entindex", caller);
    event.SetInt("usernum", usernum);
    event.Fire();
}

public void OnPlayerEvent(Event event, const char[] eventName, bool dontBroadcast)
{
    char targetname[512];
    event.GetString("name", targetname, sizeof(targetname));
    PrintToConsole(0, "[test_event][client] %s name=\"%s\" entindex=%d usernum=%d",
                   eventName, targetname, event.GetInt("entindex"), event.GetInt("usernum"));
}

// Manual single-player test. Use the actual entity input so the event takes
// the same server -> client route as an output fired by the map.
public Action TestPlayerOutput(int args)
{
    int number = args == 1 ? GetCmdArgInt(1) : 0;
    if (number < 1 || number > 4 || MaxClients != 1 || !IsClientInGame(1))
    {
        PrintToServer("[test_event] In single player, use sm_test_event <1-4> after the map loads.");
        return Plugin_Handled;
    }

    char input[16];
    Format(input, sizeof(input), "FireUser%d", number);
    if (!AcceptEntityInput(1, input, 1, 1))
        LogError("[test_event] player rejected %s", input);

    return Plugin_Handled;
}
