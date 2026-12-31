#include "hcad_graphics/_common"

// RequestFrame callback: parent can be assigned only after entity creation.
public void LightGenerate_FireTrail(any entref)
{
    int trail = EntRefToEntIndex(entref);
    if (trail == -1 || !IsValidEntity(trail))
        return;

    if (HCAD_AlreadyHasLight(trail))
        return;

    int parent = GetEntPropEnt(trail, Prop_Data, "m_hParent");
    float origin[3];
    if (parent != -1)
        GetEntPropVector(parent, Prop_Send, "m_vecOrigin", origin);
    else
        GetEntPropVector(trail, Prop_Send, "m_vecOrigin", origin);

    HCAD_SpawnPointLightAt(trail, origin, "254 174 10 1", "2500", "450");
}
