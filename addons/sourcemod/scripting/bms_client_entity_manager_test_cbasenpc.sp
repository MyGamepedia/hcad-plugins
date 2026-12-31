/**
 * Client entity manager diagnostics for Black Mesa / CBaseNPC.
 * Requires the CBaseNPC Black Mesa build with cliententity.inc.
 *
 * Important: client refs are not server entity indices; -1 is invalid, while
 * opaque negative client-only refs and world entity index 0 may be valid.
 */
#include <sourcemod>
#define CBASENPC_BLACKMESA
#include <cbasenpc>
#include <cbasenpc/bms/cliententity>

public Plugin myinfo =
{
    name = "BMS Client Entity Manager test (CBaseNPC)",
    author = "danii / OpenAI",
    description = "Tests CBaseNPC client entity tracking and lifecycle forwards",
    version = "0.3.0",
    url = ""
};

public void OnPluginStart()
{
    RegConsoleCmd("sm_bmscem_dump", Command_DumpClientEntities,
        "sm_bmscem_dump [limit] - dump tracked client entities");
    RegConsoleCmd("sm_bmscem_find", Command_FindClientEntities,
        "sm_bmscem_find <classname*> [server=1|cpp=0|effective]");
    RegConsoleCmd("sm_bmscem_indextoref", Command_IndexToRef,
        "sm_bmscem_indextoref <networked index>");
    RegConsoleCmd("sm_bmscem_reftoindex", Command_RefToIndex,
        "sm_bmscem_reftoindex <client entref>");
    RegConsoleCmd("sm_bmscem_entfromhandleaddress", Command_EntityFromHandleAddress,
        "sm_bmscem_entfromhandleaddress <address> OR <holder ref> <handle offset>");
    RegConsoleCmd("sm_bmscem_classinfo", Command_ClassInfo,
        "sm_bmscem_classinfo <clientEntRef> - inspect classname sources and RecvTable");

    if (CClientEntityManager.IsAvailable())
        PrintToServer("[CBNPC test] loaded; %d client entities already tracked",
            CClientEntityManager.GetCount());
    else
        PrintToServer("[CBNPC test] client entity manager unavailable (dedicated server / unsupported platform)");
}

// Native CBaseNPC forwards replace the old DHooks client entity listeners.
// Existing entities are seeded silently; networked created callbacks occur
// after the initial receive update (FRAME_NET_UPDATE_END).
public void OnEntityCreatedClient(int clientEntRef,
                                  const char[] classname, Address clientAddress)
{
    CClientEntity ent = CClientEntity(clientEntRef);
    int index = ent.GetEntIndex(false);
    int handleRef = ent.GetHandleRef();
    CClientEntity addressEnt = CClientEntityManager.FromAddress(clientAddress);

    PrintToServer("[CBNPC created] ref=%d handle_ref=%d address_ref=%d entindex=%d address=0x%08X classname=%s",
        clientEntRef, handleRef, addressEnt.GetRef(), index,
        view_as<int>(clientAddress), classname);
}

public void OnEntityDestroyedClient(int clientEntRef)
{
    // CBaseNPC keeps the record alive for the duration of this callback.
    CClientEntity ent = CClientEntity(clientEntRef);
    bool valid = ent.IsValid();
    if (!valid)
    {
        PrintToServer("[CBNPC destroyed] ref=%d already invalid", clientEntRef);
        return;
    }

    Address address = ent.GetAddress();
    CClientEntity byAddress = CClientEntityManager.FromAddress(address);
    PrintToServer("[CBNPC destroyed] ref=%d address_ref=%d valid=%d address=0x%08X",
        clientEntRef, byAddress.GetRef(), valid, view_as<int>(address));
}

bool CheckClientManager(int client)
{
    if (CClientEntityManager.IsAvailable())
        return true;

    ReplyToCommand(client, "[CBNPC] Client entity manager unavailable (requires Black Mesa Win32 client)");
    return false;
}

