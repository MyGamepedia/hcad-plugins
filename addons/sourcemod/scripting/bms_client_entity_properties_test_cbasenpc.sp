/**
 * Client entity property diagnostics for Black Mesa / CBaseNPC.
 * Requires the CBaseNPC Black Mesa build with cliententity.inc.
 * Client memory is only available in the Win32 client/listen-server process.
 *
 * Important: refs are NOT server entity indices. They may be negative; -1 is
 * invalid. RecvTable offsets may be -1 for sidecar/synthetic properties.
 */
#include <sourcemod>
#define CBASENPC_BLACKMESA
#include <cbasenpc>
#include <cbasenpc/bms/cliententity>

public Plugin myinfo =
{
    name = "BMS client entity properties test (CBaseNPC)",
    author = "danii / OpenAI",
    description = "Tests CBaseNPC client datamap and RecvTable property API",
    version = "0.2.0",
    url = ""
};

public void OnPluginStart()
{
    RegConsoleCmd("sm_bmscem_props", Command_Properties,
        "sm_bmscem_props <clientEntRef> - read common client fields");
    RegConsoleCmd("sm_bmscem_props_roundtrip", Command_PropertiesRoundTrip,
        "sm_bmscem_props_roundtrip <clientEntRef> - write current values back");
    RegConsoleCmd("sm_bmscem_removeclient", Command_RemoveClientEntity,
        "sm_bmscem_removeclient <clientEntRef> - remove a client-only entity");

    PrintToServer("[CBNPC props] CBaseNPC client manager available=%d",
        CClientEntityManager.IsAvailable());
}

bool ReadClientRefArgument(int client, int args, int &clientRef)
{
    if (!CClientEntityManager.IsAvailable())
    {
        ReplyToCommand(client, "[CBNPC props] Client subsystem unavailable (dedicated server / unsupported platform)");
        return false;
    }

    if (args < 1 || !GetCmdArgIntEx(1, clientRef))
    {
        ReplyToCommand(client, "[CBNPC props] A signed 32-bit clientEntRef is required");
        return false;
    }

    // BCompat client-only refs can be negative; only -1 means invalid.
    CClientEntity candidate = CClientEntity(clientRef);
    if (clientRef == -1 || !candidate.IsValid())
    {
        ReplyToCommand(client, "[CBNPC props] Invalid clientEntRef %d (0x%08X)",
            clientRef, clientRef);
        return false;
    }
    return true;
}

public Action Command_Properties(int client, int args)
{
    int clientRef;
    if (!ReadClientRefArgument(client, args, clientRef))
        return Plugin_Handled;

    CClientEntity ent = CClientEntity(clientRef);
    char classname[128], netclass[128];
    if (!ent.GetClassname(classname, sizeof(classname)))
        strcopy(classname, sizeof(classname), "<unknown>");
    bool hasNetclass = ent.GetNetworkClass(netclass, sizeof(netclass));

    ReplyToCommand(client,
        "[CBNPC props] ref=%d handle_ref=%d classname=%s networkable=%d netclass=%s",
        clientRef, ent.GetHandleRef(), classname, ent.IsNetworkable(),
        hasNetclass ? netclass : "<none>");

    if (ent.HasProp(Prop_Data, "m_vecAbsOrigin"))
    {
        float origin[3];
        ent.GetPropVector(Prop_Data, "m_vecAbsOrigin", origin);
        ReplyToCommand(client, "[CBNPC props] Data.m_vecAbsOrigin = %.3f %.3f %.3f",
            origin[0], origin[1], origin[2]);
    }

    if (ent.HasProp(Prop_Data, "m_fFlags"))
        ReplyToCommand(client, "[CBNPC props] Data.m_fFlags = %d",
            ent.GetProp(Prop_Data, "m_fFlags"));

    if (ent.HasProp(Prop_Data, "m_ModelName"))
    {
        char modelName[PLATFORM_MAX_PATH];
        ent.GetPropString(Prop_Data, "m_ModelName", modelName, sizeof(modelName));
        ReplyToCommand(client, "[CBNPC props] Data.m_ModelName = %s", modelName);
    }

    if (ent.HasProp(Prop_Send, "m_vecOrigin"))
    {
        float networkOrigin[3];
        ent.GetPropVector(Prop_Send, "m_vecOrigin", networkOrigin);
        ReplyToCommand(client,
            "[CBNPC props] Recv.m_vecOrigin = %.3f %.3f %.3f (physical offset %d)",
            networkOrigin[0], networkOrigin[1], networkOrigin[2],
            ent.GetRecvPropOffset("m_vecOrigin", true));
    }

    if (ent.HasProp(Prop_Send, "m_nModelIndex"))
    {
        int offset = ent.GetRecvPropOffset("m_nModelIndex", true);
        int namedValue = ent.GetProp(Prop_Send, "m_nModelIndex");
        if (offset >= 0)
        {
            // Only a physical offset is suitable for raw entity-memory access.
            int rawValue = ent.GetData(offset);
            ReplyToCommand(client,
                "[CBNPC props] Recv.m_nModelIndex = %d (physical offset %d, raw %d)",
                namedValue, offset, rawValue);
        }
        else
        {
            ReplyToCommand(client,
                "[CBNPC props] Recv.m_nModelIndex = %d (no physical offset; sidecar/synthetic)",
                namedValue);
        }
    }

    if (ent.HasProp(Prop_Send, "m_hOwnerEntity"))
    {
        // GetPropEntity requires an EHANDLE RecvProxy/custom EHandle metadata.
        ReplyToCommand(client, "[CBNPC props] Recv.m_hOwnerEntity = %d",
            ent.GetPropEntity(Prop_Send, "m_hOwnerEntity"));
    }

    return Plugin_Handled;
}

