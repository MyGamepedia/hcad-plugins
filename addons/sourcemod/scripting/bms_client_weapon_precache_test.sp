#include <sourcemod>
#include <sdktools>
#include <bms_client_entity_manager>
#include <dhooks>

#define TARGET_CLASSNAME "weapon_shotgun"
#define TEMPORARY_CLASSNAME "weapon_mp5"

public Plugin myinfo =
{
  name = "BMS Client Weapon Precache DHooks Test",
  author = "danii / OpenAI",
  description = "Tests pre/post DHookEntityClient hooks on C_BaseCombatWeapon::Precache",
  version = "0.1.0",
  url = ""
};

DHookSetup g_PrecacheHook;
ConVar g_RenameShotgun;
int g_RenamedServerEntity = -1;

public void OnPluginStart()
{
  GameData gameData = new GameData("bms_client_weapon_precache_test.games");
  if (gameData == null)
  {
    SetFailState("Could not load gamedata/bms_client_weapon_precache_test.games.txt");
  }

  g_PrecacheHook = DHookCreateFromConf(gameData, "C_BaseCombatWeapon::Precache");
  delete gameData;
  if (g_PrecacheHook == null)
  {
    SetFailState("Could not create C_BaseCombatWeapon::Precache hook setup");
  }

  g_RenameShotgun = CreateConVar(
    "cl_renameshotgun",
    "0",
    "Temporarily rename the server weapon_shotgun entity to weapon_mp5 during client Precache.",
    FCVAR_NONE,
    true,
    0.0,
    true,
    1.0);

  PrintToServer("[Shotgun Precache test] Loaded; create a new weapon_shotgun to install the hooks");
}

public void OnMapStart()
{
  g_RenamedServerEntity = -1;
}

public void OnEntityCreatedClient(int clientEntRef,
                                  const char[] classname,
                                  Address clientAddress)
{
  if (!StrEqual(classname, TARGET_CLASSNAME))
  {
    return;
  }

  int preHookId = DHookEntityClient(
    g_PrecacheHook,
    false,
    clientEntRef,
    INVALID_FUNCTION,
    Hook_BaseCombatWeaponPrecacheClientPre);
  if (preHookId == INVALID_HOOK_ID)
  {
    LogError("Failed to install Precache pre-hook for client entity %d", clientEntRef);
    return;
  }

  int postHookId = DHookEntityClient(
    g_PrecacheHook,
    true,
    clientEntRef,
    INVALID_FUNCTION,
    Hook_BaseCombatWeaponPrecacheClientPost);
  if (postHookId == INVALID_HOOK_ID)
  {
    DHookRemoveHookID(preHookId);
    LogError("Failed to install Precache post-hook for client entity %d", clientEntRef);
    return;
  }

  PrintToServer(
    "[Shotgun Precache test] Hooked client entity %d: pre=%d post=%d address=%d",
    clientEntRef,
    preHookId,
    postHookId,
    clientAddress);
}

public MRESReturn Hook_BaseCombatWeaponPrecacheClientPre(int _this)
{
  PrintToServer(
    "[Shotgun Precache test] PRE this=%d cl_renameshotgun=%d",
    _this,
    g_RenameShotgun.IntValue);

  if (!g_RenameShotgun.BoolValue)
  {
    return MRES_Ignored;
  }

  if (_this <= 0 || !IsValidEntity(_this))
  {
    LogError("Precache pre-hook received invalid server entity index %d", _this);
    return MRES_Ignored;
  }

  SetEntPropString(_this, Prop_Data, "m_iClassname", TEMPORARY_CLASSNAME);
  g_RenamedServerEntity = _this;

  PrintToServer(
    "[Shotgun Precache test] PRE renamed server entity %d to %s",
    _this,
    TEMPORARY_CLASSNAME);
  return MRES_Ignored;
}

public MRESReturn Hook_BaseCombatWeaponPrecacheClientPost(int _this)
{
  PrintToServer("[Shotgun Precache test] POST this=%d", _this);

  if (g_RenamedServerEntity != _this)
  {
    return MRES_Ignored;
  }

  g_RenamedServerEntity = -1;
  if (_this <= 0 || !IsValidEntity(_this))
  {
    LogError("Precache post-hook cannot restore invalid server entity index %d", _this);
    return MRES_Ignored;
  }

  SetEntPropString(_this, Prop_Data, "m_iClassname", TARGET_CLASSNAME);
  PrintToServer(
    "[Shotgun Precache test] POST restored server entity %d to %s",
    _this,
    TARGET_CLASSNAME);
  return MRES_Ignored;
}