bool ParseClientRef(int client, int args, int &clientRef)
{
    if (!CheckClientManager(client))
        return false;

    if (args < 1 || !GetCmdArgIntEx(1, clientRef))
    {
        ReplyToCommand(client, "[CBNPC] Invalid clientEntRef; specify a valid signed 32-bit reference");
        return false;
    }

    CClientEntity ent = CClientEntity(clientRef);
    if (clientRef == -1 || !ent.IsValid())
    {
        ReplyToCommand(client, "[CBNPC] Invalid clientEntRef; specify a valid signed 32-bit reference");
        return false;
    }
    return true;
}

bool ParseAddress(const char[] text, Address &address)
{
    // CBaseNPC's BMS client API is Win32: accept the complete unsigned 32-bit
    // range in decimal or 0x-prefixed hex without signed-int truncation.
    int parts[2];
    if (StringToInt64(text, parts, 0) != strlen(text) || parts[1] != 0 || parts[0] == 0)
        return false;

    address = view_as<Address>(parts[0]);
    return true;
}

public Action Command_EntityFromHandleAddress(int client, int args)
{
    if (!CheckClientManager(client))
        return Plugin_Handled;

    Address handleAddress;
    if (args == 1)
    {
        char argument[32];
        GetCmdArg(1, argument, sizeof(argument));
        if (!ParseAddress(argument, handleAddress))
        {
            ReplyToCommand(client, "[CBNPC] Invalid Win32 handle address (decimal or 0xHEX)");
            return Plugin_Handled;
        }
    }
    else if (args == 2)
    {
        int holderRef, handleOffset;
        if (!GetCmdArgIntEx(1, holderRef) || !GetCmdArgIntEx(2, handleOffset) ||
            handleOffset < 0 || holderRef == -1)
        {
            ReplyToCommand(client,
                "[CBNPC] Usage: sm_bmscem_entfromhandleaddress <holder clientEntRef> <handle offset>");
            return Plugin_Handled;
        }

        CClientEntity holder = CClientEntity(holderRef);
        if (!holder.IsValid())
        {
            ReplyToCommand(client, "[CBNPC] Holder ref %d is invalid", holderRef);
            return Plugin_Handled;
        }
        handleAddress = holder.GetAddress() + view_as<Address>(handleOffset);
    }
    else
    {
        ReplyToCommand(client, "[CBNPC] Usage: sm_bmscem_entfromhandleaddress <handle address>");
        ReplyToCommand(client, "[CBNPC]    or: sm_bmscem_entfromhandleaddress <holder clientEntRef> <handle offset>");
        return Plugin_Handled;
    }

    // This is a raw-memory test: the specified address/offset must really
    // point to a CBaseHandle stored in readable client memory.
    CClientEntity target = CClientEntityManager.FromHandleAddress(handleAddress);
    if (target.GetRef() == -1)
    {
        ReplyToCommand(client,
            "[CBNPC] handle_address=0x%08X has no valid tracked client entity handle",
            view_as<int>(handleAddress));
        return Plugin_Handled;
    }

    char classname[128];
    if (!target.GetClassname(classname, sizeof(classname)))
        strcopy(classname, sizeof(classname), "<unknown>");

    ReplyToCommand(client,
        "[CBNPC] handle_address=0x%08X -> ref=%d handle_ref=%d entindex=%d address=0x%08X classname=%s",
        view_as<int>(handleAddress), target.GetRef(), target.GetHandleRef(),
        target.GetEntIndex(false), view_as<int>(target.GetAddress()), classname);
    return Plugin_Handled;
}

public Action Command_IndexToRef(int client, int args)
{
    if (!CheckClientManager(client))
        return Plugin_Handled;

    int index;
    if (args < 1 || !GetCmdArgIntEx(1, index))
    {
        ReplyToCommand(client, "[CBNPC] Usage: sm_bmscem_indextoref <networked index>");
        return Plugin_Handled;
    }

    CClientEntity ent = CClientEntityManager.FromEntIndex(index);
    ReplyToCommand(client, "[CBNPC] index=%d ref=%d valid=%d",
        index, ent.GetRef(), ent.GetRef() != -1 && ent.IsValid());
    return Plugin_Handled;
}

