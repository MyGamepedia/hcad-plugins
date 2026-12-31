#include <sourcemod>
#include <dhooks>

#define PLUGIN_VERSION "1.0.0"
#define WEB_CLASSNAME "prop_web_burnable"

// DrawModel flags used by Black Mesa's client renderer.
#define BMS_STUDIO_NEWLIGHT_SHADOW       0x08000000
#define STUDIO_SKIP_FLEXES               0x00000400
#define STUDIO_SHADOWDEPTHTEXTURE        0x40000000
#define STUDIO_TRANSPARENCY              0x80000000

#define WEB_ALPHA_SHADOW_MASK \
  (STUDIO_SHADOWDEPTHTEXTURE | STUDIO_TRANSPARENCY | STUDIO_SKIP_FLEXES)

public Plugin myinfo =
{
  name = "BMS prop_web_burnable no shadows",
  author = "danii / OpenAI",
  description = "Prevents newly created prop_web_burnable client entities from drawing shadows",
  version = PLUGIN_VERSION,
  url = ""
};

DynamicHook g_DrawModelHook;

public void OnPluginStart()
{
  GameData gameData = new GameData("xenbase.games");
  if (gameData == null)
  {
    SetFailState(
      "Could not load gamedata/xenbase.games.txt");
  }

  g_DrawModelHook = DynamicHook.FromConf(gameData, "C_BaseAnimating::DrawModel");
  delete gameData;

  if (g_DrawModelHook == null)
  {
    SetFailState("Could not create C_BaseAnimating::DrawModel hook from gamedata");
  }

  DHookAddEntityListenerClient(ListenType_Created, OnClientEntityCreated);

  // Deliberately do not enumerate existing entities: this plugin only affects
  // prop_web_burnable objects created after the listener was registered.
}

public void OnPluginEnd()
{
  DHookRemoveEntityListenerClient(ListenType_Created, OnClientEntityCreated);
}

public void OnClientEntityCreated(int clientEntRef, const char[] classname)
{
  if (!StrEqual(classname, WEB_CLASSNAME))
  {
    return;
  }

  int hookId = g_DrawModelHook.HookEntityClient(
    Hook_Pre,
    clientEntRef,
    Hook_WebDrawModelPre);

  if (hookId == INVALID_HOOK_ID)
  {
    LogError(
      "Failed to hook C_BaseAnimating::DrawModel for %s (client ref %d)",
      WEB_CLASSNAME,
      clientEntRef);
  }
}

public MRESReturn Hook_WebDrawModelPre(DHookReturn hReturn, DHookParam hParams)
{
  int flags = hParams.Get(1);

  bool isNewLightShadow = (flags & BMS_STUDIO_NEWLIGHT_SHADOW) != 0;
  bool isAlphaShadow = (flags & WEB_ALPHA_SHADOW_MASK) == WEB_ALPHA_SHADOW_MASK;

  if (!isNewLightShadow && !isAlphaShadow)
  {
    return MRES_Ignored;
  }

  // Cancel the complete shadow pass. Clearing a shadow flag and calling the
  // original could turn it into an ordinary draw into the wrong render target.
  hReturn.Value = 0;
  return MRES_Supercede;
}
