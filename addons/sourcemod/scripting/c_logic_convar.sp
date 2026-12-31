#pragma semicolon 1  
#pragma newdecls required  
  
#include <sourcemod>  
#include <sdktools>  
#include <cbasenpc>  
#include <cbasenpc/entityfactory>  
  
#define CONVAR_NAME_LEN  128  
#define COMPARE_VAL_LEN  128  
  
bool g_bFactoryReady = false;
  
CEntityFactory g_Factory;  
ConVar         sv_hcad_debug_logic_convar;  
  
public Plugin myinfo = {  
    name        = "logic_convar",  
    author      = "HCAD",  
    description = "Logical entity that reads and compares ConVar values.",  
    version     = "1.0",  
    url         = ""  
};  
  
// ─── Plugin lifecycle ────────────────────────────────────────────────────────  
  
public void OnPluginStart()  
{  
    sv_hcad_debug_logic_convar = CreateConVar(  
        "sv_hcad_debug_logic_convar", "0",  
        "Print I/O debug messages for logic_convar entities.",  
        FCVAR_NOTIFY  
    );
}  

public void OnCBaseNPCInitialized()
{
	if (!g_bFactoryReady)
	{
		g_Factory = new CEntityFactory("logic_convar", OnEntityCreate, OnEntityRemove);  
		g_Factory.DeriveFromBaseEntity(true); // true for server-only, no networking - no edict slot num 
	  
		g_Factory.BeginDataMapDesc()  
			// Key fields (map / DispatchKeyValue readable)  
			.DefineStringField("m_szConVar",       1, "convar")  
			.DefineStringField("m_szCompareValue", 1, "comparevalue") 
			.DefineEntityField("m_hTargetCBaseNPC")
	  
			// Inputs  
			.DefineInputFunc("SetConVar",    		InputFuncValueType_String, Input_SetConVar)  
			.DefineInputFunc("SetTestValue", 		InputFuncValueType_String, Input_SetTestValue)  
			.DefineInputFunc("GetValue",     		InputFuncValueType_Void,   Input_GetValue)  
			.DefineInputFunc("Test",         		InputFuncValueType_Void,   Input_Test)
			.DefineInputFunc("SetTargetCBaseNPC",   InputFuncValueType_Integer,    Input_SetTargetCBaseNPC)		
	  
			// Outputs  
			.DefineOutput("OnTrue")  
			.DefineOutput("OnFalse")  
			.DefineOutput("OutValue")   // fires on GetValue; see limitation note above  
			.DefineOutput("OnDenied")  
		.EndDataMapDesc();  
	  
		g_Factory.Install();  
		
		g_bFactoryReady = true;
	}
}
  
public void OnPluginEnd()  
{  
    if (g_Factory != null)  
        g_Factory.Uninstall();  
}  
  
// ─── Entity callbacks ────────────────────────────────────────────────────────  
  
static void OnEntityCreate(int entity)  
{  
    SetEntPropString(entity, Prop_Data, "m_szConVar",       "");  
    SetEntPropString(entity, Prop_Data, "m_szCompareValue", "");  
}  
  
static void OnEntityRemove(int entity) { /* nothing to clean up */ }  
  
// ─── Helpers ─────────────────────────────────────────────────────────────────  
  
static void DebugLog(int entity, const char[] fmt, any ...)  
{  
    if (!sv_hcad_debug_logic_convar.BoolValue)  
        return;  
  
    char buf[512];  
    VFormat(buf, sizeof(buf), fmt, 3);  
    PrintToServer("[logic_convar:%d] %s", entity, buf);  
}  
  
/**  
 * Resolves the stored convar name. Returns null and fires OnDenied if not found.  
 */  
static ConVar ResolveConVar(int entity)  
{  
    char szName[CONVAR_NAME_LEN];  
    GetEntPropString(entity, Prop_Data, "m_szConVar", szName, sizeof(szName));  
  
    if (!szName[0])  
    {  
        DebugLog(entity, "ConVar name is empty — firing OnDenied");  
        FireEntityOutput(entity, "OnDenied", entity, 0.0);  
        return null;  
    }  
  
    ConVar cv = FindConVar(szName);  
    if (cv == null)  
    {  
        DebugLog(entity, "ConVar \"%s\" not found (clientside-only or nonexistent) — firing OnDenied", szName);  
        FireEntityOutput(entity, "OnDenied", entity, 0.0);  
    }  
    return cv;  
}  
  