public Action Command_RefToIndex(int client, int args)
{
    int clientRef;
    if (!ParseClientRef(client, args, clientRef))
        return Plugin_Handled;

    CClientEntity ent = CClientEntity(clientRef);
    ReplyToCommand(client, "[CBNPC] ref=%d entindex=%d handle_ref=%d",
        clientRef, ent.GetEntIndex(false), ent.GetHandleRef());
    return Plugin_Handled;
}

public Action Command_DumpClientEntities(int client, int args)
{
    if (!CheckClientManager(client))
        return Plugin_Handled;

    int count = CClientEntityManager.GetCount();
    int limit = count;
    if (args >= 1)
    {
        int requested;
        if (!GetCmdArgIntEx(1, requested) || requested < 0)
        {
            ReplyToCommand(client, "[CBNPC] Usage: sm_bmscem_dump [nonnegative limit]");
            return Plugin_Handled;
        }
        if (requested < limit)
            limit = requested;
    }

    ReplyToCommand(client, "[CBNPC] tracked=%d, dumping=%d", count, limit);

    for (int ordinal = 0; ordinal < limit; ordinal++)
    {
        CClientEntity ent = CClientEntityManager.GetByOrdinal(ordinal);
        if (ent.GetRef() == -1 || !ent.IsValid())
            continue;

        int index = ent.GetEntIndex(false);
        CClientEntity byIndex = CClientEntity(-1);
        if (index >= 0)
            byIndex = CClientEntityManager.FromEntIndex(index);

        Address address = ent.GetAddress();
        CClientEntity byAddress = CClientEntityManager.FromAddress(address);
        char classname[128];
        if (!ent.GetClassname(classname, sizeof(classname)))
            strcopy(classname, sizeof(classname), "<unknown>");

        ReplyToCommand(client,
            "[CBNPC] #%d ref=%d handle_ref=%d index_ref=%d address_ref=%d entindex=%d address=0x%08X classname=%s",
            ordinal, ent.GetRef(), ent.GetHandleRef(), byIndex.GetRef(),
            byAddress.GetRef(), index, view_as<int>(address), classname);
    }
    return Plugin_Handled;
}

bool ClassnameMatches(const char[] classname, const char[] pattern)
{
    int len = strlen(pattern);
    if (len == 0)
        return false;
    if (pattern[len - 1] == '*')
        return strncmp(classname, pattern, len - 1, false) == 0;
    return StrEqual(classname, pattern, false);
}

