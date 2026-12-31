#include <sourcemod>
#include <bms_client_entity_manager>
#include <dhooks>

#define PLUGIN_VERSION "0.1.0"
#define PLAYER_LEGS_TARGETNAME "blackmesa_playerlegs"
#define PROP_DYNAMIC_OVERRIDE_CLASSNAME "prop_dynamic"

// C_BaseEntity inherits IClientRenderable as its second base on 32-bit BMS.
#define ICLIENTRENDERABLE_THIS_OFFSET 4

public Plugin myinfo =
{
  name = "BMS Player Legs Render Control",
  author = "danii / OpenAI",
  description = "Collects and filters DrawModel render flags for blackmesa_playerlegs",
  version = PLUGIN_VERSION,
  url = ""
};

DynamicHook g_DrawModelHook;
ArrayList g_ObservedRenderFlags;
ArrayList g_AllowedRenderFlags;
ArrayList g_HookedEntityRefs;
ArrayList g_HookIds;

ConVar g_PrintInfo;
ConVar g_RenderFlags;

public void OnPluginStart()
{
  GameData gameData = new GameData("bms_playerlegs.games");
  if (gameData == null)
  {
    SetFailState("Could not load gamedata/bms_playerlegs.games.txt");
  }

  g_DrawModelHook = DynamicHook.FromConf(gameData, "C_BaseAnimating::DrawModel");
  delete gameData;
  if (g_DrawModelHook == null)
  {
    SetFailState("Could not create the C_BaseAnimating::DrawModel hook from gamedata");
  }

  g_ObservedRenderFlags = new ArrayList();
  g_AllowedRenderFlags = new ArrayList();
  g_HookedEntityRefs = new ArrayList();
  g_HookIds = new ArrayList();

  g_PrintInfo = CreateConVar(
    "cl_playerlegs_printinfo",
    "0",
    "Set to 1 to print all unique C_BaseAnimating::DrawModel flags observed for player legs.",
    FCVAR_NONE,
    true,
    0.0,
    true,
    1.0);
  g_RenderFlags = CreateConVar(
    "cl_playerlegs_renderflags",
    "",
    "Comma-separated DrawModel flags for which the original player-legs method may execute.");

  g_PrintInfo.AddChangeHook(OnPrintInfoChanged);
  g_RenderFlags.AddChangeHook(OnRenderFlagsChanged);
  RebuildAllowedRenderFlags();

  DHookAddEntityListenerClient(ListenType_Created, OnClientEntityCreated);
  DHookAddEntityListenerClient(ListenType_Deleted, OnClientEntityDeleted);

  // Also support loading the plugin after the player-legs entity already exists.
  int count = GetEntityCountClient();
  for (int ordinal = 0; ordinal < count; ordinal++)
  {
    int clientEntRef = GetEntityRefByOrdinalClient(ordinal);
    char classname[64];
    if (GetEntityClassnameClient(clientEntRef, classname, sizeof(classname)) &&
        StrEqual(classname, PROP_DYNAMIC_OVERRIDE_CLASSNAME))
    {
      QueuePropDynamicOverride(clientEntRef);
    }
  }
}

public void OnPluginEnd()
{
  DHookRemoveEntityListenerClient(ListenType_Created, OnClientEntityCreated);
  DHookRemoveEntityListenerClient(ListenType_Deleted, OnClientEntityDeleted);
  RemoveAllPlayerLegsHooks();
}

public void OnMapStart()
{
  if (g_ObservedRenderFlags != null)
  {
    g_ObservedRenderFlags.Clear();
  }
}

public void OnMapEnd()
{
  RemoveAllPlayerLegsHooks();
}

public void OnClientEntityCreated(int clientEntRef, const char[] classname)
{
  if (StrEqual(classname, PROP_DYNAMIC_OVERRIDE_CLASSNAME))
  {
    QueuePropDynamicOverride(clientEntRef);
  }
}

public void OnClientEntityDeleted(int clientEntRef)
{
  int stableRef = MakeStableClientRef(clientEntRef);
  int hookIndex = g_HookedEntityRefs.FindValue(stableRef);
  if (hookIndex != -1)
  {
    RemovePlayerLegsHook(hookIndex);
  }
}

void QueuePropDynamicOverride(int clientEntRef)
{
  int stableRef = MakeStableClientRef(clientEntRef);
  if (stableRef != -1)
  {
    RequestFrame(Hook_PropDynamicOverride_OnCreated, stableRef);
  }
}

