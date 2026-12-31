#pragma semicolon 1
#pragma newdecls required

// Load only during initial process startup: the runtime network schema is
// finalized once after all plugins have loaded and survives map changes.
#define CBASENPC_BLACKMESA
#include <sourcemod>
#include <sdktools>
#include <cbasenpc>

#define TEST_CLASS      "npc_recvtest"
#define TEST_NETCLASS   "CNPC_RecvTest"
#define TEST_SENDTABLE  "DT_NPC_RecvTest"
#define TEST_BASE_CLASS "CAI_BaseNPC"

CEntityFactory g_ServerFactory;
CEntityFactoryClient g_ClientFactory;
ArrayList g_Entities;
int g_NextSerial;
int g_ClientCreated;
int g_ClientFailures;

public Plugin myinfo =
{
    name = "CBaseNPC ServerClass cache test",
    author = "OpenAI / CBaseNPC",
    description = "Stresses npc_recvtest networking without a GetServerClass SourceHook",
    version = "1.0.0",
    url = ""
};

public void OnPluginStart()
{
    g_Entities = new ArrayList();

    RegAdminCmd("sm_recvtest_spawn", Command_Spawn, ADMFLAG_ROOT,
        "Spawn 1..64 npc_recvtest entities (default 32) near a player.");
    RegAdminCmd("sm_recvtest_remove", Command_Remove, ADMFLAG_ROOT,
        "Remove entities created by this test plugin.");
    RegAdminCmd("sm_recvtest_status", Command_Status, ADMFLAG_ROOT,
        "Print server/client npc_recvtest counters and schema diagnostics.");

    g_ServerFactory = new CEntityFactory(TEST_CLASS, ServerConstructor, ServerRemove);
    g_ServerFactory.DeriveFromClass("npc_human_grunt");
    g_ServerFactory.DefineServerClass(TEST_NETCLASS, TEST_SENDTABLE, TEST_BASE_CLASS);
    g_ServerFactory.BeginDataMapDesc("CNPC_RecvTest")
        .DefineIntField("m_iRecvTestSerial", 1, NULL_STRING, true, 32,
            CBaseNPCSendProp_Unsigned | CBaseNPCSendProp_ChangesOften)
        .DefineFloatField("m_flRecvTestValue", 1, NULL_STRING, true, 32,
            CBaseNPCSendProp_NoScale | CBaseNPCSendProp_ChangesOften)
        .EndDataMapDesc();
    g_ServerFactory.Install();

    g_ClientFactory = new CEntityFactoryClient(TEST_CLASS, ClientConstructor, ClientRemove);
    g_ClientFactory.DefineClientClass(TEST_NETCLASS, TEST_SENDTABLE, TEST_BASE_CLASS);
    g_ClientFactory.DeriveFromNetworkClass(TEST_BASE_CLASS);
    g_ClientFactory.Install();

    LogMessage("[RECVTEST] Declared %s: %s/%s derives from npc_human_grunt/%s.",
        TEST_CLASS, TEST_NETCLASS, TEST_SENDTABLE, TEST_BASE_CLASS);
}

public void OnAllPluginsLoaded()
{
    LogMessage("[RECVTEST] Declarations complete; the once-only schema finalization follows.");
}

public void OnMapStart()
{
    g_Entities.Clear();
    g_ClientCreated = 0;
    g_ClientFailures = 0;
}

void ServerConstructor(int entity)
{
    int serial = ++g_NextSerial;
    SetEntProp(entity, Prop_Data, "m_iRecvTestSerial", serial);
    SetEntPropFloat(entity, Prop_Data, "m_flRecvTestValue", float(serial) + 0.25);
    CBaseEntity(entity).NetworkStateChanged();
    LogMessage("[RECVTEST/SERVER] constructed ent=%d ref=0x%X serial=%d",
        entity, EntIndexToEntRef(entity), serial);
}

void ServerRemove(int entity)
{
    LogMessage("[RECVTEST/SERVER] removing ent=%d ref=0x%X", entity, EntIndexToEntRef(entity));
}

void ClientConstructor(int clientRef)
{
    CClientEntity entity = CClientEntity(clientRef);
    char network[64];
    entity.GetNetworkClass(network, sizeof(network));
    LogMessage("[RECVTEST/CLIENT] constructor ref=0x%X entindex=%d network=%s (pre-decode)",
        entity.GetHandleRef(), entity.GetEntIndex(false), network);
}

void ClientRemove(int clientRef)
{
    CClientEntity entity = CClientEntity(clientRef);
    LogMessage("[RECVTEST/CLIENT] removing ref=0x%X entindex=%d",
        entity.GetHandleRef(), entity.GetEntIndex(false));
}