public Action Command_FindClientEntities(int client, int args)
{
    if (!CheckClientManager(client))
        return Plugin_Handled;

    if (args < 1)
    {
        ReplyToCommand(client, "[CBNPC] Usage: sm_bmscem_find <classname*> [server=1|cpp=0|effective]");
        return Plugin_Handled;
    }

    char pattern[128];
    GetCmdArg(1, pattern, sizeof(pattern));

    int mode = 2; // 2=effective (new CBaseNPC search), 1=replicated server, 0=client C++ name.
    if (args >= 2)
    {
        char modeArg[16];
        GetCmdArg(2, modeArg, sizeof(modeArg));
        if (StrEqual(modeArg, "0") || StrEqual(modeArg, "cpp", false) || StrEqual(modeArg, "cpp=0", false))
            mode = 0;
        else if (StrEqual(modeArg, "1") || StrEqual(modeArg, "server", false) || StrEqual(modeArg, "server=1", false))
            mode = 1;
        else if (!StrEqual(modeArg, "effective", false))
        {
            ReplyToCommand(client, "[CBNPC] Invalid search mode (expected 0, 1 or effective)");
            return Plugin_Handled;
        }
    }

    int matches = 0;
    if (mode == 2)
    {
        // Uses current effective classname: replicated server -> client tools -> fallback.
        int lastRef = -1;
        while (true)
        {
            CClientEntity found = CClientEntityManager.FindByClassname(lastRef, pattern);
            if (found.GetRef() == -1)
                break;
            lastRef = found.GetRef();
            char classname[128];
            if (!found.GetClassname(classname, sizeof(classname)))
                strcopy(classname, sizeof(classname), "<unknown>");
            ReplyToCommand(client, "[CBNPC] found ref=%d handle_ref=%d effective_classname=%s",
                found.GetRef(), found.GetHandleRef(), classname);
            matches++;
        }
    }
    else
    {
        // The CBaseNPC FindByClassname native only searches the effective name.
        // Explicit 0/1 modes use per-entity classname source diagnostics instead.
        int count = CClientEntityManager.GetCount();
        for (int ordinal = 0; ordinal < count; ordinal++)
        {
            CClientEntity ent = CClientEntityManager.GetByOrdinal(ordinal);
            if (ent.GetRef() == -1 || !ent.IsValid())
                continue;

            int index;
            char networkName[128], mapName[128], cppName[128], serverName[128], effectiveName[128];
            if (!ent.GetClassnameDiagnostics(index,
                networkName, sizeof(networkName), mapName, sizeof(mapName),
                cppName, sizeof(cppName), serverName, sizeof(serverName),
                effectiveName, sizeof(effectiveName)))
                continue;

            if (!ClassnameMatches(mode == 1 ? serverName : cppName, pattern))
                continue;

            ReplyToCommand(client,
                "[CBNPC] found ref=%d handle_ref=%d selected_classname=%s effective_classname=%s",
                ent.GetRef(), ent.GetHandleRef(), mode == 1 ? serverName : cppName,
                effectiveName);
            matches++;
        }
    }

    ReplyToCommand(client, "[CBNPC] matches=%d mode=%s pattern=%s",
        matches, mode == 2 ? "effective" : (mode == 1 ? "replicated_server" : "client_cpp"), pattern);
    return Plugin_Handled;
}

public Action Command_ClassInfo(int client, int args)
{
    int clientRef;
    if (!ParseClientRef(client, args, clientRef))
        return Plugin_Handled;

    CClientEntity ent = CClientEntity(clientRef);
    int index;
    char networkName[128], mapName[128], cppName[128], serverName[128], effectiveName[128];
    bool ok = ent.GetClassnameDiagnostics(index,
        networkName, sizeof(networkName), mapName, sizeof(mapName),
        cppName, sizeof(cppName), serverName, sizeof(serverName),
        effectiveName, sizeof(effectiveName));

    ReplyToCommand(client, "[CBNPC classinfo] ref=%d handle_ref=%d networkable=%d",
        clientRef, ent.GetHandleRef(), ent.IsNetworkable());
    if (ok)
    {
        ReplyToCommand(client, "[CBNPC classinfo] entindex=%d network=%s", index, networkName);
        ReplyToCommand(client, "[CBNPC classinfo] map=%s cpp=%s", mapName, cppName);
        ReplyToCommand(client, "[CBNPC classinfo] replicated_server=%s effective=%s", serverName, effectiveName);
    }
    else
        ReplyToCommand(client, "[CBNPC classinfo] Classname diagnostics unavailable");

    bool runtimeClass;
    int sidecarSize;
    char recvTable[128], physicalBase[128];
    if (ent.GetRuntimeDiagnostics(runtimeClass, sidecarSize,
        recvTable, sizeof(recvTable), physicalBase, sizeof(physicalBase)))
    {
        ReplyToCommand(client, "[CBNPC classinfo] runtime_class=%d sidecar_size=%d recvtable=%s physical_base=%s",
            runtimeClass, sidecarSize, recvTable, physicalBase);
    }
    return Plugin_Handled;
}
