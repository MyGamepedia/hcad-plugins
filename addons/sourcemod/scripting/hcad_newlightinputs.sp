#pragma semicolon 1
#pragma newdecls required
#define CBASENPC_BLACKMESA

#include <sourcemod>
#include <sdkhooks>
#include <sdktools>
#include <sdktools_functions>
#include <dhooks>
#include <cbasenpc>

#define MAX_FORMAT 256
#define MAX_KEY 32
#define MAX_VALUE 1024

#define DATA_UPDATE_CREATED 0
#define DATA_UPDATE_DATATABLE_CHANGED 1
#define NEWLIGHT_POINT_RENDER_FACE_COUNT 6

DynamicHook hkAcceptInput;
DynamicHook hkOnDataChanged;

ConVar nr_shadow_res;
ConVar nr_shadow_res_dkvk;

int g_iNewLightSpotRenderShadowRadiusOffset = -1;

int g_iNewLightPointRenderShadowRadiusOffsets[NEWLIGHT_POINT_RENDER_FACE_COUNT];

static const char g_sNewLightPointRenderShadowRadiusOffsetNames[][] =
{
	"iNewLightPointRenderShadowRadiusOneOffset",
	"iNewLightPointRenderShadowRadiusTwoOffset",
	"iNewLightPointRenderShadowRadiusThreeOffset",
	"iNewLightPointRenderShadowRadiusFourOffset",
	"iNewLightPointRenderShadowRadiusFiveOffset",
	"iNewLightPointRenderShadowRadiusSixOffset"
};

public Plugin myinfo =
{
    name = "[HCAD] More NewLight Inputs",
    author = "MyGamepedia",
    description = "[HCAD] More NewLight Inputs",
    version = "1.1.0",
    url = ""
};

//-----------------------------------------------------------------------------
// Purpose: Copy from SourceCoop, used to hook virtual methods.
//-----------------------------------------------------------------------------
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
    GameData pGameConfig = LoadGameConfigFile("xenbase.games");
    if (pGameConfig == null)
    {
        SetFailState("Failed to load gamedata: xenbase.games.txt");
    }
	
	LoadDHookVirtual(pGameConfig, hkAcceptInput, "CBaseEntity::AcceptInput");
	LoadDHookVirtual(pGameConfig, hkOnDataChanged, "C_BaseEntity::OnDataChanged");
	
	g_iNewLightSpotRenderShadowRadiusOffset =
		pGameConfig.GetOffset("iNewLightSpotRenderShadowRadiusOffset");
	if (g_iNewLightSpotRenderShadowRadiusOffset < 0)
	{
		SetFailState("Missing gamedata offset: iNewLightSpotRenderShadowRadiusOffset");
	}

	for (int index = 0; index < NEWLIGHT_POINT_RENDER_FACE_COUNT; index++)
	{
		g_iNewLightPointRenderShadowRadiusOffsets[index] =
			pGameConfig.GetOffset(g_sNewLightPointRenderShadowRadiusOffsetNames[index]);
		if (g_iNewLightPointRenderShadowRadiusOffsets[index] < 0)
		{
			SetFailState("Missing gamedata offset: %s",
				g_sNewLightPointRenderShadowRadiusOffsetNames[index]);
		}
	}
	
	pGameConfig.Close();
	
	nr_shadow_res = FindConVar("nr_shadow_res");
	nr_shadow_res_dkvk = FindConVar("nr_shadow_res_dkvk");
}

//detect entity spawn and find what it is
public void OnEntityCreated(int entity, const char[] classname)
{
	if (strcmp(classname, "newlight_point", false) == 0 || strcmp(classname, "newlight_spot", false) == 0)
    {
		DHookEntity(hkAcceptInput, false, entity, _, Hook_NewLightAcceptInput);
	}
}

public void OnEntityCreatedClient(int clientEntRef, const char[] classname, Address clientAddress)
{
	if (strcmp(classname, "newlight_point", false) == 0)
	{
		DHookEntityClient(hkOnDataChanged, true, clientEntRef, _, Hook_NewLightPointOnDataChanged);
	}
	else if (strcmp(classname, "newlight_spot", false) == 0)
	{
		DHookEntityClient(hkOnDataChanged, false, clientEntRef, _, Hook_NewLightSpotOnDataChanged);
	}
}

public MRESReturn Hook_NewLightAcceptInput(int _this, DHookReturn hReturn, DHookParam hParams)
{
	//skip in case if input name is nullprt
	if (DHookIsNullParam(hParams, 1))
	{
		return MRES_Ignored;
	}

	//get input name
	char szInputName[MAX_FORMAT];
	DHookGetParamString(hParams, 1, szInputName, sizeof(szInputName));
	
	//==================================================
	//SetShadowRadius input (CUSTOM INPUT), sets given ShadowRadiusValue
	//==================================================
	if (strcmp(szInputName, "SetShadowRadius", false) == 0)
	{
		//get input param to define ShadowRadiusValue
		char szParam[MAX_FORMAT];
		DHookGetParamObjectPtrString(hParams, 4, 0, ObjectValueType_String, szParam, sizeof(szParam));
		TrimString(szParam);
		
		float flShadowRadiusValue = StringToFloat(szParam);
		
		SetEntPropFloat(_this, Prop_Send, "m_fShadowRadius", flShadowRadiusValue);
		
		DHookSetReturn(hReturn, true);
		return MRES_Supercede;
	}
	
	return MRES_Ignored;
}

public MRESReturn Hook_NewLightPointOnDataChanged(int _this, DHookParam hParams)
{
	if (hParams.Get(1) != DATA_UPDATE_DATATABLE_CHANGED)
	{
		return MRES_Ignored;
	}
	
	int iQuality = nr_shadow_res.IntValue;
	
	if (iQuality > 3)
	{
		iQuality = 3;
	}
	else if (iQuality < 0)
	{
		iQuality = 0;
	}
	
	int iResolution = 0;
	
	if (nr_shadow_res_dkvk.BoolValue)
    {
        iResolution = 16384;
    }
	else
	{
		iResolution = 8192 >> iQuality;
	}

	CClientEntity clientEntity = CClientEntity(_this);
	float shadowRadius = clientEntity.GetPropFloat(Prop_Send, "m_fShadowRadius") / float(iResolution);

	for (int index = 0; index < NEWLIGHT_POINT_RENDER_FACE_COUNT; index++)
	{
		clientEntity.SetDataFloat(g_iNewLightPointRenderShadowRadiusOffsets[index], shadowRadius);
	}

	return MRES_Ignored;
}

public MRESReturn Hook_NewLightSpotOnDataChanged(int _this, DHookParam hParams)
{
	if (hParams.Get(1) != DATA_UPDATE_DATATABLE_CHANGED)
	{
		return MRES_Ignored;
	}

	int iQuality = nr_shadow_res.IntValue;
	
	if (iQuality > 3)
	{
		iQuality = 3;
	}
	else if (iQuality < 0)
	{
		iQuality = 0;
	}
	
	int iResolution = 0;
	
	if (nr_shadow_res_dkvk.BoolValue)
    {
        iResolution = 16384;
    }
	else
	{
		iResolution = 8192 >> iQuality;
	}

	CClientEntity clientEntity = CClientEntity(_this);
	float shadowRadius = clientEntity.GetPropFloat(Prop_Send, "m_fShadowRadius") / float(iResolution);
	
	clientEntity.SetDataFloat(g_iNewLightSpotRenderShadowRadiusOffset, shadowRadius);

	return MRES_Ignored;
}
