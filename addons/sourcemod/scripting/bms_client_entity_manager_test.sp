#include <sourcemod>
#include <bms_client_entity_manager>
#include <dhooks>

public Plugin myinfo =
{
  name = "BMS Client Entity Manager test",
  author = "danii / OpenAI",
  description = "Tests BMS client entities and DHooks client listeners",
  version = "0.2.0",
  url = ""
};

public void OnPluginStart()
{
  RegConsoleCmd("sm_bmscem_dump", Command_DumpClientEntities,
                "sm_bmscem_dump [limit] - dump tracked client entities");
  RegConsoleCmd("sm_bmscem_find", Command_FindClientEntities,
                "sm_bmscem_find <classname> [server=1|cpp=0]");
  RegConsoleCmd("sm_bmscem_indextoref", Command_IndexToRef,
                "sm_bmscem_indextoref <networked index>");
  RegConsoleCmd("sm_bmscem_reftoindex", Command_RefToIndex,
                "sm_bmscem_reftoindex <client entref>");
  RegConsoleCmd("sm_bmscem_entfromhandleaddress", Command_EntityFromHandleAddress,
                "sm_bmscem_entfromhandleaddress <handle address> OR <holder ref> <handle offset>");

	DHookAddEntityListenerClient(ListenType_Created, OnDHookEntityCreatedClient);
	DHookAddEntityListenerClient(ListenType_Deleted, OnDHookEntityDeletedClient);
  PrintToServer("[BMSCEM test] loaded; %d client entities are already tracked",
                GetEntityCountClient());
}

public void OnPluginEnd()
{
	DHookRemoveEntityListenerClient(ListenType_Created, OnDHookEntityCreatedClient);
	DHookRemoveEntityListenerClient(ListenType_Deleted, OnDHookEntityDeletedClient);
}

public void OnDHookEntityCreatedClient(int clientEntRef, const char[] classname)
{
	PrintToServer("[BMSCEM DHooks listener] created ref=%d classname=%s",
	              clientEntRef, classname);
}

public void OnDHookEntityDeletedClient(int clientEntRef)
{
	PrintToServer("[BMSCEM DHooks listener] deleted ref=%d", clientEntRef);
}

bool ParseAddress(const char[] text, Address &address)
{
  int parts[2];
  if (StringToInt64(text, parts, 0) != strlen(text))
    return false;

  int64 low = parts[0];
  if (low < 0)
    low += 4294967296;

  int64 value = view_as<int64>(parts[1]) * 4294967296 + low;
  if (value <= 0)
    return false;

  address = value;
  return true;
}

public Action Command_EntityFromHandleAddress(int client, int args)
{
  Address handleAddress;

  if (args == 1)
  {
    char argument[32];
    GetCmdArg(1, argument, sizeof(argument));
    if (!ParseAddress(argument, handleAddress))
    {
      ReplyToCommand(client, "[BMSCEM] Invalid decimal or hexadecimal handle address");
      return Plugin_Handled;
    }
  }
  else if (args == 2)
  {
    int holderRef;
    int handleOffset;
    if (!GetCmdArgIntEx(1, holderRef) || !GetCmdArgIntEx(2, handleOffset) ||
        handleOffset < 0)
    {
      ReplyToCommand(client,
        "[BMSCEM] Usage: sm_bmscem_entfromhandleaddress <holder clientEntRef> <handle offset>");
      return Plugin_Handled;
    }

    if (!IsValidEntityClient(holderRef))
    {
      ReplyToCommand(client, "[BMSCEM] Holder ref %d is invalid", holderRef);
      return Plugin_Handled;
    }

    handleAddress = GetEntityAddressClient(holderRef) + view_as<Address>(handleOffset);
  }
  else
  {
    ReplyToCommand(client,
      "[BMSCEM] Usage: sm_bmscem_entfromhandleaddress <handle address>");
    ReplyToCommand(client,
      "[BMSCEM]    or: sm_bmscem_entfromhandleaddress <holder clientEntRef> <handle offset>");
    return Plugin_Handled;
  }

  int targetRef = LoadEntityFromHandleAddressClient(handleAddress);

  char handleAddressText[32];
  Int64ToStringEx(handleAddress, handleAddressText, sizeof(handleAddressText));
  if (targetRef == -1)
  {
    ReplyToCommand(client,
      "[BMSCEM] handle_address=%s does not contain a valid tracked client entity handle",
      handleAddressText);
    return Plugin_Handled;
  }

  char classname[128];
  if (!GetEntityClassnameClient(targetRef, classname, sizeof(classname)))
    strcopy(classname, sizeof(classname), "<unknown>");

  Address targetAddress = GetEntityAddressClient(targetRef);
  char targetAddressText[32];
  Int64ToStringEx(targetAddress, targetAddressText, sizeof(targetAddressText));

  ReplyToCommand(client,
    "[BMSCEM] handle_address=%s -> ref=%d (0x%08X) entindex=%d address=%s classname=%s",
    handleAddressText, targetRef, targetRef,
    EntRefToEntIndexClient(targetRef, false), targetAddressText, classname);
  return Plugin_Handled;
}

