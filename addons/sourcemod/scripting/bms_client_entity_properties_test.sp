#include <sourcemod>
#include <bms_client_entity_manager>

public Plugin myinfo =
{
  name = "BMS client entity properties test",
  author = "danii / OpenAI",
  description = "Tests client datamap and RecvTable property natives",
  version = "0.1.0",
  url = ""
};

public void OnPluginStart()
{
  RegConsoleCmd("sm_bmscem_props", Command_Properties,
                "sm_bmscem_props <clientEntRef> - read common client fields");
  RegConsoleCmd("sm_bmscem_props_roundtrip", Command_PropertiesRoundTrip,
                "sm_bmscem_props_roundtrip <clientEntRef> - write the current values back");
  RegConsoleCmd("sm_bmscem_removeclient", Command_RemoveClientEntity,
                "sm_bmscem_removeclient <clientEntRef> - test RemoveEntityClient");
}

bool ReadClientRefArgument(int client, int args, int &clientRef)
{
  if (args < 1 || !GetCmdArgIntEx(1, clientRef))
  {
    ReplyToCommand(client, "[BMSCEM props] A signed 32-bit clientEntRef is required");
    return false;
  }

  if (!IsValidEntityClient(clientRef))
  {
    ReplyToCommand(client, "[BMSCEM props] Invalid clientEntRef %d (0x%08X)",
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

  char classname[128];
  char netclass[128];
  GetEntityClassnameClient(clientRef, classname, sizeof(classname));
  bool hasNetclass = GetEntityNetClassClient(clientRef, netclass, sizeof(netclass));

  ReplyToCommand(client,
    "[BMSCEM props] ref=%d classname=%s networkable=%d netclass=%s",
    clientRef, classname, IsEntNetworkableClient(clientRef),
    hasNetclass ? netclass : "<none>");

  if (HasEntPropClient(clientRef, Prop_Data, "m_vecAbsOrigin"))
  {
    float origin[3];
    GetEntPropVectorClient(clientRef, Prop_Data, "m_vecAbsOrigin", origin);
    ReplyToCommand(client, "[BMSCEM props] Data.m_vecAbsOrigin = %.3f %.3f %.3f",
                   origin[0], origin[1], origin[2]);
  }

  if (HasEntPropClient(clientRef, Prop_Data, "m_fFlags"))
  {
    ReplyToCommand(client, "[BMSCEM props] Data.m_fFlags = %d",
                   GetEntPropClient(clientRef, Prop_Data, "m_fFlags"));
  }

  if (HasEntPropClient(clientRef, Prop_Data, "m_ModelName"))
  {
    char modelName[PLATFORM_MAX_PATH];
    GetEntPropStringClient(clientRef, Prop_Data, "m_ModelName",
                           modelName, sizeof(modelName));
    ReplyToCommand(client, "[BMSCEM props] Data.m_ModelName = %s", modelName);
  }

  if (HasEntPropClient(clientRef, Prop_Send, "m_vecOrigin"))
  {
    float networkOrigin[3];
    GetEntPropVectorClient(clientRef, Prop_Send, "m_vecOrigin", networkOrigin);
    ReplyToCommand(client, "[BMSCEM props] Recv.m_vecOrigin = %.3f %.3f %.3f (offset %d)",
                   networkOrigin[0], networkOrigin[1], networkOrigin[2],
                   GetEntSendPropOffsClient(clientRef, "m_vecOrigin", true));
  }

  if (HasEntPropClient(clientRef, Prop_Send, "m_nModelIndex"))
  {
    int offset = GetEntSendPropOffsClient(clientRef, "m_nModelIndex", true);
    int namedValue = GetEntPropClient(clientRef, Prop_Send, "m_nModelIndex");
    int rawValue = offset > 0 ? GetEntDataClient(clientRef, offset) : -1;
    ReplyToCommand(client,
      "[BMSCEM props] Recv.m_nModelIndex = %d (offset %d, raw %d)",
      namedValue, offset, rawValue);
  }

  if (HasEntPropClient(clientRef, Prop_Send, "m_hOwnerEntity"))
  {
    ReplyToCommand(client, "[BMSCEM props] Recv.m_hOwnerEntity = %d",
                   GetEntPropEntClient(clientRef, Prop_Send, "m_hOwnerEntity"));
  }

  return Plugin_Handled;
}

public Action Command_PropertiesRoundTrip(int client, int args)
{
  int clientRef;
  if (!ReadClientRefArgument(client, args, clientRef))
    return Plugin_Handled;

  int checks;

  if (HasEntPropClient(clientRef, Prop_Data, "m_fFlags"))
  {
    int value = GetEntPropClient(clientRef, Prop_Data, "m_fFlags");
    SetEntPropClient(clientRef, Prop_Data, "m_fFlags", value);
    checks++;
  }

  if (HasEntPropClient(clientRef, Prop_Data, "m_vecAbsOrigin"))
  {
    float value[3];
    GetEntPropVectorClient(clientRef, Prop_Data, "m_vecAbsOrigin", value);
    SetEntPropVectorClient(clientRef, Prop_Data, "m_vecAbsOrigin", value);
    checks++;
  }

  if (HasEntPropClient(clientRef, Prop_Data, "m_ModelName"))
  {
    char value[PLATFORM_MAX_PATH];
    GetEntPropStringClient(clientRef, Prop_Data, "m_ModelName", value, sizeof(value));
    SetEntPropStringClient(clientRef, Prop_Data, "m_ModelName", value);
    checks++;
  }

  if (HasEntPropClient(clientRef, Prop_Send, "m_nModelIndex"))
  {
    int value = GetEntPropClient(clientRef, Prop_Send, "m_nModelIndex");
    SetEntPropClient(clientRef, Prop_Send, "m_nModelIndex", value);
    checks++;
  }

  if (HasEntPropClient(clientRef, Prop_Send, "m_vecOrigin"))
  {
    float value[3];
    GetEntPropVectorClient(clientRef, Prop_Send, "m_vecOrigin", value);
    SetEntPropVectorClient(clientRef, Prop_Send, "m_vecOrigin", value);
    checks++;
  }

  if (HasEntPropClient(clientRef, Prop_Send, "m_hOwnerEntity"))
  {
    int value = GetEntPropEntClient(clientRef, Prop_Send, "m_hOwnerEntity");
    SetEntPropEntClient(clientRef, Prop_Send, "m_hOwnerEntity", value);

    int offset = GetEntSendPropOffsClient(clientRef, "m_hOwnerEntity", true);
    if (offset > 0)
    {
      StoreEntityToHandleAddressClient(
        GetEntityAddressClient(clientRef) + view_as<Address>(offset), value);
    }
    checks++;
  }

  ReplyToCommand(client,
    "[BMSCEM props] Completed %d same-value write checks for ref %d",
    checks, clientRef);
  return Plugin_Handled;
}

public Action Command_RemoveClientEntity(int client, int args)
{
  int clientRef;
  if (!ReadClientRefArgument(client, args, clientRef))
    return Plugin_Handled;

  ReplyToCommand(client,
    "[BMSCEM props] Calling RemoveEntityClient for ref %d (networkable=%d)",
    clientRef, IsEntNetworkableClient(clientRef));
  RemoveEntityClient(clientRef);
  return Plugin_Handled;
}
