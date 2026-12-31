#pragma semicolon 1
#pragma newdecls required
#include <sourcemod>
#include <xenbase_achievements>

public Plugin myinfo =
{
    name = "test_achiv",
    author = "Xenbase",
    description = "Test commands for the Xenbase achievement manager",
    version = "3.1"
};

public void OnPluginStart()
{
    if (IsDedicatedServer())
        return;

    // Only the local console may modify this client's test profile.
    RegServerCmd("givecooltoy", GiveCoolToy, "", FCVAR_CLIENTDLL);
    RegServerCmd("givetaco_t0a0a", GiveTacoT0a0a, "", FCVAR_CLIENTDLL);
    RegServerCmd("givetaco_t0a2a1", GiveTacoT0a2a1, "", FCVAR_CLIENTDLL);
    RegServerCmd("incunit731", ChangeUnit731, "", FCVAR_CLIENTDLL);
    RegServerCmd("decunit731", ChangeUnit731, "", FCVAR_CLIENTDLL);
}

Action Report(const char[] name, bool success)
{
    if (!XbAchievementManager_CanEarnAchievements())
    {
        PrintToServer("[test_achiv] Blocked. Cheats seen=%d, commentary=%d. Manager must observe OnMapInitClient.",
            XbAchievementManager_HadCheatsOn(), XbAchievementManager_IsInCommentaryMode());
    }
    else if (!XbAchievementManager_IsValidAchievement(name))
    {
        PrintToServer("[test_achiv] Missing or invalid achievement: %s", name);
    }
    else
    {
        PrintToServer("[test_achiv] %s: %d / %d, unlocked=%d, operation succeeded=%d",
            name, XbAchievementManager_GetAchievementCount(name), XbAchievementManager_GetAchievementGoal(name),
            XbAchievementManager_IsAchievementUnlocked(name), success);
    }
    return Plugin_Handled;
}

public Action GiveCoolToy(int args)
{
    return Report("CoolToy", XbAchievementManager_GiveAchievement("CoolToy"));
}

public Action GiveTacoT0a0a(int args)
{
    return Report("TacoTaco", XbAchievementManager_SetAchievementBool("TacoTaco", "goal_special_taco_hc_t0a0a", true));
}

public Action GiveTacoT0a2a1(int args)
{
    return Report("TacoTaco", XbAchievementManager_SetAchievementBool("TacoTaco", "goal_special_taco_hc_t0a2a1", true));
}

public Action ChangeUnit731(int args)
{
    char command[32];
    GetCmdArg(0, command, sizeof(command));
    bool ok;
    if (StrEqual(command, "incunit731", false))
        ok = XbAchievementManager_IncrementAchievement("Unit731");
    else
        ok = XbAchievementManager_DecrementAchievement("Unit731");
    return Report("Unit731", ok);
}

public void XbAchievementManager_OnAchievementUnlocked(const char[] name)
{
    PrintToServer("[test_achiv] Unlocked %s", name);
}

public void XbAchievementManager_OnAchievementProgress(const char[] name, int count, int goal)
{
    PrintToServer("[test_achiv] Progress %s: %d / %d", name, count, goal);
}
