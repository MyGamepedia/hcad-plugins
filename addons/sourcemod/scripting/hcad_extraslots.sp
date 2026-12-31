#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sourcescramble>

static const char g_PatchNames[][] =
{
    "CHudWeaponSelection::CycleToPrevWeapon::ExtraSlots",
    "CHudWeaponSelection::FindNextWeaponInWeaponSelection::ExtraSlots",
    "CHudWeaponSelection::Paint::ExtraSlots",
    "CHudWeaponSelection::SelectWeaponSlot::ExtraSlots",
    "CBaseHudWeaponSelection::GetNextActivePos::ExtraSlots",
    "CBaseHudWeaponSelection::GetPrevActivePos::ExtraSlots",

    // Linux only: GCC inlined FindNextWeaponInWeaponSelection into its callers,
    // so the same limit has to be raised in four more places.
    "CHudWeaponSelection::CycleToNextWeapon::FindNextWeapon2::ExtraSlots",
    "CHudWeaponSelection::CycleToNextWeapon::FindNextWeapon3::ExtraSlots",
    "CHudWeaponSelection::SelectWeaponSlot::FindNextWeapon1::ExtraSlots",
    "CHudWeaponSelection::SelectWeaponSlot::FindNextWeapon2::ExtraSlots"
};

// The leading entries of g_PatchNames that exist on every platform.
#define COMMON_PATCH_COUNT 6

int g_PatchCount;

MemoryPatch g_Patches[sizeof(g_PatchNames)];
bool g_Enabled[sizeof(g_PatchNames)];

public Plugin myinfo =
{
    name = "HCAD Extra Slots",
    author = "HCADR / OpenAI",
    description = "Patches the Black Mesa client bucket HUD to display seven weapon slots",
    version = "1.1.0",
    url = ""
};

public void OnPluginStart()
{
    if (FindPluginByFile("hcadr_weapon_slots.smx") != null)
    {
        SetFailState("Remove hcadr_weapon_slots.smx before loading hcad_extraslots.");
        return;
    }

    // Dedicated server does not load client.dll, and needs no HUD memory patches.
    if (IsDedicatedServer())
        return;

    GameData conf = new GameData("xenbase.games");
    if (conf == null)
    {
        SetFailState("[HUD7] Missing gamedata/xenbase.games.txt");
        return;
    }

    // "_OS_Detector_" is 0 on Windows and 1 on Linux.
    int operatingSystem = conf.GetOffset("_OS_Detector_");
    if (operatingSystem == -1)
    {
        delete conf;
        SetFailState("[HUD7] Missing _OS_Detector_ in gamedata/xenbase.games.txt");
        return;
    }

    g_PatchCount = (operatingSystem == 1) ? sizeof(g_PatchNames) : COMMON_PATCH_COUNT;

    // Preflight: first find and validate all patches, before touching any code.
    for (int i = 0; i < g_PatchCount; ++i)
    {
        g_Patches[i] = MemoryPatch.CreateFromConf(conf, g_PatchNames[i]);
        if (g_Patches[i] == null)
        {
            delete conf;
            CleanupPatches();
            SetFailState("[HUD7] Cannot resolve patch: %s", g_PatchNames[i]);
            return;
        }

        if (!g_Patches[i].Validate())
        {
            delete conf;
            CleanupPatches();
            SetFailState("[HUD7] Byte validation failed for patch: %s", g_PatchNames[i]);
            return;
        }
    }

    delete conf;

    // Enable transactionally: restore all previously changed bytes on failure.
    for (int i = 0; i < g_PatchCount; ++i)
    {
        if (!g_Patches[i].Enable())
        {
            CleanupPatches();
            SetFailState("[HUD7] Could not enable patch: %s", g_PatchNames[i]);
            return;
        }

        g_Enabled[i] = true;
        LogMessage("[HUD7] Enabled: %s", g_PatchNames[i]);
    }

    LogMessage("[HUD7] All %d client patches are active.", g_PatchCount);
}

public void OnPluginEnd()
{
    CleanupPatches();
}

void CleanupPatches()
{
    // Reverse order: conventional for undoing a sequence of modifications.
    for (int i = g_PatchCount - 1; i >= 0; --i)
    {
        if (g_Patches[i] == null)
        {
            continue;
        }

        if (g_Enabled[i])
        {
            g_Patches[i].Disable();
            g_Enabled[i] = false;
        }

        delete g_Patches[i];
        g_Patches[i] = null;
    }
}
