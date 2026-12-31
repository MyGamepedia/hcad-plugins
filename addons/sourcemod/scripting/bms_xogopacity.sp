#pragma newdecls required
#pragma semicolon 1

#include <sourcemod>
#include <sdkhooks>
#include <sdktools>

ConVar sv_bms_xog_skyblendfactor;
ConVar sv_bms_xog_multiplier;
ConVar sv_bms_xog_contrast;

public Plugin myinfo =
{
    name = "[BMS] Xog Opacity",
    author = "MyGamepedia",
    description = "Adjusts Xog contrast, multiplier and sky blend factor by a configurable percentage.",
    version = "1.0",
    url = ""
};

public void OnPluginStart()
{
    sv_bms_xog_skyblendfactor = CreateConVar(
        "sv_bms_xog_skyblendfactor",
        "50",
        "Xog sky blend adjustment: positive reduces, negative increases.",
        FCVAR_NONE,
        true,
        -100.0,
        true,
        100.0
    );

    sv_bms_xog_multiplier = CreateConVar(
        "sv_bms_xog_multiplier",
        "50",
        "Xog noise multiplier adjustment: positive reduces, negative increases.",
        FCVAR_NONE,
        true,
        -100.0,
        true,
        100.0
    );

    sv_bms_xog_contrast = CreateConVar(
        "sv_bms_xog_contrast",
        "50",
        "Xog noise contrast adjustment: positive reduces, negative increases.",
        FCVAR_NONE,
        true,
        -100.0,
        true,
        100.0
    );
}

public void OnEntityCreated(int entity, const char[] classname)
{
    if (StrEqual(classname, "newxog_settings"))
    {
        SDKHook(entity, SDKHook_SpawnPost, Hook_NewXogSettingsSpawnPost);
    }
    else if (StrEqual(classname, "newxog_global"))
    {
        SDKHook(entity, SDKHook_SpawnPost, Hook_NewXogGlobalSpawnPost);
    }
    else if (StrEqual(classname, "newxog_volume"))
    {
        SDKHook(entity, SDKHook_SpawnPost, Hook_NewXogVolumeSpawnPost);
    }
}

public void Hook_NewXogSettingsSpawnPost(int entity)
{
    AdjustDataPropByPercent(entity, "mySettings.m_noiseContrast", sv_bms_xog_contrast.FloatValue);
    AdjustDataPropByPercent(entity, "mySettings.m_skyBlendFactor", sv_bms_xog_skyblendfactor.FloatValue);
    AdjustDataPropByPercent(entity, "mySettings.m_noiseMultiplier", sv_bms_xog_multiplier.FloatValue);
}

public void Hook_NewXogGlobalSpawnPost(int entity)
{
    AdjustSendPropByPercent(entity, "m_noiseContrast", sv_bms_xog_contrast.FloatValue);
    AdjustSendPropByPercent(entity, "m_skyBlendFactor", sv_bms_xog_skyblendfactor.FloatValue);
    AdjustSendPropByPercent(entity, "m_noiseMultiplier", sv_bms_xog_multiplier.FloatValue);
}

public void Hook_NewXogVolumeSpawnPost(int entity)
{
    AdjustSendPropByPercent(entity, "m_noiseContrast", sv_bms_xog_contrast.FloatValue);
    AdjustSendPropByPercent(entity, "m_noiseMultiplier", sv_bms_xog_multiplier.FloatValue);
}

void AdjustSendPropByPercent(int entity, const char[] propName, float percent)
{
    float value = GetEntPropFloat(entity, Prop_Send, propName);
    value = AdjustValueByPercent(value, percent);
    SetEntPropFloat(entity, Prop_Send, propName, value);
}

void AdjustDataPropByPercent(int entity, const char[] propName, float percent)
{
    float value = GetEntPropFloat(entity, Prop_Data, propName);
    value = AdjustValueByPercent(value, percent);
    SetEntPropFloat(entity, Prop_Data, propName, value);
}

float AdjustValueByPercent(float value, float percent)
{
    if (percent > 0.0)
    {
        value -= value * percent / 100.0;
    }
    else if (percent < 0.0)
    {
        value += value * -percent / 100.0;
    }

    return value;
}