public Action Command_IndexToRef(int client, int args)
{
  int entityIndex;
  if (args < 1 || !GetCmdArgIntEx(1, entityIndex))
  {
    ReplyToCommand(client, "[BMSCEM] Usage: sm_bmscem_indextoref <networked index>");
    return Plugin_Handled;
  }

  ReplyToCommand(client, "[BMSCEM] index=%d ref=%d",
                 entityIndex, EntIndexToEntRefClient(entityIndex));
  return Plugin_Handled;
}

public Action Command_RefToIndex(int client, int args)
{
  int clientRef;
  if (args < 1 || !GetCmdArgIntEx(1, clientRef))
  {
    ReplyToCommand(client, "[BMSCEM] Invalid 32-bit integer client entref");
    return Plugin_Handled;
  }

  ReplyToCommand(client, "[BMSCEM] ref=%d index=%d",
                 clientRef, EntRefToEntIndexClient(clientRef, false));
  return Plugin_Handled;
}

public Action Command_DumpClientEntities(int client, int args)
{
  int count = GetEntityCountClient();
  int limit = count;

  if (args >= 1)
  {
    char argument[16];
    GetCmdArg(1, argument, sizeof(argument));
    limit = StringToInt(argument);
    if (limit < 0)
      limit = 0;
    if (limit > count)
      limit = count;
  }

  ReplyToCommand(client, "[BMSCEM] tracked=%d, dumping=%d", count, limit);

  for (int ordinal = 0; ordinal < limit; ordinal++)
  {
    int clientRef = GetEntityRefByOrdinalClient(ordinal);
    int entIndex = EntRefToEntIndexClient(clientRef, false);
    int properRef = entIndex >= 0 ? EntIndexToEntRefClient(entIndex) : clientRef;
    Address address = GetEntityAddressClient(clientRef);
    int addressRef = GetEntityRefFromAddressClient(address);

    char classname[128];
    char addressText[32];
    GetEntityClassnameClient(clientRef, classname, sizeof(classname));
    Int64ToStringEx(address, addressText, sizeof(addressText));

    ReplyToCommand(client,
      "[BMSCEM] #%d ref=%d proper_ref=%d address_ref=%d entindex=%d address=%s classname=%s",
      ordinal, clientRef, properRef, addressRef, entIndex, addressText, classname);
  }

  return Plugin_Handled;
}

public Action Command_FindClientEntities(int client, int args)
{
  if (args < 1)
  {
    ReplyToCommand(client,
      "[BMSCEM] Usage: sm_bmscem_find <classname> [server=1|cpp=0]");
    return Plugin_Handled;
  }

  char searchName[128];
  GetCmdArg(1, searchName, sizeof(searchName));

  bool searchServerClassname = true;
  if (args >= 2)
  {
    char mode[8];
    GetCmdArg(2, mode, sizeof(mode));
    searchServerClassname = StringToInt(mode) != 0;
  }

  bool effectiveSearchServerClassname =
    searchServerClassname && MaxClients < 2;

  int matches = 0;
  int clientRef = -1;
  while ((clientRef = FindEntityByClassnameClient(
            clientRef, searchName, searchServerClassname)) != -1)
  {
    char effectiveClassname[128];
    GetEntityClassnameClient(clientRef, effectiveClassname, sizeof(effectiveClassname));
    ReplyToCommand(client,
      "[BMSCEM] found ref=%d (0x%08X) effective_classname=%s",
      clientRef, clientRef, effectiveClassname);
    matches++;
  }

  ReplyToCommand(client,
    "[BMSCEM] matches=%d requested_mode=%s effective_mode=%s maxclients=%d pattern=%s",
    matches,
    searchServerClassname ? "server" : "cpp",
    effectiveSearchServerClassname ? "server" : "cpp",
    MaxClients,
    searchName);
  return Plugin_Handled;
}

public void OnEntityCreatedClient(int clientEntRef,
                                  const char[] classname,
                                  Address clientAddress)
{
  int entIndex = EntRefToEntIndexClient(clientEntRef, false);
  int properRef = entIndex >= 0 ? EntIndexToEntRefClient(entIndex) : clientEntRef;
  int addressRef = GetEntityRefFromAddressClient(clientAddress);
  char addressText[32];
  Int64ToStringEx(clientAddress, addressText, sizeof(addressText));
  PrintToServer("[BMSCEM created] ref=%d proper_ref=%d address_ref=%d entindex=%d address=%s classname=%s",
                clientEntRef, properRef, addressRef, entIndex, addressText, classname);
}

public void OnEntityDestroyedClient(int clientEntRef)
{
  bool valid = IsValidEntityClient(clientEntRef);
  Address address = GetEntityAddressClient(clientEntRef);
  int addressRef = GetEntityRefFromAddressClient(address);
  char addressText[32];
  Int64ToStringEx(address, addressText, sizeof(addressText));

  PrintToServer("[BMSCEM destroyed] ref=%d address_ref=%d valid=%d address=%s",
                clientEntRef, addressRef, valid, addressText);
}
