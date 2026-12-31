#include <sourcemod>
#include <webmplayer>

public Plugin myinfo =
{
  name = "WebM Player API test",
  author = "danii / OpenAI",
  description = "Small native/forward smoke test",
  version = "0.3.0",
  url = ""
};

public void OnPluginStart()
{
  RegServerCmd("sm_testwebm", Command_TestWebm,
               "sm_testwebm <game-relative.webm> [speed] [blocking] [can_be_skipped]");
  RegServerCmd("sm_pausewebm", Command_PauseWebm);
  RegServerCmd("sm_unpausewebm", Command_UnpauseWebm);
}

public void OnSourceModEngineReady()
{
	PlayWebmVideo("media/intro.webm", 1.0, 1.0, 0.0, 0.0, 1, 1.0, 1, 1);
}

public Action Command_TestWebm(int args)
{
  if (args < 1)
  {
    ReplyToCommand(0, "Usage: sm_testwebm <game-relative.webm> [speed] " ...
                      "[blocking] [can_be_skipped]");
    return Plugin_Handled;
  }

  char path[PLATFORM_MAX_PATH];
  GetCmdArg(1, path, sizeof(path));
  float speed = 1.0;
  bool blocking = false;
  bool canBeSkipped = false;
  if (args >= 2)
  {
    char value[32];
    GetCmdArg(2, value, sizeof(value));
    speed = StringToFloat(value);
  }
  if (args >= 3)
  {
    char value[8];
    GetCmdArg(3, value, sizeof(value));
    blocking = StringToInt(value) != 0;
  }
  if (args >= 4)
  {
    char value[8];
    GetCmdArg(4, value, sizeof(value));
    canBeSkipped = StringToInt(value) != 0;
  }
  PlayWebmVideo(path, 1.0, 1.0, 0.0, 0.0, true, speed,
                blocking, canBeSkipped);
  return Plugin_Handled;
}

public Action Command_PauseWebm(int args)
{
  ReplyToCommand(0, PauseCurrentWebmVideo() ? "WebM paused" : "Nothing to pause");
  return Plugin_Handled;
}

public Action Command_UnpauseWebm(int args)
{
  ReplyToCommand(0, UnpauseCurrentWebmVideo() ? "WebM resumed" : "Nothing to resume");
  return Plugin_Handled;
}

public void OnWebmVideoStart(const char[] path)
{
  PrintToServer("[webmplayer-test] started: %s", path);
}

public void OnWebmVideoEnd(const char[] path, bool bInterrupted)
{
  PrintToServer("[webmplayer-test] ended: %s interrupted=%d", path, bInterrupted);
}
