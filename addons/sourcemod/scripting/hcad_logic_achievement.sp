//========= HCAD =============================================================//
//
// Purpose: Adds Xenbase goals to Black Mesa's existing logic_achievement.
//
//=============================================================================//

#pragma semicolon 1
#pragma newdecls required

#define CBASENPC_BLACKMESA

#include <sourcemod>
#include <sdktools>
#include <cbasenpc>
#include <xenbase_achievements>

#define ACHIEVEMENT_CLASSNAME	"logic_achievement"
#define ACHIEVEMENT_GOAL_EVENT	"achievement_event_goal"
#define SPECIAL_GOAL_PREFIX		"goal_special_"
#define THRESHOLD_SUFFIX		"_count"

public Plugin myinfo =
{
	name = "HCAD logic_achievement",
	description = "Connects logic_achievement map I/O to Xenbase achievements",
	version = "1.2.0"
};

CEntityFactory g_hCLogicAchievementFactory;
bool g_bGoalHooked;

enum AchievementGoalType
{
	GOAL_COUNT,
	GOAL_BOOLEAN,
	GOAL_INTEGER,
	GOAL_FLOAT
};

// Keep each input's state on the stack. Manager forwards and map outputs can
// invoke another logic_achievement before the original input returns.
enum struct AchievementGoal
{
	char m_szAchievement[256];
	char m_szGoal[512];
	AchievementGoalType m_Type;
	bool m_bValue;
	int m_nValue;
	float m_flValue;
}

enum struct AchievementProgress
{
	int m_nPrevious;
	int m_nCurrent;
	int m_nGoal;
	bool m_bUnlocked;
}

//-----------------------------------------------------------------------------
// Purpose: Extend the stock factory before the map creates its entities.
//-----------------------------------------------------------------------------
public void OnPluginStart()
{
	g_hCLogicAchievementFactory = new CEntityFactory( ACHIEVEMENT_CLASSNAME, CLogicAchievement_PostConstructor );
	if ( g_hCLogicAchievementFactory == null )
	{
		SetFailState( "Could not create the logic_achievement factory." );
		return;
	}

	// Resolve the original factory before installing its replacement. Keep
	// FireEvent, OnFired, Enable, Disable and m_bDisabled on the base class.
	g_hCLogicAchievementFactory.DeriveFromClass( ACHIEVEMENT_CLASSNAME );
	g_hCLogicAchievementFactory.BeginDataMapDesc( "CLogicAchievement_Xenbase" );
	g_hCLogicAchievementFactory.DefineStringField( "m_iszAchievementName", 1, "AchievementName" );
	g_hCLogicAchievementFactory.DefineStringField( "m_iszEventGoalName", 1, "EventGoalName" );
	g_hCLogicAchievementFactory.DefineFloatField( "m_flEventGoalIncrement", 1, "EventGoalIncrement" );
	g_hCLogicAchievementFactory.DefineInputFunc( "FireEventGoal", InputFuncValueType_Void, CLogicAchievement_InputFireEventGoal );
	g_hCLogicAchievementFactory.DefineOutput( "OnFiredGoal" );
	g_hCLogicAchievementFactory.EndDataMapDesc();
	g_hCLogicAchievementFactory.Install();

	if ( !g_hCLogicAchievementFactory.IsInstalled )
	{
		SetFailState( "Could not install the logic_achievement factory." );
		return;
	}
}

//-----------------------------------------------------------------------------
// Purpose: Listen for goals while the client is loading map entities.
//-----------------------------------------------------------------------------
public void OnMapInitClient( const char[] szMapName )
{
	if ( !g_bGoalHooked )
		g_bGoalHooked = HookEventExClient( ACHIEVEMENT_GOAL_EVENT, HookEvent_AchievementEventGoal );
}