public void OnEntityCreatedClient(int clientRef, const char[] classname, Address address)
{
    if (!StrEqual(classname, TEST_CLASS))
        return;

    CClientEntity entity = CClientEntity(clientRef);
    char network[64];
    entity.GetNetworkClass(network, sizeof(network));
    int serial = entity.GetProp(Prop_Send, "m_iRecvTestSerial");
    float value = entity.GetPropFloat(Prop_Send, "m_flRecvTestValue");
    bool ok = StrEqual(network, TEST_NETCLASS) && serial > 0 && value == float(serial) + 0.25;

    g_ClientCreated++;
    if (!ok)
        g_ClientFailures++;

    LogMessage("[RECVTEST/CLIENT] %s ref=0x%X network=%s serial=%d value=%.2f address=%X",
        ok ? "PASS" : "FAIL", entity.GetHandleRef(), network, serial, value, address);
}

public Action Command_Spawn(int client, int args)
{
    int viewer = client;
    if (viewer < 1 || !IsClientInGame(viewer))
    {
        viewer = 0;
        for (int i = 1; i <= MaxClients; i++)
        {
            if (IsClientInGame(i) && !IsFakeClient(i))
            {
                viewer = i;
                break;
            }
        }
    }
    if (!viewer)
    {
        ReplyToCommand(client, "[RECVTEST] Join the server first so the entities enter a client's PVS.");
        return Plugin_Handled;
    }

    int count = args >= 1 ? GetCmdArgInt(1) : 32;
    count = Clamp(count, 1, 64);

    float origin[3];
    GetClientAbsOrigin(viewer, origin);
    int created;
    for (int i; i < count; i++)
    {
        int entity = CreateEntityByName(TEST_CLASS);
        if (entity == -1)
        {
            LogError("[RECVTEST] CreateEntityByName failed at %d/%d", i + 1, count);
            break;
        }

        if (!DispatchSpawn(entity))
        {
            LogError("[RECVTEST] DispatchSpawn failed for ent=%d", entity);
            RemoveEntity(entity);
            break;
        }

        float position[3];
        position[0] = origin[0] + 96.0 + float(i % 8) * 40.0;
        position[1] = origin[1] + float(i / 8) * 40.0;
        position[2] = origin[2];
        TeleportEntity(entity, position, NULL_VECTOR, NULL_VECTOR);
        SetEntityMoveType(entity, MOVETYPE_NONE);

        char network[64];
        GetEntityNetClass(entity, network, sizeof(network));
        if (!StrEqual(network, TEST_NETCLASS))
        {
            LogError("[RECVTEST] FAIL ent=%d returned ServerClass %s, expected %s",
                entity, network, TEST_NETCLASS);
        }

        g_Entities.Push(EntIndexToEntRef(entity));
        created++;
    }

    ReplyToCommand(client,
        "[RECVTEST] Spawned %d/%d. Keep them in PVS; use sm_recvtest_status and sm_recvtest_remove.",
        created, count);
    return Plugin_Handled;
}

public Action Command_Remove(int client, int args)
{
    int removed;
    for (int i = g_Entities.Length - 1; i >= 0; i--)
    {
        int entity = EntRefToEntIndex(g_Entities.Get(i));
        if (entity != INVALID_ENT_REFERENCE && IsValidEntity(entity))
        {
            RemoveEntity(entity);
            removed++;
        }
    }
    g_Entities.Clear();
    ReplyToCommand(client, "[RECVTEST] Removed %d entities.", removed);
    return Plugin_Handled;
}

public Action Command_Status(int client, int args)
{
    int alive;
    for (int i; i < g_Entities.Length; i++)
    {
        int entity = EntRefToEntIndex(g_Entities.Get(i));
        if (entity != INVALID_ENT_REFERENCE && IsValidEntity(entity))
            alive++;
    }

    ReplyToCommand(client,
        "[RECVTEST] server alive=%d tracked=%d; client created=%d failures=%d; client runtime=%d",
        alive, g_Entities.Length, g_ClientCreated, g_ClientFailures,
        CClientEntityManager.IsAvailable());
    ServerCommand("cbasenpc_dump_netclasses %s", TEST_NETCLASS);
    ServerCommand("cbasenpc_dump_clientclasses %s", TEST_NETCLASS);
    return Plugin_Handled;
}

int Clamp(int value, int minimum, int maximum)
{
    if (value < minimum)
        return minimum;
    if (value > maximum)
        return maximum;
    return value;
}
