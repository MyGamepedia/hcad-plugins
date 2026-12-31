#include "hcad_graphics/_common"

// RequestFrame callback: receives an entity reference, NOT an entity index.
public void LightGenerate_GibFlame(any entref)
{
    int flame = EntRefToEntIndex(entref);
    if (flame == -1 || !IsValidEntity(flame))
        return;

    if (HCAD_AlreadyHasLight(flame))
        return;

    int attached = GetEntPropEnt(flame, Prop_Data, "m_hEntAttached");
    if (attached == -1)
        return;

    char classname[64];
    GetEntityClassname(attached, classname, sizeof(classname));
    if (!StrEqual(classname, "gib", true))
        return;

    float origin[3];
    GetEntPropVector(attached, Prop_Send, "m_vecOrigin", origin);

    // Exact formula and formatting found in the original bytecode.
    // Beware: Size * 10 for intensity, Size * 100 for radius.
    float size = GetEntPropFloat(flame, Prop_Data, "m_flSize");
    char intensity[16], range[16];
    Format(intensity, sizeof(intensity), "%.0f", size * 10);
    Format(range, sizeof(range), "%.0f", size * 100);

    HCAD_SpawnPointLightAt(flame, origin, "254 174 10 1", intensity, range);
}
