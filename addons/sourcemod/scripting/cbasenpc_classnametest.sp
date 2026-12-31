#pragma semicolon 1
#pragma newdecls required

#define CBASENPC_BLACKMESA

#include <sourcemod>
#include <cbasenpc>

public Plugin myinfo =
{
    name = "CBaseNPC Client Entity Logger",
    author = "MyGamepedia / OpenAI",
    description = "Logs newly created client entities",
    version = "1.0.0",
    url = ""
};

public void OnPluginStart()
{
    LogMessage("[CLIENT ENTITY LOGGER] Loaded.");
}

public void OnEntityCreatedClient(int ref, const char[] classname, Address address)
{
    CClientEntity entity = CClientEntity(ref);

    int index;
    char network[96];
    char map[96];
    char local[96];
    char replicated[256];
    char effective[256];

    entity.GetClassnameDiagnostics(
        index,
        network, sizeof(network),
        map, sizeof(map),
        local, sizeof(local),
        replicated, sizeof(replicated),
        effective, sizeof(effective)
    );

    LogMessage(
        "[CLIENT ENTITY] classname=%s index=%d net=%s map=%s local=%s replicated=%s effective=%s",
        classname,
        index,
        network,
        map,
        local,
        replicated,
        effective
    );
}

public void OnEntityDestroyedClient(int ref)
{
    LogMessage(
        "[CLIENT ENTITY] DESTROYED ref=%d",
        ref
    );
}