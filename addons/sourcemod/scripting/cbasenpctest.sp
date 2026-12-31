#include <sourcemod>  
#include <cbasenpc> 
  
CEntityFactory g_EntityFactory;  
  
public Plugin myinfo =  
{  
    name        = "prop_dynamic_sourcemod example",  
    author      = "You",  
    description = "Custom prop_dynamic entity with extra fields",  
    version     = "1.0",  
    url         = ""  
};  
  
public void OnPluginStart()  
{  
    g_EntityFactory = new CEntityFactory("weapon_boba", OnEntityCreated, OnEntityRemoved);  
    g_EntityFactory.DeriveFromClass("weapon_crowbar");  
    g_EntityFactory.BeginDataMapDesc()  
        .DefineIntField("m_screamCount")  
        .DefineIntField("m_shieldHealth")  
        .DefineEntityField("m_effectEntity")  
        .DefineFloatField("m_timeBeforeUniverseCollapse")  
        .DefineInputFunc("SayNumber", InputFuncValueType_Integer, InputSayNumber)  
        .DefineOutput("OnScreamed")  
    .EndDataMapDesc();  
    g_EntityFactory.Install();  
}  
  
public void OnPluginEnd()  
{  
    if (g_EntityFactory != null)  
    {  
        g_EntityFactory.Uninstall();  
        delete g_EntityFactory;  
    }  
}  
  
static void OnEntityCreated(int entity)  
{  
	PrintToChatAll("CREATED");
    // Called after the entity is constructed.  
    // Initialize your custom fields here.  
    SetEntProp(entity, Prop_Data, "m_screamCount", 0);  
    SetEntProp(entity, Prop_Data, "m_shieldHealth", 100);  
    SetEntPropFloat(entity, Prop_Data, "m_timeBeforeUniverseCollapse", 60.0);  
}  
  
static void OnEntityRemoved(int entity)  
{  
    // Called when the entity is removed. Clean up here if needed.  
}  
  
static void InputSayNumber(int entity, int activator, int caller, int value)  
{
    int screamCount = GetEntProp(entity, Prop_Data, "m_screamCount") + 1;  
    SetEntProp(entity, Prop_Data, "m_screamCount", screamCount);  
	
	PrintToChatAll("[weapon_boba] SayNumber input: %d, Scream count: %d", value, screamCount);  
  
    // Fire the OnScreamed output.  
    FireEntityOutput(entity, "OnScreamed", entity, 0.0);  
	
	int count = CEntityFactory.GetNumInstalledFactories();  
      
    if (count == 0)  
    {  
        PrintToServer("[EntityFactories] No installed CEntityFactory's found.");  
        return;  
    }
	else
		 PrintToServer("[EntityFactories] SOMETHINH!");  
      
    CEntityFactory[] factories = new CEntityFactory[count];  
    CEntityFactory.GetInstalledFactories(factories, count);  
      
    PrintToServer("[EntityFactories] %d installed factory/factories:", count);  
      
    char classname[64];  
    for (int i = 0; i < count; i++)  
    {  
        factories[i].GetClassname(classname, sizeof(classname));  
        PrintToServer("  [%d] %s (abstract: %s)", i, classname, factories[i].IsAbstract ? "yes" : "no");  
    }
}

public void OnMapStart()  
{  
	PrintToServer("map start!!!!!!!!!!!!!!!!!!!!!!!!");
}