//-----------------------------------------------------------------------------
// Purpose: Handle late loads and retry if event definitions were not ready.
//-----------------------------------------------------------------------------
public void OnMapStartClient()
{
	if ( g_bGoalHooked )
		return;

	g_bGoalHooked = HookEventExClient( ACHIEVEMENT_GOAL_EVENT, HookEvent_AchievementEventGoal );
	if ( !g_bGoalHooked )
		LogError( "Cannot hook %s on the client. Check resource/ModEvents.res.", ACHIEVEMENT_GOAL_EVENT );
}

//-----------------------------------------------------------------------------
// Purpose: Stop listening before the next connection or map change.
//-----------------------------------------------------------------------------
public void OnMapEndClient()
{
	if ( g_bGoalHooked )
	{
		UnhookEventClient( ACHIEVEMENT_GOAL_EVENT, HookEvent_AchievementEventGoal );
		g_bGoalHooked = false;
	}
}

//-----------------------------------------------------------------------------
// Purpose: Establish defaults before keyvalues are parsed so an explicit zero
//          increment survives spawning and restoring the entity.
//-----------------------------------------------------------------------------
public void CLogicAchievement_PostConstructor( int iEntity )
{
	SetEntPropString( iEntity, Prop_Data, "m_iszEventGoalName", "count" );
	SetEntPropFloat( iEntity, Prop_Data, "m_flEventGoalIncrement", 1.0 );
}

//-----------------------------------------------------------------------------
// Purpose: Resolve an achievement and its goal against this process's JSON.
//          Never assume that the server and the client share a profile.
//-----------------------------------------------------------------------------
bool CLogicAchievement_ReadAchievementGoal( const char[] szName, const char[] szGoal, AchievementGoal goal )
{
	if ( !szName[0] || !szGoal[0] || strlen( szGoal ) >= sizeof( goal.m_szGoal ) )
		return false;

	// Looking up "name" also validates the entry and restores its JSON casing.
	if ( !XbAchievementManager_GetAchievementString( szName, "name", goal.m_szAchievement, sizeof( goal.m_szAchievement ) ) )
		return false;

	if ( StrEqual( szGoal, "count" ) )
	{
		goal.m_Type = GOAL_COUNT;
		strcopy( goal.m_szGoal, sizeof( goal.m_szGoal ), "count" );
		return XbAchievementManager_GetAchievementInt( szName, szGoal, goal.m_nValue );
	}

	// Hammer may specify either the full JSON key or just its suffix.
	if ( StrContains( szGoal, SPECIAL_GOAL_PREFIX ) == 0 )
	{
		if ( strlen( szGoal ) == strlen( SPECIAL_GOAL_PREFIX ) )
			return false;

		strcopy( goal.m_szGoal, sizeof( goal.m_szGoal ), szGoal );
	}
	else
	{
		if ( strlen( SPECIAL_GOAL_PREFIX ) + strlen( szGoal ) >= sizeof( goal.m_szGoal ) )
			return false;

		FormatEx( goal.m_szGoal, sizeof( goal.m_szGoal ), "%s%s", SPECIAL_GOAL_PREFIX, szGoal );
	}

	int nLength = strlen( goal.m_szGoal );

	// The companion value is the completion threshold and must stay read-only.
	if ( StrEqual( goal.m_szGoal[nLength - strlen( THRESHOLD_SUFFIX )], THRESHOLD_SUFFIX ) )
		return false;

	if ( XbAchievementManager_GetAchievementBool( szName, goal.m_szGoal, goal.m_bValue ) )
	{
		goal.m_Type = GOAL_BOOLEAN;
		return true;
	}

	char szThreshold[512];
	if ( nLength + strlen( THRESHOLD_SUFFIX ) >= sizeof( szThreshold ) )
		return false;

	FormatEx( szThreshold, sizeof( szThreshold ), "%s%s", goal.m_szGoal, THRESHOLD_SUFFIX );
	float flThreshold;
	if ( !XbAchievementManager_GetAchievementFloat( szName, szThreshold, flThreshold ) )
		return false;

	// The float getter also accepts integers. Test integers first to preserve
	// their exact values and the JSON field type on subsequent writes.
	if ( XbAchievementManager_GetAchievementInt( szName, goal.m_szGoal, goal.m_nValue ) )
	{
		goal.m_Type = GOAL_INTEGER;
		return true;
	}

	goal.m_Type = GOAL_FLOAT;
	return XbAchievementManager_GetAchievementFloat( szName, goal.m_szGoal, goal.m_flValue );
}

