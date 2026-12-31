#include <sourcemod>
#include <sdktools>

public Plugin myinfo =
{
	name =			"[Black Mesa] HUD Hidden Convars",
	author =		"MyGamepedia",
	description =	"Provides console variables that allows you to change HUD related variables hidden by FCVAR_DEVELOPMENTONLY flag.",
	version =		"1.0",
	url =			""
}


new Handle:h_hud_item_bright_time
new Handle:h_hud_item_fade_time
new Handle:h_hud_item_idle_time
new Handle:h_hud_item_move_finish_time
new Handle:h_hud_post
new Handle:h_hud_post_bloom
new Handle:h_hud_post_bloom_influence
new Handle:h_hud_post_scanline_bloom_influence
new Handle:h_hud_post_scanline_influence
new Handle:h_hud_scanline_size

public void OnPluginStart()
{
	//New cvars
	h_hud_post = CreateConVar("sm_hud_post", "1.0", "Enable/disable HUD post processing (scanline and bloom).", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	h_hud_item_bright_time = CreateConVar("sm_hud_item_bright_time", "1.0", "Amount of glowing time for picked up item icon at right medium part of the screen space.", FCVAR_NOTIFY);
	h_hud_item_fade_time = CreateConVar("sm_hud_item_fade_time", "1.0", "Amount of fading time for picked up item icon at right medium part of the screen space.", FCVAR_NOTIFY);
	h_hud_item_idle_time = CreateConVar("sm_hud_item_idle_time", "3.0", "Amount of idling time for picked up item icon at right medium part of the screen space.", FCVAR_NOTIFY);
	h_hud_item_move_finish_time = CreateConVar("sm_hud_item_move_finish_time", "0.1", "Amount of moving time for picked up item icon at right medium part of the screen space.", FCVAR_NOTIFY);
	h_hud_post_bloom = CreateConVar("sm_hud_post_bloom", "4.0", "Post processing HUD bloom scale.", FCVAR_NOTIFY);
	h_hud_post_bloom_influence = CreateConVar("sm_hud_post_bloom_influence", "8.0", "Post processing HUD bloom influence.", FCVAR_NOTIFY);
	h_hud_post_scanline_bloom_influence = CreateConVar("sm_hud_post_scanline_bloom_influence", "1.0", "Post processing HUD bloom scanline influence. Only float values between 0-1 can be used.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	h_hud_post_scanline_influence = CreateConVar("sm_hud_post_scanline_influence", "0.5", "Post processing HUD scanline influence. Only float values between 0-1 can be used.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	h_hud_scanline_size = CreateConVar("sm_hud_scanline_size", "128.0", "Post processing HUD scanline size. Sets dev/hud_scanlines texture tiling value.", FCVAR_NOTIFY);
	
	//Hook changes in the console to change the values
	HookConVarChange(h_hud_post, OnConVarChanged);
	HookConVarChange(h_hud_item_bright_time, OnConVarChanged);
	HookConVarChange(h_hud_item_idle_time, OnConVarChanged);
	HookConVarChange(h_hud_item_fade_time, OnConVarChanged);
	HookConVarChange(h_hud_item_move_finish_time, OnConVarChanged);
	HookConVarChange(h_hud_post_bloom, OnConVarChanged);
	HookConVarChange(h_hud_post_bloom_influence, OnConVarChanged);
	HookConVarChange(h_hud_post_scanline_bloom_influence, OnConVarChanged);
	HookConVarChange(h_hud_post_scanline_influence, OnConVarChanged);
	HookConVarChange(h_hud_scanline_size, OnConVarChanged);
	
	AutoExecConfig(true, "bm_hudvars");
	UpdateHUDConVars();
}

public OnMapStart()
{
	UpdateHUDConVars();
}

public OnConVarChanged(Handle hConVar, const char[] strOldValue, const char[] strNewValue)
{
	UpdateHUDConVars();
}

//Update everything
UpdateHUDConVars()
{
	SetConVarFloat(FindConVar("hud_post"), GetConVarFloat(h_hud_post));
	SetConVarFloat(FindConVar("hud_item_bright_time"), GetConVarFloat(h_hud_item_bright_time));
	SetConVarFloat(FindConVar("hud_item_fade_time"), GetConVarFloat(h_hud_item_fade_time));
	SetConVarFloat(FindConVar("hud_item_idle_time"), GetConVarFloat(h_hud_item_idle_time));
	SetConVarFloat(FindConVar("hud_item_move_finish_time"), GetConVarFloat(h_hud_item_move_finish_time));
	SetConVarFloat(FindConVar("hud_post_bloom"), GetConVarFloat(h_hud_post_bloom));
	SetConVarFloat(FindConVar("hud_post_bloom_influence"), GetConVarFloat(h_hud_post_bloom_influence));
	SetConVarFloat(FindConVar("hud_post_scanline_bloom_influence"), GetConVarFloat(h_hud_post_scanline_bloom_influence));
	SetConVarFloat(FindConVar("hud_post_scanline_influence"), GetConVarFloat(h_hud_post_scanline_influence));
	SetConVarFloat(FindConVar("hud_scanline_size"), GetConVarFloat(h_hud_scanline_size));
}