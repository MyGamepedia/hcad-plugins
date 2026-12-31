#include <sourcemod>

ConVar sv_game_hd;

public Plugin myinfo =
{
    name        = "[HCAD] HD Pack Manager",
    author      = "MyGamepedia",
    description = "HD Pack manager for the QTUI.",
    version     = "1.0",
    url         = ""
};

#define GAME_HD_FILE    "game_hd.txt"
#define GAME_HD_CONTENT "If this file exists on disk HD content will be loaded."

public void OnPluginStart()
{
    sv_game_hd = CreateConVar("sv_hcad_game_hd", "0",
        "Tracks game_hd.txt state for the new UI.",
        0, true, 0.0, true, 1.0);

    UpdateHDState();

    RegAdminCmd("sv_hcad_gamehd_remove", Command_RemoveHD, ADMFLAG_ROOT,
        "Removes game_hd.txt from the game directory");

    RegAdminCmd("sv_hcad_gamehd_create", Command_CreateHD, ADMFLAG_ROOT,
        "Creates game_hd.txt in the game directory if it does not exist");
}

public void OnMapStart()
{
    // Refresh the value in case game_hd.txt was added or removed
    // while the server was restarting/changing maps.
    UpdateHDState();
}

void UpdateHDState()
{
    // A relative path is resolved from the game's root directory,
    // where gameinfo.txt is located.
    sv_game_hd.BoolValue = FileExists(GAME_HD_FILE);
}


public Action Command_CreateHD(int client, int args)
{
    if (FileExists(GAME_HD_FILE))
    {
        sv_game_hd.BoolValue = true;
        ReplyToClient(client, "[HCAD GAMEHD] game_hd.txt already exists.");
        return Plugin_Handled;
    }

    File file = OpenFile(GAME_HD_FILE, "w");
    if (file == null)
    {
        UpdateHDState();
        ReplyToClient(client, "[HCAD GAMEHD] game_hd.txt could NOT be created (check permissions).");
        return Plugin_Handled;
    }

    bool written = file.WriteLine(GAME_HD_CONTENT);
    delete file;

    if (!written)
    {
        // Do not leave an empty or incomplete marker file behind.
        if (FileExists(GAME_HD_FILE))
            DeleteFile(GAME_HD_FILE);

        UpdateHDState();
        ReplyToClient(client, "[HCAD GAMEHD] game_hd.txt was created, but its content could NOT be written.");
        return Plugin_Handled;
    }

    UpdateHDState();

    if (sv_game_hd.BoolValue)
        ReplyToClient(client, "[HCAD GAMEHD] game_hd.txt was successfully created.");
    else
        ReplyToClient(client, "[HCAD GAMEHD] game_hd.txt was written, but could not be found afterwards.");

    return Plugin_Handled;
}

public Action Command_RemoveHD(int client, int args)
{
    if (!FileExists(GAME_HD_FILE))
    {
        sv_game_hd.BoolValue = false;
        ReplyToClient(client, "[HCAD GAMEHD] game_hd.txt was not found.");
        return Plugin_Handled;
    }

    if (DeleteFile(GAME_HD_FILE))
    {
        sv_game_hd.BoolValue = false;
        ReplyToClient(client, "[HCAD GAMEHD] game_hd.txt was successfully deleted.");
    }
    else
    {
        // Keep the ConVar synchronized with the actual file state.
        UpdateHDState();
        ReplyToClient(client, "[HCAD GAMEHD] game_hd.txt was found but could NOT be deleted (check permissions).");
    }

    return Plugin_Handled;
}

stock void ReplyToClient(int client, const char[] message)
{
    if (client == 0)
        PrintToServer(message);
    else
        PrintToChat(client, message);
}
