#include "hcad_graphics/_common"

public void LightGenerate_spit(int entity)
{
    if (HCAD_AlreadyHasLight(entity))
        return;

    int light = CreateEntityByName("newlight_point", -1);
    if (light == -1)
        return;

    // Original SMX uses the mixed-case key "LightColor" here.
    DispatchKeyValue(light, "LightColor", "140 152 78");
    DispatchKeyValue(light, "style", "1");
    HCAD_DispatchLightDefaults(light);

    char modelName[256];
    GetEntPropString(entity, Prop_Data, "m_ModelName", modelName, sizeof(modelName));
    if (StrEqual(modelName, "models/spitball_small.mdl", true))
    {
        DispatchKeyValue(light, "intensity", "500");
        DispatchKeyValue(light, "range", "180");
    }
    else
    {
        DispatchKeyValue(light, "intensity", "1500");
        DispatchKeyValue(light, "range", "200");
    }

    DispatchSpawn(light);

    float origin[3];
    GetEntPropVector(entity, Prop_Send, "m_vecOrigin", origin);
    TeleportEntity(light, origin, NULL_VECTOR, NULL_VECTOR);

    SetVariantString("!activator");
    AcceptEntityInput(light, "SetParent", entity, -1, 0);
    HCAD_MarkHasLight(entity);
}
