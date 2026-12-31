#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>

static const char g_ConVarNames[][] =
{
    "sv_ignite_light_mode",
    "nr_light_settings_transition_exp",
    "nr_gbuffer_for_secondary_cams_quality",
    "nr_gbuffer_for_refraction_enabled",
    "nr_shadow_max_passes_per_frame",
    "nr_shadow_res_dkvk",
	"r_occlusion_tracker_shadowdepthview_enabled"
};

ConVar g_ConVars[sizeof(g_ConVarNames)];
char g_ConfigPath[PLATFORM_MAX_PATH];

public Plugin myinfo =
{
    name = "hcad_saveconvars",
    author = "MyGamepedia",
    description = "Saves changed HCAD video convars in autoexec.cfg.",
    version = "1.1.0"
};

public void OnPluginStart()
{
    BuildPath(Path_SM, g_ConfigPath, sizeof(g_ConfigPath), "../../cfg/autoexec.cfg");
}

public void OnConfigsExecuted()
{
    // Let the game load autoexec.cfg before watching for changes.
    for (int i = 0; i < sizeof(g_ConVarNames); i++)
    {
        if (g_ConVars[i] != null)
        {
            continue;
        }

        g_ConVars[i] = FindConVar(g_ConVarNames[i]);
        if (g_ConVars[i] == null)
        {
            LogError("ConVar not found: %s", g_ConVarNames[i]);
            continue;
        }

        g_ConVars[i].AddChangeHook(OnSavedConVarChanged);
    }
}

public void OnSavedConVarChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
    char name[64];
    convar.GetName(name, sizeof(name));
    SaveConVar(name, newValue);
}

void SaveConVar(const char[] name, const char[] value)
{
    // Do not create a replacement autoexec when the game's autoexec is missing.
    if (!FileExists(g_ConfigPath))
    {
        return;
    }

    char temporaryPath[PLATFORM_MAX_PATH], backupPath[PLATFORM_MAX_PATH];
    FormatEx(temporaryPath, sizeof(temporaryPath), "%s.hcad_saveconvars.tmp", g_ConfigPath);
    FormatEx(backupPath, sizeof(backupPath), "%s.hcad_saveconvars.bak", g_ConfigPath);

    File input = OpenFile(g_ConfigPath, "rb");
    if (input == null)
    {
        LogError("Cannot read %s", g_ConfigPath);
        return;
    }

    File output = OpenFile(temporaryPath, "wb");
    if (output == null)
    {
        delete input;
        LogError("Cannot write %s", temporaryPath);
        return;
    }

    char line[4096], command[64], replacement[256];
    FormatEx(replacement, sizeof(replacement), "%s \"%s\"\n", name, value);
    bool found, skipLine;
    bool lineStart = true;
    bool endsWithNewline = true;
    bool success = true;

    while (success && input.ReadLine(line, sizeof(line)))
    {
        int length = strlen(line);
        bool lineEnd = length > 0 && line[length - 1] == '\n';

        if (lineStart)
        {
            BreakString(line, command, sizeof(command));
            skipLine = StrEqual(command, name, false);
            if (skipLine)
            {
                success = output.WriteString(replacement, false);
                found = true;
            }
        }

        // Copy unrelated lines verbatim, including bindings longer than the buffer.
        if (!skipLine)
        {
            success = output.WriteString(line, false);
        }

        endsWithNewline = skipLine || lineEnd;
        lineStart = lineEnd;
    }

    success = success && input.EndOfFile();
    delete input;

    if (success && !found)
    {
        if (!endsWithNewline)
        {
            success = output.WriteString("\n", false);
        }
        if (success)
        {
            success = output.WriteString(replacement, false);
        }
    }

    success = success && output.Flush();
    delete output;

    if (!success)
    {
        DeleteFile(temporaryPath);
        LogError("Cannot update %s", g_ConfigPath);
        return;
    }

    // Keep the original available if replacing the file fails.
    if (!RenameFile(backupPath, g_ConfigPath))
    {
        DeleteFile(temporaryPath);
        LogError("Cannot back up %s", g_ConfigPath);
        return;
    }

    if (!RenameFile(g_ConfigPath, temporaryPath))
    {
        if (!RenameFile(g_ConfigPath, backupPath))
        {
            LogError("Cannot restore config; original is in %s", backupPath);
        }
        DeleteFile(temporaryPath);
        LogError("Cannot replace %s", g_ConfigPath);
        return;
    }

    DeleteFile(backupPath);
}
