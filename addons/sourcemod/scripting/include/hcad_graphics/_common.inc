#if defined _hcad_graphics_common_included
    #endinput
#endif
#define _hcad_graphics_common_included

// Reconstructed from hcad_graphics.smx (SourcePawn 1.12.0.7210).
// This file is shared by the reconstructed entity-specific .inc files.
// It is NOT part of the original plugin; it consolidates repeated bytecode.

// In the compiled plugin the marker is exactly 2.0, although some comments
// in the surviving hcad_graphics.sp refer to older markers (1.5..1.7).
stock bool HCAD_AlreadyHasLight(int entity)
{
    return GetEntPropFloat(entity, Prop_Data, "m_flFriction") == 2.0;
}

stock void HCAD_MarkHasLight(int entity)
{
    SetEntPropFloat(entity, Prop_Data, "m_flFriction", 2.0);
}

stock void HCAD_DispatchLightDefaults(int light)
{
    DispatchKeyValue(light, "SpecMultiplier", "0");
    DispatchKeyValue(light, "NearZ", "2");
    DispatchKeyValue(light, "LightType", "2");
    DispatchKeyValue(light, "DepthBias", "0.0002");
    DispatchKeyValue(light, "SlopeDepthBias", "0.2");
    DispatchKeyValue(light, "NormalBias", "1.0");
    DispatchKeyValue(light, "LightNGodRayMode", "0");
}

// For RPG, shells, TOW and electrical projectiles.
// Uses the exact values from each corresponding .inc in the SMX.
stock void HCAD_SpawnPointLight(int entity, const char[] color,
                               const char[] intensity, const char[] range)
{
    if (HCAD_AlreadyHasLight(entity))
        return;

    int light = CreateEntityByName("newlight_point", -1);
    if (light == -1)
        return;

    DispatchKeyValue(light, "lightcolor", color);
    DispatchKeyValue(light, "intensity", intensity);
    DispatchKeyValue(light, "style", "1");
    DispatchKeyValue(light, "range", range);
    HCAD_DispatchLightDefaults(light);

    DispatchSpawn(light);

    float origin[3];
    GetEntPropVector(entity, Prop_Send, "m_vecOrigin", origin);
    TeleportEntity(light, origin, NULL_VECTOR, NULL_VECTOR);

    SetVariantString("!activator");
    AcceptEntityInput(light, "SetParent", entity, -1, 0);
    HCAD_MarkHasLight(entity);
}

// Used by the two RequestFrame handlers that can select another entity's origin.
stock void HCAD_SpawnPointLightAt(int entity, const float origin[3],
                                 const char[] color, const char[] intensity,
                                 const char[] range)
{
    int light = CreateEntityByName("newlight_point", -1);
    if (light == -1)
        return;

    DispatchKeyValue(light, "lightcolor", color);
    DispatchKeyValue(light, "intensity", intensity);
    DispatchKeyValue(light, "style", "1");
    DispatchKeyValue(light, "range", range);
    HCAD_DispatchLightDefaults(light);

    DispatchSpawn(light);
    TeleportEntity(light, origin, NULL_VECTOR, NULL_VECTOR);

    SetVariantString("!activator");
    AcceptEntityInput(light, "SetParent", entity, -1, 0);
    HCAD_MarkHasLight(entity);
}

stock void HCAD_AddEntityOutput(int entity, const char[] text)
{
    SetVariantString(text);
    AcceptEntityInput(entity, "AddOutput", -1, -1, 0);
}
