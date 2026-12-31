#pragma semicolon 1  
#pragma newdecls required  
  
#include <sourcemod>  
  
public Plugin myinfo =  
{  
    name        = "[HCAD] Files Browser Helper",  
    author      = "MyGamepedia (actually Devin AI)",  
    description = "Allows Qt UI to read all files from given folder.",  
    version     = "1.0.0",  
    url         = ""  
};  
  
ConVar g_cvFile;  
ConVar g_cvIndex;  
ConVar g_cvMaxFile;  
ConVar g_cvReadFolder;  
  
ArrayList g_Files;  
  
// -----------------------------------------------------------------------  
// Plugin start  
// -----------------------------------------------------------------------  
  
public void OnPluginStart()  
{  
    g_cvFile = CreateConVar(  
        "sv_hcad_mle_browserhelper_file", "",  
        "Full path to the current file from the array");  
  
    g_cvIndex = CreateConVar(  
        "sv_hcad_browserhelper_index", "0",  
        "Current file index in the array");  
  
    g_cvMaxFile = CreateConVar(  
        "sv_hcad_browserhelper_maxfile", "0",  
        "Max amount of files from the given folder");  
  
    g_cvReadFolder = CreateConVar(  
        "sv_hcad_browserhelper_readfolder", "",  
        "Folder to read files from. Set to '-' to reset all values.");  
  
    g_cvReadFolder.AddChangeHook(OnReadFolderChanged);  
	g_cvIndex.AddChangeHook(OnIndexChanged);
  
    RegServerCmd(  
        "sv_hcad_browserhelper_listnextfile",  
        Cmd_ListNextFile,  
        "Advance to the next file in the array, updating file and index convars");  
  
    RegServerCmd(  
        "sv_hcad_browserhelper_debug",  
        Cmd_Debug,  
        "Print all loaded files with index and path info");
  
    g_Files = new ArrayList(ByteCountToCells(PLATFORM_MAX_PATH));  
}  
  
// -----------------------------------------------------------------------  
// ConVar change hook  
// -----------------------------------------------------------------------  
  
public void OnReadFolderChanged(ConVar convar, const char[] oldValue, const char[] newValue)  
{  
    if (StrEqual(newValue, "-"))  
    {  
        ResetAll();  
        return;  
    }  
  
    if (newValue[0] == '\0')  
        return;  
  
    LoadFolder(newValue);  
}

public void OnIndexChanged(ConVar convar, const char[] oldValue, const char[] newValue)  
{  
    int idx = StringToInt(newValue);  
    int total = g_Files.Length;  
  
    if (total == 0 || idx < 0 || idx >= total)  
        return;  
  
    char path[PLATFORM_MAX_PATH];  
    g_Files.GetString(idx, path, sizeof(path));  
    g_cvFile.SetString(path);  
}
  
// -----------------------------------------------------------------------  
// Commands  
// -----------------------------------------------------------------------  
  
public Action Cmd_ListNextFile(int args)  
{  
    int total = g_Files.Length;  
    if (total == 0)  
    {  
        PrintToServer("[HCAD] No files loaded. Set sv_hcad_mle_browserhelper_readfolder first.");  
        return Plugin_Handled;  
    }  
  
    int nextIndex = g_cvIndex.IntValue + 1;  
    if (nextIndex >= total)  
        nextIndex = 0;  
  
    char path[PLATFORM_MAX_PATH];  
    g_Files.GetString(nextIndex, path, sizeof(path));  
  
    g_cvIndex.SetInt(nextIndex);  
    g_cvFile.SetString(path);  
  
    return Plugin_Handled;  
}  
  
public Action Cmd_Debug(int args)  
{  
    char folder[PLATFORM_MAX_PATH];  
    g_cvReadFolder.GetString(folder, sizeof(folder));  
  
    PrintToServer("[HCAD] FILES READ STARTED FOR PATH %s", folder);  
  
    int total = g_Files.Length;  
    PrintToServer("[HCAD] Files got: %d", total);  
  
    for (int i = 0; i < total; i++)  
    {  
        char path[PLATFORM_MAX_PATH];  
        g_Files.GetString(i, path, sizeof(path));  
  
        PrintToServer("[HCAD] File index: %d", i);  
        PrintToServer("[HCAD] File path: %s", path);  
    }  
  
    PrintToServer("[HCAD] FINISHED ALL FILES READING FROM PATH %s", folder);  
  
	ResetAll();  // clear array and reset all convars to defaults 
  
    return Plugin_Handled;  
}  
  
// -----------------------------------------------------------------------  
// Helpers  
// -----------------------------------------------------------------------  
  
void ResetAll()  
{  
    g_Files.Clear();  
    g_cvFile.SetString("");  
    g_cvIndex.SetInt(0);  
    g_cvMaxFile.SetInt(0);  
}  
  
void LoadFolder(const char[] folder)  
{  
    g_Files.Clear();  
  
    DirectoryListing dir = OpenDirectory(folder, true);
    if (dir == null)  
    {  
        PrintToServer("[HCAD] Failed to open folder: %s", folder);  
        g_cvMaxFile.SetInt(0);  
        g_cvFile.SetString("");  
        g_cvIndex.SetInt(0);  
        return;  
    }  
  
    char name[PLATFORM_MAX_PATH];  
    FileType type;  
  
    while (dir.GetNext(name, sizeof(name), type))  
    {  
        if (type != FileType_File)  
            continue;  
  
        char fullPath[PLATFORM_MAX_PATH];  
        Format(fullPath, sizeof(fullPath), "%s/%s", folder, name);  
        g_Files.PushString(fullPath);  
    }  
  
    delete dir;  
  
    int total = g_Files.Length;  
    g_cvMaxFile.SetInt(total);  
  
    if (total > 0)  
    {  
        char firstPath[PLATFORM_MAX_PATH];  
        g_Files.GetString(0, firstPath, sizeof(firstPath));  
        g_cvIndex.SetInt(0);  
        g_cvFile.SetString(firstPath);  
    }  
    else  
    {  
        g_cvIndex.SetInt(0);  
        g_cvFile.SetString("");  
    }  
}