//-----------------------------------------------------------------------------
// Purpose: Apply a signed delta in the goal's own type. A successful setter
//          alone cannot distinguish a repeated value from an actual change.
//-----------------------------------------------------------------------------
bool ChangeGoalValue( const AchievementGoal goal, float flIncrement )
{
	// Reject zero, infinity and NaN before interpreting the sign as a bool.
	if ( flIncrement == 0.0 || ( view_as<int>( flIncrement ) & 0x7F800000 ) == 0x7F800000 )
		return false;

	if ( goal.m_Type == GOAL_BOOLEAN )
	{
		bool bValue = flIncrement > 0.0;
		if ( bValue == goal.m_bValue )
			return false;

		return XbAchievementManager_SetAchievementBool( goal.m_szAchievement, goal.m_szGoal, bValue );
	}

	if ( goal.m_Type == GOAL_FLOAT )
	{
		float flValue = goal.m_flValue + flIncrement;
		if ( flValue == goal.m_flValue )
			return false;

		return XbAchievementManager_SetAchievementFloat( goal.m_szAchievement, goal.m_szGoal, flValue );
	}

	// Truncate toward zero. Both the signed delta and its magnitude must fit
	// in a cell because the manager takes a positive amount for decrements.
	if ( flIncrement >= 2147483648.0 || flIncrement <= -2147483648.0 )
		return false;

	int nDelta = RoundToZero( flIncrement );
	if ( nDelta == 0 )
		return false;

	if ( goal.m_Type == GOAL_COUNT )
	{
		if ( nDelta > 0 )
			return XbAchievementManager_IncrementAchievement( goal.m_szAchievement, nDelta );

		return XbAchievementManager_DecrementAchievement( goal.m_szAchievement, -nDelta );
	}

	// Reject signed overflow instead of wrapping across the goal threshold.
	int nValue = goal.m_nValue + nDelta;
	if ( ( nDelta > 0 && nValue < goal.m_nValue ) || ( nDelta < 0 && nValue > goal.m_nValue ) )
		return false;

	return XbAchievementManager_SetAchievementInt( goal.m_szAchievement, goal.m_szGoal, nValue );
}

//-----------------------------------------------------------------------------
// Purpose: Snapshot aggregate progress around a successful Xenbase save.
//          A special field can change before it crosses its threshold.
//-----------------------------------------------------------------------------
bool UpdateAchievement( const AchievementGoal goal, float flIncrement, AchievementProgress progress )
{
	if ( !XbAchievementManager_CanEarnAchievements() )
		return false;

	progress.m_nPrevious = XbAchievementManager_GetAchievementCount( goal.m_szAchievement );
	if ( progress.m_nPrevious < 0 || !ChangeGoalValue( goal, flIncrement ) )
		return false;

	// Xenbase rejects every write to an already unlocked achievement. An
	// unlocked result after this save therefore represents a new award.
	progress.m_nCurrent = XbAchievementManager_GetAchievementCount( goal.m_szAchievement );
	progress.m_nGoal = XbAchievementManager_GetAchievementGoal( goal.m_szAchievement );
	progress.m_bUnlocked = XbAchievementManager_IsAchievementUnlocked( goal.m_szAchievement );
	return progress.m_nCurrent >= 0 && progress.m_nGoal >= 0;
}