int MakeStableClientRef(int clientEntRef)
{
  int entIndex = EntRefToEntIndexClient(clientEntRef, false);
  if (entIndex >= 0)
  {
    return EntIndexToEntRefClient(entIndex);
  }

  return IsValidEntityClient(clientEntRef) ? clientEntRef : -1;
}

public void Hook_PropDynamicOverride_OnCreated(any data)
{
  int clientEntRef = data;
  if (!IsValidEntityClient(clientEntRef))
  {
    return;
  }

  int entIndex = EntRefToEntIndexClient(clientEntRef, false);
  if (entIndex <= 0 || !IsValidEntity(entIndex))
  {
    return;
  }

  char szBuffer[128];
  GetEntPropString(entIndex, Prop_Data, "m_iName", szBuffer, sizeof(szBuffer));
  if (!StrEqual(szBuffer, PLAYER_LEGS_TARGETNAME) ||
      g_HookedEntityRefs.FindValue(clientEntRef) != -1)
  {
    return;
  }

  Address renderableAddress = GetEntityAddressClient(clientEntRef) +
                              view_as<Address>(ICLIENTRENDERABLE_THIS_OFFSET);
  int hookId = g_DrawModelHook.HookRaw(
    Hook_Pre,
    renderableAddress,
    Hook_PlayerLegsDrawModel);
  if (hookId == INVALID_HOOK_ID)
  {
    LogError("Failed to hook C_BaseAnimating::DrawModel for client ref %d", clientEntRef);
    return;
  }

  g_HookedEntityRefs.Push(clientEntRef);
  g_HookIds.Push(hookId);
}

public MRESReturn Hook_PlayerLegsDrawModel(DHookReturn hReturn, DHookParam hParams)
{
  int flags = hParams.Get(1);
  if (g_ObservedRenderFlags.FindValue(flags) == -1)
  {
    g_ObservedRenderFlags.Push(flags);
  }

  if (g_AllowedRenderFlags.FindValue(flags) != -1)
  {
    return MRES_Ignored;
  }

  hReturn.Value = 0;
  return MRES_Supercede;
}

public void OnPrintInfoChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
  if (convar.IntValue == 0)
  {
    return;
  }

  PrintToServer("[PlayerLegs] Unique DrawModel flags: %d", g_ObservedRenderFlags.Length);
  for (int index = 0; index < g_ObservedRenderFlags.Length; index++)
  {
    int flags = g_ObservedRenderFlags.Get(index);
    PrintToServer("[PlayerLegs] [%d] %d (0x%08X)", index, flags, flags);
  }
  convar.SetInt(0);
}

public void OnRenderFlagsChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
  RebuildAllowedRenderFlags();
}

void RebuildAllowedRenderFlags()
{
  g_AllowedRenderFlags.Clear();

  char rawValue[1024];
  g_RenderFlags.GetString(rawValue, sizeof(rawValue));
  TrimString(rawValue);
  if (rawValue[0] == '\0')
  {
    return;
  }

  char values[64][24];
  int valueCount = ExplodeString(
    rawValue,
    ",",
    values,
    sizeof(values),
    sizeof(values[]));

  for (int index = 0; index < valueCount; index++)
  {
    TrimString(values[index]);
    int flags;
    int consumed = StringToIntEx(values[index], flags, 0);
    if (consumed <= 0 || consumed != strlen(values[index]))
    {
      LogError("Ignoring invalid cl_playerlegs_renderflags value: \"%s\"", values[index]);
      continue;
    }

    if (g_AllowedRenderFlags.FindValue(flags) == -1)
    {
      g_AllowedRenderFlags.Push(flags);
    }
  }
}

void RemovePlayerLegsHook(int hookIndex)
{
  int hookId = g_HookIds.Get(hookIndex);
  if (hookId != INVALID_HOOK_ID)
  {
    DynamicHook.RemoveHook(hookId);
  }

  g_HookIds.Erase(hookIndex);
  g_HookedEntityRefs.Erase(hookIndex);
}

void RemoveAllPlayerLegsHooks()
{
  if (g_HookIds == null || g_HookedEntityRefs == null)
  {
    return;
  }

  for (int index = g_HookIds.Length - 1; index >= 0; index--)
  {
    RemovePlayerLegsHook(index);
  }
}