public Action Command_PropertiesRoundTrip(int client, int args)
{
    int clientRef;
    if (!ReadClientRefArgument(client, args, clientRef))
        return Plugin_Handled;

    CClientEntity ent = CClientEntity(clientRef);
    int checks = 0;

    if (ent.HasProp(Prop_Data, "m_fFlags"))
    {
        int value = ent.GetProp(Prop_Data, "m_fFlags");
        ent.SetProp(Prop_Data, "m_fFlags", value);
        checks++;
    }

    if (ent.HasProp(Prop_Data, "m_vecAbsOrigin"))
    {
        float value[3];
        ent.GetPropVector(Prop_Data, "m_vecAbsOrigin", value);
        ent.SetPropVector(Prop_Data, "m_vecAbsOrigin", value);
        checks++;
    }

    if (ent.HasProp(Prop_Data, "m_ModelName"))
    {
        char value[PLATFORM_MAX_PATH];
        ent.GetPropString(Prop_Data, "m_ModelName", value, sizeof(value));
        ent.SetPropString(Prop_Data, "m_ModelName", value);
        checks++;
    }

    if (ent.HasProp(Prop_Send, "m_nModelIndex"))
    {
        int value = ent.GetProp(Prop_Send, "m_nModelIndex");
        ent.SetProp(Prop_Send, "m_nModelIndex", value);
        checks++;
    }

    if (ent.HasProp(Prop_Send, "m_vecOrigin"))
    {
        float value[3];
        ent.GetPropVector(Prop_Send, "m_vecOrigin", value);
        ent.SetPropVector(Prop_Send, "m_vecOrigin", value);
        checks++;
    }

    if (ent.HasProp(Prop_Send, "m_hOwnerEntity"))
    {
        int value = ent.GetPropEntity(Prop_Send, "m_hOwnerEntity");
        ent.SetPropEntity(Prop_Send, "m_hOwnerEntity", value);
        // SetPropEntity already stores the handle. No second raw write is needed.
        checks++;
    }

    ReplyToCommand(client,
        "[CBNPC props] Completed %d same-value write checks for ref %d",
        checks, clientRef);
    return Plugin_Handled;
}

public Action Command_RemoveClientEntity(int client, int args)
{
    int clientRef;
    if (!ReadClientRefArgument(client, args, clientRef))
        return Plugin_Handled;

    CClientEntity ent = CClientEntity(clientRef);
    if (ent.IsNetworkable())
    {
        ReplyToCommand(client,
            "[CBNPC props] Ref %d is networked; CBaseNPC Remove() only supports client-only entities",
            clientRef);
        return Plugin_Handled;
    }

    ReplyToCommand(client, "[CBNPC props] Calling Remove() for client-only ref %d", clientRef);
    ent.Remove();
    return Plugin_Handled;
}
