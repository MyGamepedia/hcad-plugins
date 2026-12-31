#include "hcad_graphics/_common"

// Reconstructed from the bytecode of grenade_tripmine.inc.
// Called one frame after entity creation, with an entity reference.
public void LightGenerate_tripmine(any entref)
{
    int mine = EntRefToEntIndex(entref);
    if (mine == -1 || !IsValidEntity(mine))
        return;

    if (HCAD_AlreadyHasLight(mine))
        return;

    // The original plugin distinguishes a mine thrown by a client from other mines.
    // A player's mine activates after ~1 second; others after ~3.40 seconds.
    int thrower = GetEntPropEnt(mine, Prop_Data, "m_hThrower");
    bool playerThrower = (thrower >= 1 && thrower <= MaxClients);

    char spotName[64];
    char flareName[64];
    Format(spotName, sizeof(spotName), "NewLightSpotTripmine_%d", mine);
    Format(flareName, sizeof(flareName), "MisterLensFlare_%d", mine);

    int spot = CreateEntityByName("newlight_spot", -1);
    int flare = CreateEntityByName("env_lensflare", -1);
    char output[128];

    if (spot != -1)
    {
        DispatchKeyValue(spot, "enabled", "0");
        DispatchKeyValue(spot, "targetname", spotName);
        DispatchKeyValue(spot, "lightcolor", "0 241 223 1");
        DispatchKeyValue(spot, "intensity", "950");
        DispatchKeyValue(spot, "style", "0");
        DispatchKeyValue(spot, "range", "120");
        DispatchKeyValue(spot, "SpecMultiplier", "1");
        DispatchKeyValue(spot, "phi", "160");
        DispatchKeyValue(spot, "theta", "10");
        DispatchKeyValue(spot, "AngularFallOff", "2");
        DispatchKeyValue(spot, "ReverseDir", "1");
        DispatchKeyValue(spot, "NearZ", "2");
        DispatchKeyValue(spot, "LightType", "2");
        DispatchKeyValue(spot, "DepthBias", "0.0002");
        DispatchKeyValue(spot, "SlopeDepthBias", "0.2");
        DispatchKeyValue(spot, "NormalBias", "1.0");
        DispatchKeyValue(spot, "LightNGodRayMode", "0");

        DispatchSpawn(spot);
        SetVariantString("!activator");
        AcceptEntityInput(spot, "SetParent", mine, -1, 0);

        if (!playerThrower)
            Format(output, sizeof(output), "OnUser1 %s,TurnOn,,1.0,1", spotName);
        else
            Format(output, sizeof(output), "OnUser1 %s,TurnOn,,3.40,1", spotName);
        HCAD_AddEntityOutput(spot, output);

        Format(output, sizeof(output),
               "OnUser1 %s,SetParentAttachment,Beam,0.01,1", spotName);
        HCAD_AddEntityOutput(spot, output);
        AcceptEntityInput(spot, "FireUser1", -1, -1, 0);
    }

    if (flare != -1)
    {
        DispatchKeyValue(flare, "Flare01_color", "0 241 223 1");
        DispatchKeyValue(flare, "Flare01_intensity", "1 1 0.5");
        DispatchKeyValue(flare, "Flare01_params", "RAY 1.5 0.9");
        DispatchKeyValue(flare, "Flare01_sizes", "30 30");
        DispatchKeyValue(flare, "Flare01_texture", "effects/lensflare/hf_ray1");

        DispatchKeyValue(flare, "Flare02_color", "255 255 255");
        DispatchKeyValue(flare, "Flare02_intensity", ".4");
        DispatchKeyValue(flare, "Flare02_params", "DISK 1.4 30 30 1");
        DispatchKeyValue(flare, "Flare02_sizes", "1.0 1.0 1.0");
        DispatchKeyValue(flare, "Flare02_texture", "effects/lensflare/bow_1");

        DispatchKeyValue(flare, "Flare03_color", "255 255 255");
        DispatchKeyValue(flare, "Flare03_intensity", ".3");
        DispatchKeyValue(flare, "Flare03_params", "DISK 2.2 1 1 0");
        DispatchKeyValue(flare, "Flare03_sizes", "30 30");
        DispatchKeyValue(flare, "Flare03_texture", "effects/lensflare/hf_disk1");

        DispatchKeyValue(flare, "Flare04_color", "238 243 251");
        DispatchKeyValue(flare, "Flare04_intensity", ".15");
        DispatchKeyValue(flare, "Flare04_params", "DISK 1.1 1 1 0");
        DispatchKeyValue(flare, "Flare04_sizes", "50 50 50");
        DispatchKeyValue(flare, "Flare04_texture", "effects/lensflare/disk_6");

        DispatchKeyValue(flare, "Flare05_color", "197 221 250");
        DispatchKeyValue(flare, "Flare05_intensity", ".15");
        DispatchKeyValue(flare, "Flare05_params", "DISK 3 1 1 0");
        DispatchKeyValue(flare, "Flare05_sizes", "50 50 50");
        DispatchKeyValue(flare, "Flare05_texture", "effects/lensflare/disk_6");

        DispatchKeyValue(flare, "Flare06_color", "183 214 238");
        DispatchKeyValue(flare, "Flare06_intensity", ".3");
        DispatchKeyValue(flare, "Flare06_params", "DISKH 4 40 1 -2");
        DispatchKeyValue(flare, "Flare06_sizes", "1.0 1.0 1.0");
        DispatchKeyValue(flare, "Flare06_texture", "effects/lensflare/disk_1");

        DispatchKeyValue(flare, "Flare07_color", "235 240 254");
        DispatchKeyValue(flare, "Flare07_intensity", ".15");
        DispatchKeyValue(flare, "Flare07_params", "DISKH 6 30 1 2");
        DispatchKeyValue(flare, "Flare07_sizes", "1.0 1.0 1.0");
        DispatchKeyValue(flare, "Flare07_texture", "effects/lensflare/disk_1");

        DispatchKeyValue(flare, "GlowProxySize", "2.0");
        DispatchKeyValue(flare, "spawnflags", "1");
        DispatchKeyValue(flare, "FlareAttenuation", "500");
        DispatchKeyValue(flare, "FlareType", "0");
        DispatchKeyValue(flare, "targetname", flareName);
        // Yes: original bytecode writes spawnflags a second time, to "0".
        DispatchKeyValue(flare, "spawnflags", "0");

        DispatchSpawn(flare);
        SetVariantString("!activator");
        AcceptEntityInput(flare, "SetParent", mine, -1, 0);

        if (!playerThrower)
            Format(output, sizeof(output), "OnUser1 %s,ShowLensFlare,,1.00,1", flareName);
        else
            Format(output, sizeof(output), "OnUser1 %s,ShowLensFlare,,3.40,1", flareName);
        HCAD_AddEntityOutput(flare, output);

        Format(output, sizeof(output),
               "OnUser1 %s,SetParentAttachment,Beam,0.01,1", flareName);
        HCAD_AddEntityOutput(flare, output);
        AcceptEntityInput(flare, "FireUser1", -1, -1, 0);
    }

    if (spot != -1 || flare != -1)
        HCAD_MarkHasLight(mine);
}
