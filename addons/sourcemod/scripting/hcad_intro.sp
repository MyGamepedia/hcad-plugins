#include <sourcemod>
#include <webmplayer>

//-----------------------------------------------------------------------------
// Purpose: Queue the blocking, skippable intro outside the SourcePawn watchdog.
//-----------------------------------------------------------------------------
public void OnSourceModEngineReady()
{
	ServerCommand( "playwebmvideo media/intro.webm 1 1 0 0 1 1 1 1" );
}