/**  
 * Comparison engine.  
 * compareValue may be prefixed with: <  >  <=  >=  !=  ==  
 * Without a prefix, plain case-insensitive string equality is used.  
 * Numeric comparisons (<, >, <=, >=) parse both sides as floats.  
 */  
static bool DoComparison(const char[] lhs, const char[] compareValue)  
{  
    char op[3];  
    int  rhsStart = 0;  
  
    if (compareValue[0] == '<' || compareValue[0] == '>'  
     || compareValue[0] == '!' || compareValue[0] == '=')  
    {  
        op[0] = compareValue[0];  
        if (compareValue[1] == '=')  
        {  
            op[1]    = '=';  
            rhsStart = 2;  
        }  
        else  
        {  
            rhsStart = 1;  
        }  
    }  
  
    if (op[0] == '<' && op[1] == '=') return StringToFloat(lhs) <= StringToFloat(compareValue[rhsStart]);  
    if (op[0] == '<')                 return StringToFloat(lhs) <  StringToFloat(compareValue[rhsStart]);  
    if (op[0] == '>' && op[1] == '=') return StringToFloat(lhs) >= StringToFloat(compareValue[rhsStart]);  
    if (op[0] == '>')                 return StringToFloat(lhs) >  StringToFloat(compareValue[rhsStart]);  
    if (op[0] == '!' && op[1] == '=') return !StrEqual(lhs, compareValue[rhsStart], false);  
    if (op[0] == '=' && op[1] == '=') return  StrEqual(lhs, compareValue[rhsStart], false);  
  
    // No operator — plain equality  
    return StrEqual(lhs, compareValue, false);  
} 
  
// ─── Input handlers ──────────────────────────────────────────────────────────  
  
static void Input_SetConVar(int entity, int activator, int caller, const char[] value)  
{  
    SetEntPropString(entity, Prop_Data, "m_szConVar", value);  
    DebugLog(entity, "SetConVar -> \"%s\"", value);  
}  
  
static void Input_SetTestValue(int entity, int activator, int caller, const char[] value)  
{  
    SetEntPropString(entity, Prop_Data, "m_szCompareValue", value);  
    DebugLog(entity, "SetTestValue -> \"%s\"", value);  
}  
  
static void Input_GetValue(int entity, int activator, int caller)  
{  
    ConVar cv = ResolveConVar(entity);  
    if (cv == null)  
        return;  
  
    char szValue[COMPARE_VAL_LEN];  
    cv.GetString(szValue, sizeof(szValue));  
  
    DebugLog(entity, "GetValue -> \"%s\" — firing OutValue", szValue);  
  
    // NOTE: FireEntityOutput cannot carry a string payload via the SM native.  
    // OutValue fires, but connected inputs will receive an empty string.  
    // Workaround: read the convar directly in the receiving plugin instead.  
    FireEntityOutput(entity, "OutValue", entity, 0.0);  
}
  
static void Input_Test(int entity, int activator, int caller)  
{  
    ConVar cv = ResolveConVar(entity);  
    if (cv == null)  
        return;  
  
    char szConVarValue[COMPARE_VAL_LEN];  
    cv.GetString(szConVarValue, sizeof(szConVarValue));  
  
    char szCompareValue[COMPARE_VAL_LEN];  
    GetEntPropString(entity, Prop_Data, "m_szCompareValue", szCompareValue, sizeof(szCompareValue));  
  
    bool result = DoComparison(szConVarValue, szCompareValue);  
  
    DebugLog(entity, "Test: \"%s\" vs \"%s\" -> %s",  
        szConVarValue, szCompareValue, result ? "OnTrue" : "OnFalse"); 

	char classname[64];
	int iTarget =  GetEntPropEnt(entity, Prop_Data, "m_hTargetCBaseNPC");
	
	if (iTarget != -1)
		GetEntityClassname(iTarget, classname, sizeof(classname));
	
	DebugLog(entity, "My target: %d (%s)", iTarget, classname);
  
    FireEntityOutput(entity, result ? "OnTrue" : "OnFalse", entity, 0.0);  
}

static void Input_SetTargetCBaseNPC(int entity, int activator, int caller, int value)
{
	SetEntPropEnt(entity, Prop_Data, "m_hTargetCBaseNPC", value);
}