#pragma semicolon 1
#pragma newdecls required

#define CBASENPC_BLACKMESA

#include <sourcemod>
#include <sdktools>
#include <dhooks>
#include <cbasenpc>

#define PLUGIN_VERSION "1.0.0"

#define TRACKTRAIN_CLASSNAME          "func_tracktrain"
#define TRACKTRAIN_DATAMAP_CLASSNAME  "CFuncTrackTrain_HCADMotionOutputs"

#define OUTPUT_FORWARD   "OnForward"
#define OUTPUT_BACKWARD  "OnBackward"
#define OUTPUT_STOP      "OnStop"

#define STATE_FIELD      "m_iHCADMotionState"

// Treat anything slower than 0.01 HU/s as stopped.
// func_tracktrain normally writes an exact zero velocity when stopped, so this
// is only here to avoid floating-point noise.
#define STOP_SPEED_SQR_EPSILON 0.0001

enum TrackTrainMotionState
{
    TrainMotion_Unknown = 0,
    TrainMotion_Stopped,
    TrainMotion_Forward,
    TrainMotion_Backward
};

CEntityFactory g_TrackTrainFactory = null;
DynamicHook hkPhysicsSimulateHook = null;

public Plugin myinfo =
{
    name        = "Black Mesa func_tracktrain Motion Outputs",
    author      = "MyGamepedia",
    description = "Adds OnForward, OnBackward and OnStop outputs to func_tracktrain.",
    version     = PLUGIN_VERSION,
    url         = ""
};

stock void LoadDHookVirtual(GameData gameConfig, DynamicHook &hook, const char[] functionName)
{
    hook = DynamicHook.FromConf(gameConfig, functionName);
    if (hook == null)
    {
        SetFailState("Couldn't create hook %s", functionName);
    }
}

public void OnPluginStart()
{
    SetupPhysicsSimulateHook();
    InstallTrackTrainFactory();
}

void SetupPhysicsSimulateHook()
{
    GameData gameData = new GameData("xenbase.games");
    if (gameData == null)
    {
        SetFailState("Failed to load gamedata/xenbase.games.txt.");
        return;
    }

    LoadDHookVirtual(gameData, hkPhysicsSimulateHook, "CBaseEntity::PhysicsSimulate");
    delete gameData;
}

void InstallTrackTrainFactory()
{
    if (g_TrackTrainFactory != null)
        return;

    /*
     * The current CBaseNPC bms implementation allows a plugin factory to use
     * the same classname as an existing game factory. Before this factory is
     * installed, DeriveFromClass("func_tracktrain") resolves to the original
     * game factory. After installation, CBaseNPC's factory-dictionary hook
     * routes future "func_tracktrain" creations through this derived factory.
     */
    g_TrackTrainFactory = new CEntityFactory(
        TRACKTRAIN_CLASSNAME,
        TrackTrain_PostConstructor
    );

    if (g_TrackTrainFactory == null)
    {
        SetFailState("Failed to create func_tracktrain CEntityFactory.");
        return;
    }

    g_TrackTrainFactory.DeriveFromClass(TRACKTRAIN_CLASSNAME);

    g_TrackTrainFactory.BeginDataMapDesc(TRACKTRAIN_DATAMAP_CLASSNAME);

    // Internal state used only to detect transitions.
    g_TrackTrainFactory.DefineIntField(STATE_FIELD);

    // New Hammer/Source I/O outputs.
    g_TrackTrainFactory.DefineOutput(OUTPUT_FORWARD);
    g_TrackTrainFactory.DefineOutput(OUTPUT_BACKWARD);
    g_TrackTrainFactory.DefineOutput(OUTPUT_STOP);

    g_TrackTrainFactory.EndDataMapDesc();
    g_TrackTrainFactory.Install();

    if (!g_TrackTrainFactory.IsInstalled)
    {
        SetFailState("Failed to install the func_tracktrain derived factory.");
        return;
    }

    LogMessage(
        "Installed func_tracktrain motion outputs: %s, %s, %s.",
        OUTPUT_FORWARD,
        OUTPUT_BACKWARD,
        OUTPUT_STOP
    );
}

public void TrackTrain_PostConstructor(int entity)
{
    // Start unknown so the first PhysicsSimulate() establishes the real state.
    SetEntProp(entity, Prop_Data, STATE_FIELD, view_as<int>(TrainMotion_Unknown));
	
	DHookEntity(hkPhysicsSimulateHook, false, entity, _, Hook_TrackTrainPhysicsSimulatePost);
}

public MRESReturn Hook_TrackTrainPhysicsSimulatePost(int entity)
{
    TrackTrainMotionState newState = GetTrackTrainMotionState(entity);
    TrackTrainMotionState oldState = view_as<TrackTrainMotionState>(GetEntProp(entity, Prop_Data, STATE_FIELD));

    if (newState == oldState)
        return MRES_Ignored;

    SetEntProp(entity, Prop_Data, STATE_FIELD, view_as<int>(newState));

    /*
     * Do not emit an initial OnStop merely because the entity spawned stopped.
     * If it is already moving on the first observed simulation tick (for
     * example because startspeed made it start immediately), do emit the
     * matching direction output so map logic can enable the correct trigger.
     */
    if (oldState == TrainMotion_Unknown && newState == TrainMotion_Stopped)
        return MRES_Ignored;

    switch (newState)
    {
        case TrainMotion_Forward:
        {
            FireEntityOutput(entity, OUTPUT_FORWARD, entity);
        }

        case TrainMotion_Backward:
        {
            FireEntityOutput(entity, OUTPUT_BACKWARD, entity);
        }

        case TrainMotion_Stopped:
        {
            FireEntityOutput(entity, OUTPUT_STOP, entity);
        }
    }

    return MRES_Ignored;
}

TrackTrainMotionState GetTrackTrainMotionState(int entity)
{
    float velocity[3];
    GetEntPropVector(entity, Prop_Data, "m_vecVelocity", velocity);

    float speedSqr =
        velocity[0] * velocity[0] +
        velocity[1] * velocity[1] +
        velocity[2] * velocity[2];

    if (speedSqr <= STOP_SPEED_SQR_EPSILON)
        return TrainMotion_Stopped;

    /*
     * CFuncTrackTrain::m_dir is the train's canonical path direction:
     *   +1.0 = forward
     *   -1.0 = backward
     *
     * Do not use m_flSpeed as the stop test: DeadEnd() can zero the real local
     * velocity while speed bookkeeping does not necessarily describe the
     * physical state we need for the damage triggers.
     */
    float direction = GetEntPropFloat(entity, Prop_Data, "m_dir");

    if (direction < 0.0)
        return TrainMotion_Backward;

    return TrainMotion_Forward;
}