//-----------------------------------------------------------------------------
// Purpose: Notify local listeners in progress-then-unlock order. Neither
//          notification may be sent back through the server event path.
//-----------------------------------------------------------------------------
void FireClientAchievementEvents( const char[] szAchievement, const AchievementProgress progress, int iPlayer )
{
	Event hProgress = CreateEvent( "achievement_incremented", true );
	if ( hProgress != null )
	{
		hProgress.SetString( "achievement_name", szAchievement );
		hProgress.SetInt( "player", iPlayer );
		hProgress.SetFloat( "prv_val", float( progress.m_nPrevious ) );
		hProgress.SetFloat( "cur_val", float( progress.m_nCurrent ) );
		hProgress.SetFloat( "max_val", float( progress.m_nGoal ) );
		hProgress.FireClient();
	}

	if ( !progress.m_bUnlocked )
		return;

	Event hUnlock = CreateEvent( "achievement_unlocked", true );
	if ( hUnlock != null )
	{
		hUnlock.SetInt( "player", iPlayer );
		hUnlock.SetString( "achievement", szAchievement );
		hUnlock.FireClient();
	}
}

//-----------------------------------------------------------------------------
// Purpose: Commit the delta only to the profile of the addressed client.
//-----------------------------------------------------------------------------
public void HookEvent_AchievementEventGoal( Event hEvent, const char[] szEventName, bool bDontBroadcast )
{
	int iPlayer = hEvent.GetInt( "player" );
	if ( iPlayer <= 0 || iPlayer != GetLocalPlayerClient() )
		return;

	char szName[260], szGoal[516];
	hEvent.GetString( "achievement", szName, sizeof( szName ) );
	hEvent.GetString( "goal", szGoal, sizeof( szGoal ) );

	// The packet carries a delta. Use the local type, previous value and
	// completion threshold, even if the server has already unlocked the entry.
	AchievementGoal goal;
	if ( !CLogicAchievement_ReadAchievementGoal( szName, szGoal, goal ) )
		return;

	AchievementProgress progress;
	if ( UpdateAchievement( goal, hEvent.GetFloat( "increment" ), progress ) )
		FireClientAchievementEvents( goal.m_szAchievement, progress, iPlayer );
}

//-----------------------------------------------------------------------------
// Purpose: Validate map I/O against the server's definitions and broadcast a
//          goal request without changing the server's achievement progress.
//-----------------------------------------------------------------------------
public void CLogicAchievement_InputFireEventGoal( int iEntity, int iActivator, int iCaller )
{
	if ( GetEntProp( iEntity, Prop_Data, "m_bDisabled" ) )
		return;

	// Leave room for one extra UTF-8 character so an oversized key cannot
	// accidentally match a shorter name when the engine copies it.
	char szName[260], szGoal[516];
	GetEntPropString( iEntity, Prop_Data, "m_iszAchievementName", szName, sizeof( szName ) );
	GetEntPropString( iEntity, Prop_Data, "m_iszEventGoalName", szGoal, sizeof( szGoal ) );

	AchievementGoal goal;
	if ( !CLogicAchievement_ReadAchievementGoal( szName, szGoal, goal ) )
		return;

	// Preserve the map activator. Zero addresses no player in multiplayer.
	int iPlayer = EntRefToEntIndex( iActivator );
	if ( iPlayer < 1 || iPlayer > MaxClients || !IsClientInGame( iPlayer ) )
		iPlayer = ( MaxClients == 1 ) ? 1 : 0;

	// Capture all fields before output handlers can modify or remove the entity.
	float flIncrement = GetEntPropFloat( iEntity, Prop_Data, "m_flEventGoalIncrement" );
	FireEntityOutput( iEntity, "OnFiredGoal", iActivator );

	Event hGoal = CreateEvent( ACHIEVEMENT_GOAL_EVENT, true );
	if ( hGoal == null )
	{
		LogError( "Cannot create %s. Check resource/ModEvents.res.", ACHIEVEMENT_GOAL_EVENT );
		return;
	}

	hGoal.SetString( "achievement", goal.m_szAchievement );
	hGoal.SetString( "goal", goal.m_szGoal );
	hGoal.SetFloat( "increment", flIncrement );
	hGoal.SetInt( "player", iPlayer );
	hGoal.Fire();
}
