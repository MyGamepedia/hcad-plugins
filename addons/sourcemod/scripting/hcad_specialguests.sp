#pragma semicolon 1    
#pragma newdecls required    
#pragma dynamic 131072
    
#include <sourcemod>  
#include <sdkhooks>
#include <sdktools>    
#include <KyleSanderson/SteamWorks>    
#include <mygamepedia/playerinfotable>
  




// Uncomment to use sv_hcad_user_guestnum as a manual debug selector.
//#define HCAD_SPECIAL_GUESTS_DEBUG
// Uncomment to override real engine SteamID64 with sv_hcad_user_steamid64_debug.
//#define HCAD_SPECIAL_GUESTS_DEBUG2
// Uncomment to use sv_hcad_user_guestnum as a manual debug selector.
// In this mode SteamID64 matching will not overwrite sv_hcad_user_guestnum.
//#define HCAD_SPECIAL_GUESTS_DEBUG

bool g_bLoaded = false; //load only once
bool g_bWaitingForSteamAccountLogged = false;
int g_iSinglePlayerIdentityAttempts = 0;

#define MAX_SINGLEPLAYER_IDENTITY_ATTEMPTS 600
#define STEAMID64_INDIVIDUAL_BASE "76561197960265728"
#define MAX_AVATAR_PROFILE_ATTEMPTS 3
#define AVATAR_PROFILE_RETRY_DELAY 1.0
#define AVATAR_HTTP_USER_AGENT "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"

ConVar sv_hcad_user_avatar_path;
ConVar sv_hcad_user_steamid64;

#if defined HCAD_SPECIAL_GUESTS_DEBUG2
ConVar sv_hcad_user_steamid64_debug;
#endif
ConVar sv_hcad_user_friendsID;
ConVar sv_hcad_user_name;
ConVar sv_hcad_user_guestnum;
ConVar sv_hcad_user_col_mainring;
ConVar sv_hcad_user_col_subrings;
ConVar sv_hcad_user_col_blckgrad;
ConVar sv_hcad_user_col_usertext;
ConVar sv_hcad_user_col_gesttext;
ConVar sv_hcad_user_col_mborders;

Handle g_hCallError = null;  

ConVar g_cvSkill;
ConVar g_cvSvCheats;

char g_sCurrentSteamID64[32];

bool g_bGuestIdentityResolved = false;
bool g_bMapEffectsApplied = false;
bool g_bLuciaPunishmentPending = false;

bool g_bIsOrigCreator = false;
bool g_bIsHECUCollective = false;
bool g_bIsCrowbarCollective = false;
bool g_bIsBlackBoxGuest = false;
bool g_bIsStalkeros = false;
bool g_bIsBolloxed = false;
bool g_bIsTazik29 = false;
bool g_bIsSalo = false;
bool g_bIsNecro = false;
bool g_bIsLucia = false;
bool g_bIsNoClick = false;
bool g_bIsPoll = false;
bool g_bLockSkill = false;

#define TAZIK29_MODEL "models/props_junk/tazik29.mdl"
#define ADAMBOMB_THINK_FILE "data/hcad_think.txt"

enum Guest_t
{
	GUEST_TAZIK29 = 0,
	GUEST_STALKEROS = 1,
	GUEST_FABER = 2,
	GUEST_CYVO = 3,
	GUEST_BOLOXED = 4,
	GUEST_BLACKPRIEST = 5,
	GUEST_THEMASTER = 6,
	GUEST_HECUSOILDER = 7,
	GUEST_ADAMBOMB = 8,
	GUEST_VOID = 9,
	GUEST_HUBI = 10,
	GUEST_GOR = 11,
	GUEST_LUCIA = 12,
	GUEST_NOCLICK = 13,
	GUEST_SALO = 14,
	GUEST_NECRO = 15,
	GUEST_POLL = 16,
	GUEST_SOURCECOOPLEAD = 17,
	GUEST_HECUCOLLECTIVEMEMBER = 18,
	GUEST_BLACKBOXMEMBER = 19,
	GUEST_ORIGCREATORS = 20,
	GUEST_BLAKE = 21
}

//crowbars
char g_sCrowbarCollectiveSteamIDs[][] = {
    "76561197961102600",				//[BMS] Adam-Bomb
    "76561198041881220",				//Void-995
    "76561197967489794"					//Hubi
};

//nostalgic content
char g_sOrigCreatorsSteamIDs[][] = {
    "76561198110766640",				//Hidden
    "76561198025560622",				//blackpriest007
	"76561199580245461",				//blackbox.team (actually blackpriest007 alt account)
	"76561198349941420",				//LastZlo
    "76561198146406111"					//RimaS.SK
};

//hecu easter eggs
char g_sHECUCollectiveSteamIDs[][] = {
    "76561198249577996",				//Faber
	"76561198049257710",				//Cyvo
    "76561198161437557",				//Imperial Officer
	"76561197971619595",				//StavaasEVG
	"76561197972018075",				//Validator
	"76561198053856640",				//Citizen⁵
	"76561198050885177",				//Dr.Lee Everett
	"76561198072098435",				//ICEBIRD112
	"76561197969789250",				//UnstoppableGiant
	"76561198131663561",				//Daver.
    "76561198050127445"					//Jofoyo
};

//black boxes
char g_sBlackBoxSteamIDs[][] = {
    "76561198813787617",				//SerzHE 
    "76561198025761869",				//hazar02
	"76561199001798703"					//MNO
};

//hard mode
char g_sMultiplayerGoatsSteamIDs[][] = {
    "76561197983224468",				//ꜱ△ʟᴏ ᴘᴏᴡᴇʀ
    "76561198071553465",				//Dr.Necro
	"76561198023098849",				//Alienmario
	"76561197981106529"					//ampreeT
};

char g_sCreatorsSteamIDs[][] = {
    "76561198015495922",				//STALKEROS			- black joke
    "76561197970357445",				//Bolloxed			- no womans
    "76561198012433678",				//TaZiK29			- a lot of buckets on levels
	"76561198084645699",				//lucia				- green HEV suits, no cheats
	"76561198356280039",				//noclick			- "the sun is leaking"
	"76561198052527876",				//TheMaster974		- code jokes
	"76561198049667296",				//ЭндрюГОр			- hard mode
    "76561197961279779"					//PollL[RUS]		- hard mode lock + cwth prop
};

//hard mode
char g_sBlackMesaMilitaryCreatorsSteamIDs[][] = {
    "76561198066414125"					//H.E.C.U soldier
};

int g_iStalkerosSkins23[] = {2, 3};
int g_iStalkerosSkins13567[] = {1, 3, 5, 6, 7};
int g_iStalkerosSkins46[] = {4, 6};

char g_sStalkerosModels23[][] = {
	"worker.mdl",
	"scientist_hurt.mdl",
	"scientist.mdl",
	"masked_marine_sg.mdl",
	"masked_marine.mdl",
	"marine_sg.mdl",
	"marine.mdl",
	"guard_hurt.mdl",
	"guard.mdl",
	"cwork.mdl",
	"blackguard.mdl"
};

char g_sStalkerosModels13567[][] = {
	"scientist_hurt_02.mdl",
	"scientist_02.mdl",
	"masked_marine_02_sg.mdl",
	"masked_marine_02.mdl",
	"marine_02_sg.mdl",
	"marine_02.mdl",
	"guard_02.mdl"
};

char g_sStalkerosModels46[][] = {
	"scientist_female.mdl"
};

//i think it's 44 in total

#define BLAKE_STEAMID64 "76561198081841934"
#define GUEST_NONE 	-1
#define GUEST_DLFT 	"-1"
#define	ID_DLFT		"-1"

bool IsSteamID64InList(const char[] steamid64, const char[][] steamIDs, int count)
{
	for (int i = 0; i < count; i++)
	{
		if (StrEqual(steamid64, steamIDs[i], false))
			return true;
	}

	return false;
}

int GetSpecialGuestType(const char[] steamid64)
{
	// Blake has a UI-only profile without the creator group's skill lock.
	if ( StrEqual( steamid64, BLAKE_STEAMID64 ) )
	{
		return view_as<int>( GUEST_BLAKE );
	}

	for (int i = 0; i < sizeof(g_sCrowbarCollectiveSteamIDs); i++)
	{
		if (!StrEqual(steamid64, g_sCrowbarCollectiveSteamIDs[i], false))
			continue;

		switch (i)
		{
			case 0: return view_as<int>(GUEST_ADAMBOMB);
			case 1: return view_as<int>(GUEST_VOID);
			case 2: return view_as<int>(GUEST_HUBI);
		}
	}

	for (int i = 0; i < sizeof(g_sOrigCreatorsSteamIDs); i++)
	{
		if (!StrEqual(steamid64, g_sOrigCreatorsSteamIDs[i], false))
			continue;

		// blackpriest007 has a dedicated enum value.
		if (i == 1)
			return view_as<int>(GUEST_BLACKPRIEST);

		// No separate enum exists for the rest of this group.
		// Use the same black/white guest theme via the generic member type.
		return view_as<int>(GUEST_BLACKBOXMEMBER);
	}

	for (int i = 0; i < sizeof(g_sHECUCollectiveSteamIDs); i++)
	{
		if (!StrEqual(steamid64, g_sHECUCollectiveSteamIDs[i], false))
			continue;

		switch (i)
		{
			case 0: return view_as<int>(GUEST_FABER);
			case 1: return view_as<int>(GUEST_CYVO);
		}

		return view_as<int>(GUEST_HECUCOLLECTIVEMEMBER);
	}

	if (IsSteamID64InList(steamid64, g_sBlackBoxSteamIDs, sizeof(g_sBlackBoxSteamIDs)))
		return view_as<int>(GUEST_BLACKBOXMEMBER);

	for (int i = 0; i < sizeof(g_sMultiplayerGoatsSteamIDs); i++)
	{
		if (!StrEqual(steamid64, g_sMultiplayerGoatsSteamIDs[i], false))
			continue;

		switch (i)
		{
			case 0: return view_as<int>(GUEST_SALO);
			case 1: return view_as<int>(GUEST_NECRO);
		}

		// No separate enum exists for Alienmario / ampreeT.
		// Use the same Multiplayer Goats color theme.
		return view_as<int>(GUEST_SALO);
	}

	for (int i = 0; i < sizeof(g_sCreatorsSteamIDs); i++)
	{
		if (!StrEqual(steamid64, g_sCreatorsSteamIDs[i], false))
			continue;

		switch (i)
		{
			case 0: return view_as<int>(GUEST_STALKEROS);
			case 1: return view_as<int>(GUEST_BOLOXED);
			case 2: return view_as<int>(GUEST_TAZIK29);
			case 3: return view_as<int>(GUEST_LUCIA);
			case 4: return view_as<int>(GUEST_NOCLICK);
			case 5: return view_as<int>(GUEST_THEMASTER);
			case 6: return view_as<int>(GUEST_GOR);
			case 7: return view_as<int>(GUEST_POLL);
		}
	}

	if (IsSteamID64InList(steamid64, g_sBlackMesaMilitaryCreatorsSteamIDs, sizeof(g_sBlackMesaMilitaryCreatorsSteamIDs)))
		return view_as<int>(GUEST_HECUSOILDER);

	return GUEST_NONE;
}

bool ShouldLockSkillForGuest(const char[] steamid64)
{
	if (IsSteamID64InList(steamid64, g_sMultiplayerGoatsSteamIDs, sizeof(g_sMultiplayerGoatsSteamIDs)))
		return true;

	if (IsSteamID64InList(steamid64, g_sBlackMesaMilitaryCreatorsSteamIDs, sizeof(g_sBlackMesaMilitaryCreatorsSteamIDs)))
		return true;

	// TheMaster974 and GOR only receive the common hard-mode effect.
	// PollL[RUS] also locks skill in addition to his map output.
	for (int i = 5; i < sizeof(g_sCreatorsSteamIDs); i++)
	{
		if (StrEqual(steamid64, g_sCreatorsSteamIDs[i], false))
			return true;
	}

	return false;
}

bool EndsWith(const char[] value, const char[] suffix)
{
	int valueLength = strlen(value);
	int suffixLength = strlen(suffix);

	if (suffixLength > valueLength)
		return false;

	return strncmp(value[valueLength - suffixLength], suffix, suffixLength, false) == 0;
}

void LockSkillIfNeeded()
{
	if (!g_bLockSkill || g_cvSkill == null)
		return;

	if (g_cvSkill.IntValue != 3)
		g_cvSkill.IntValue = 3;
}

void PunishLuciaCheatAttempt()
{
	if (!g_bIsLucia || g_bLuciaPunishmentPending)
		return;

	g_bLuciaPunishmentPending = true;

	if (g_cvSvCheats != null && g_cvSvCheats.IntValue != 0)
		g_cvSvCheats.IntValue = 0;

	ServerCommand("map hc_unseriousroom");
}

public void OnSkillChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bLockSkill && StringToInt(newValue) != 3)
		convar.IntValue = 3;
}

public void OnSvCheatsChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bIsLucia && StringToInt(newValue) != 0)
		PunishLuciaCheatAttempt();
}

int CreateGuestLogicAuto()
{
	int logicAuto = CreateEntityByName("logic_auto");
	if (logicAuto == -1)
	{
		LogError("[HCAD GUEST] Failed to create logic_auto.");
		return -1;
	}

	DispatchKeyValue(logicAuto, "spawnflags", "1");
	return logicAuto;
}

void AddLogicAutoOutput(int logicAuto, const char[] target, const char[] input)
{
	char output[256];
	FormatEx(output, sizeof(output), "OnMapSpawn %s,%s,,0,-1", target, input);
	SetVariantString(output);
	AcceptEntityInput(logicAuto, "AddOutput");
}

void SpawnGuestLogicAuto(int logicAuto)
{
	if (logicAuto == -1)
		return;

	if (!DispatchSpawn(logicAuto))
	{
		LogError("[HCAD GUEST] Failed to spawn logic_auto %d.", logicAuto);
		AcceptEntityInput(logicAuto, "Kill");
		return;
	}

	ActivateEntity(logicAuto);
}

void CreateOrigCreatorsLogicAuto()
{
	int logicAuto = CreateGuestLogicAuto();
	if (logicAuto == -1)
		return;

	if (g_bIsOrigCreator)
	{
		DispatchKeyValue(logicAuto, "OnMapSpawn", "hecteambrush,Enable,,0,-1");
		DispatchKeyValue(logicAuto, "OnMapSpawn", "hecteambrush,DisableCollision,,0,-1");
	}
	else
	{
		DispatchKeyValue(logicAuto, "OnMapSpawn", "hecteambrush,Kill,,0,-1");
	}

	SpawnGuestLogicAuto(logicAuto);
}

void CreateHECUCollectiveLogicAuto()
{
	int logicAuto = CreateGuestLogicAuto();
	if (logicAuto == -1)
		return;

	// These outputs intentionally use the entity's AddOutput input.
	if (!DispatchSpawn(logicAuto))
	{
		LogError("[HCAD GUEST] Failed to spawn HECU logic_auto %d.", logicAuto);
		AcceptEntityInput(logicAuto, "Kill");
		return;
	}

	AddLogicAutoOutput(logicAuto, "rosenburger", "Enable");
	if (StrEqual(g_sCurrentSteamID64, g_sHECUCollectiveSteamIDs[0], false))
		AddLogicAutoOutput(logicAuto, "logicrelay_deletefaber", "Trigger");

	ActivateEntity(logicAuto);
}

void CreateSingleOutputLogicAuto(const char[] target, const char[] input)
{
	int logicAuto = CreateGuestLogicAuto();
	if (logicAuto == -1)
		return;

	char output[256];
	FormatEx(output, sizeof(output), "%s,%s,,0,-1", target, input);
	DispatchKeyValue(logicAuto, "OnMapSpawn", output);
	SpawnGuestLogicAuto(logicAuto);
}

bool WriteAdamBombThinkCount(const char[] path, int count)
{
	File file = OpenFile(path, "w");
	if (file == null)
	{
		LogError("[HCAD GUEST] Could not write %s.", path);
		return false;
	}

	bool success = file.WriteLine("%d", count);
	delete file;

	if (!success)
		LogError("[HCAD GUEST] Could not save Adam-Bomb think count %d.", count);

	return success;
}

bool ReadAdamBombThinkCount(const char[] path, int &count)
{
	File file = OpenFile(path, "r");
	if (file == null)
	{
		LogError("[HCAD GUEST] Could not read %s.", path);
		return false;
	}

	char value[32];
	bool success = file.ReadLine(value, sizeof(value));
	delete file;

	if (!success)
	{
		LogError("[HCAD GUEST] Could not read Adam-Bomb think count.");
		return false;
	}

	TrimString(value);
	count = StringToInt(value);
	if (count < 0)
		count = 0;

	return true;
}

void TriggerAdamBombThinkMessage(int count)
{
	// Replace each placeholder with the final message for that visit.
	switch (count)
	{
		case 1: ServerCommand("sv_hcad_triggererror 1/4 The guy: \"Hey, LightmappedReflective is broken, could you look into this?\" Adam: \"I'm not sure what you mean... AH! The REFLECTIVE glass. No, it isn't worth our time.\" Faber: \"Hey, LightmappedReflective is broken, could you look into this?\" Adam: \"Sure!\"");
		case 2: ServerCommand("sv_hcad_triggererror 2/4 Nesrovlah: \"Will this new patch fix the bug where some enemies don't have textures if you look at then through glass?\" Adam: \"We could fix it by removing the dynamic lights from that area, but we would rather just live with the bug.\" HEY! Chetan silently fixed it! Oh... Now we wait for it's return, cuz \"we would rather just live with the bug\".");
		case 3: ServerCommand("sv_hcad_triggererror 3/4 npc_pigeon: \"What I don't rcmd is supporting devs who brush off a fatal show-stopping bug with \"can't reproduce\" without seemingly making any effort to actually reproduce it (e.g. Intrlpr crash) or track it down - which I have no rsn to believe they did, seeing as one guy on Linux was able to find the cause and fix it in less than three days without source code access , while my attempts to investigate and offers to debug the problem for CC directly received no acknowledgement.\"");
	}
}

void RunAdamBombThinkSequence()
{
	char path[PLATFORM_MAX_PATH];
	BuildPath(Path_SM, path, sizeof(path), ADAMBOMB_THINK_FILE);

	if (!FileExists(path))
	{
		if (WriteAdamBombThinkCount(path, 0))
			ServerCommand("sv_hcad_triggererror 0/4 \"That's not a bug in the process, it is a feature\" Well... I guess a game crash or soft lock is also a feature.");

		return;
	}

	int count;
	if (!ReadAdamBombThinkCount(path, count))
		return;

	// Once four numbered messages have fired, keep the file at 4 and skip.
	if (count >= 4)
		return;

	count++;
	if (!WriteAdamBombThinkCount(path, count))
		return;

	TriggerAdamBombThinkMessage(count);
}

public void Frame_ApplyGuestMapEffects(any data)
{
	if (!g_bGuestIdentityResolved || g_bMapEffectsApplied)
		return;

	g_bMapEffectsApplied = true;

	// Every user gets one of the two hecteambrush outcomes.
	CreateOrigCreatorsLogicAuto();

	if (g_bIsHECUCollective)
		CreateHECUCollectiveLogicAuto();

	if (g_bIsCrowbarCollective)
	{
		CreateSingleOutputLogicAuto("template_crowbarcollective", "ForceSpawn");

		//if (StrEqual(g_sCurrentSteamID64, g_sCrowbarCollectiveSteamIDs[0], false))
			//RunAdamBombThinkSequence();
	}

	if (g_bIsLucia)
		CreateSingleOutputLogicAuto("logicrelay_lucia", "Trigger");

	if (g_bIsNoClick)
		CreateSingleOutputLogicAuto("newlightspot_thesunisleaking", "TurnOn");

	if (g_bIsPoll)
		CreateSingleOutputLogicAuto("cwthmodels", "FireUser1");
		
	if (g_bIsSalo)
		CreateSingleOutputLogicAuto("funcbrush_powersalo", "Enable");
		
	if (g_bIsNecro)
		CreateSingleOutputLogicAuto("pointtemplate_drnecro", "ForceSpawn");

	LockSkillIfNeeded();
}

bool ModelSuffixIsInList(const char[] model, const char[][] suffixes, int count)
{
	for (int i = 0; i < count; i++)
	{
		if (EndsWith(model, suffixes[i]))
			return true;
	}

	return false;
}

int GetRandomStalkerosSkinForModel(const char[] model)
{
	if (ModelSuffixIsInList(model, g_sStalkerosModels46, sizeof(g_sStalkerosModels46)))
		return g_iStalkerosSkins46[GetRandomInt(0, sizeof(g_iStalkerosSkins46) - 1)];

	if (ModelSuffixIsInList(model, g_sStalkerosModels13567, sizeof(g_sStalkerosModels13567)))
		return g_iStalkerosSkins13567[GetRandomInt(0, sizeof(g_iStalkerosSkins13567) - 1)];

	if (ModelSuffixIsInList(model, g_sStalkerosModels23, sizeof(g_sStalkerosModels23)))
		return g_iStalkerosSkins23[GetRandomInt(0, sizeof(g_iStalkerosSkins23) - 1)];

	return -1;
}

void SetRandomStalkerosSkinForModel(int entity, const char[] model)
{
	int skin = GetRandomStalkerosSkinForModel(model);
	if (skin == -1)
		return;

	SetEntProp(entity, Prop_Send, "m_nSkin", skin);
}

public void Hook_BlackBoxPropSpawnPost(int entity)
{
	char model[PLATFORM_MAX_PATH];
	GetEntPropString(entity, Prop_Data, "m_ModelName", model, sizeof(model));

	if (strncmp(model, "models/props_generic/crate", 26, false) == 0 && GetRandomInt(0, 1) == 1)
		DispatchKeyValue(entity, "rendercolor", "45 45 45");
}

public void Hook_StalkerosHumanSpawnPost(int entity)
{
	//needed due to character system
	RequestFrame(Frame_SetStalkerosHumanSkin, EntIndexToEntRef(entity));
}

public void Hook_StalkerosModelSpawnPost(int entity)
{
	//needed due to character system
	RequestFrame(Frame_SetStalkerosHumanModelSkin, EntIndexToEntRef(entity));
}

void SetStalkerosSkinFromFrame(int entityRef, bool requireHumanModelPrefix)
{
	int entity = EntRefToEntIndex(entityRef);
	if (entity == INVALID_ENT_REFERENCE || !IsValidEntity(entity))
		return;

	char model[PLATFORM_MAX_PATH];
	GetEntPropString(entity, Prop_Data, "m_ModelName", model, sizeof(model));

	if (requireHumanModelPrefix && strncmp(model, "models/humans/", strlen("models/humans/"), false) != 0)
		return;

	SetRandomStalkerosSkinForModel(entity, model);
}

public void Frame_SetStalkerosHumanSkin(int entityRef)
{
	SetStalkerosSkinFromFrame(entityRef, false);
}

public void Frame_SetStalkerosHumanModelSkin(int entityRef)
{
	SetStalkerosSkinFromFrame(entityRef, true);
}

public void Hook_BolloxedFemaleScientistSpawnPost(int entity)
{
	AcceptEntityInput(entity, "Kill");
}

public void Hook_BolloxedGenericActorSpawn(int entity)
{
	char model[PLATFORM_MAX_PATH];
	GetEntPropString(entity, Prop_Data, "m_ModelName", model, sizeof(model));
	if (!StrEqual(model, "models/humans/scientist_female.mdl", false))
		return;

	char targetName[128];
	GetEntPropString(entity, Prop_Data, "m_iName", targetName, sizeof(targetName));

	if (StrEqual(targetName, "SCI12_GmanRoom", false) || StrEqual(targetName, "SC2", false))
	{
		PrecacheModel("models/humans/scientist.mdl", true);
		SetEntityModel(entity, "models/humans/scientist.mdl");
	}
	else
	{
		AcceptEntityInput(entity, "Kill");
	}
}

public void Frame_ReplaceTazikTeleport(int entityRef)
{
	int entity = EntRefToEntIndex(entityRef);
	if (entity == INVALID_ENT_REFERENCE || !IsValidEntity(entity))
		return;

	char targetName[128];
	GetEntPropString(entity, Prop_Data, "m_iName", targetName, sizeof(targetName));
	if (!StrEqual(targetName, "infotarget_tz29", false))
		return;

	float origin[3];
	float angles[3];
	GetEntPropVector(entity, Prop_Data, "m_vecAbsOrigin", origin);
	GetEntPropVector(entity, Prop_Data, "m_angAbsRotation", angles);
	AcceptEntityInput(entity, "Kill");

	PrecacheModel(TAZIK29_MODEL, true);

	int prop = CreateEntityByName("prop_physics");
	if (prop == -1)
	{
		LogError("[HCAD GUEST] Failed to create TaZiK29 prop_physics.");
		return;
	}

	DispatchKeyValue(prop, "model", TAZIK29_MODEL);
	DispatchKeyValueVector(prop, "origin", origin);
	DispatchKeyValueVector(prop, "angles", angles);

	if (!DispatchSpawn(prop))
	{
		LogError("[HCAD GUEST] Failed to spawn TaZiK29 prop_physics %d.", prop);
		return;
	}

	ActivateEntity(prop);
}

void ConfigureGuestGameplay(const char[] steamid64)
{
	strcopy(g_sCurrentSteamID64, sizeof(g_sCurrentSteamID64), steamid64);
	g_bGuestIdentityResolved = true;

	g_bIsOrigCreator = IsSteamID64InList(steamid64, g_sOrigCreatorsSteamIDs, sizeof(g_sOrigCreatorsSteamIDs));
	g_bIsHECUCollective = IsSteamID64InList(steamid64, g_sHECUCollectiveSteamIDs, sizeof(g_sHECUCollectiveSteamIDs));
	g_bIsCrowbarCollective = IsSteamID64InList(steamid64, g_sCrowbarCollectiveSteamIDs, sizeof(g_sCrowbarCollectiveSteamIDs));
	g_bIsBlackBoxGuest = IsSteamID64InList(steamid64, g_sBlackBoxSteamIDs, sizeof(g_sBlackBoxSteamIDs));
	g_bIsStalkeros = StrEqual(steamid64, g_sCreatorsSteamIDs[0], false);
	g_bIsBolloxed = StrEqual(steamid64, g_sCreatorsSteamIDs[1], false);
	g_bIsTazik29 = StrEqual(steamid64, g_sCreatorsSteamIDs[2], false);
	g_bIsLucia = StrEqual(steamid64, g_sCreatorsSteamIDs[3], false);
	g_bIsNoClick = StrEqual(steamid64, g_sCreatorsSteamIDs[4], false);
	g_bIsPoll = StrEqual(steamid64, g_sCreatorsSteamIDs[7], false);
	g_bLockSkill = ShouldLockSkillForGuest(steamid64);
	g_bIsSalo = StrEqual(steamid64, g_sMultiplayerGoatsSteamIDs[0], false);
	g_bIsNecro = StrEqual(steamid64, g_sMultiplayerGoatsSteamIDs[1], false);

	if (g_bIsTazik29)
		PrecacheModel(TAZIK29_MODEL, true);

	if (g_bIsBolloxed)
		PrecacheModel("models/humans/scientist.mdl", true);

	LockSkillIfNeeded();
	RequestFrame(Frame_ApplyGuestMapEffects);
}

public void OnEntityCreated(int entity, const char[] classname)
{
	if (!g_bGuestIdentityResolved)
		return;

	if (g_bIsBlackBoxGuest && StrEqual(classname, "prop_physics", false))
		SDKHook(entity, SDKHook_SpawnPost, Hook_BlackBoxPropSpawnPost);

	if (g_bIsStalkeros)
	{
		if (strncmp(classname, "npc_human", strlen("npc_human"), false) == 0)
			SDKHook(entity, SDKHook_SpawnPost, Hook_StalkerosHumanSpawnPost);
		else if (strncmp(classname, "prop_ragdoll", strlen("prop_ragdoll"), false) == 0
			  || strncmp(classname, "generic_actor", strlen("generic_actor"), false) == 0)
			SDKHook(entity, SDKHook_SpawnPost, Hook_StalkerosModelSpawnPost);
	}

	if (g_bIsBolloxed)
	{
		if (StrEqual(classname, "npc_human_scientist_female", false))
			SDKHook(entity, SDKHook_SpawnPost, Hook_BolloxedFemaleScientistSpawnPost);
		else if (StrEqual(classname, "generic_actor", false))
			SDKHook(entity, SDKHook_Spawn, Hook_BolloxedGenericActorSpawn);
	}

	if (g_bIsTazik29 && StrEqual(classname, "point_teleport", false))
		RequestFrame(Frame_ReplaceTazikTeleport, EntIndexToEntRef(entity));
}

void SetUserProfileColors(const char[] mainRing,
						  const char[] subRings,
						  const char[] blackGradient,
						  const char[] userText,
						  const char[] guestText,
						  const char[] mainBorders)
{
	SetConVarString(sv_hcad_user_col_mainring, mainRing);
	SetConVarString(sv_hcad_user_col_subrings, subRings);
	SetConVarString(sv_hcad_user_col_blckgrad, blackGradient);
	SetConVarString(sv_hcad_user_col_usertext, userText);
	SetConVarString(sv_hcad_user_col_gesttext, guestText);
	SetConVarString(sv_hcad_user_col_mborders, mainBorders);
}

void ApplyGuestProfileColors(int guest)
{
	switch (guest)
	{
		case GUEST_BLAKE:
		{
			SetUserProfileColors(
				"#FFD700", // Main ring and glow
				"#000000", // Inner and outer rings
				"#292929", // Profile background
				"#FFD700", // Name and message
				"#FFD700", // Special guest label
				"#292929"  // Background edges
			);
		}

		case GUEST_TAZIK29,
			 GUEST_HECUSOILDER,
			 GUEST_BOLOXED,
			 GUEST_LUCIA,
			 GUEST_POLL:
		{
			SetUserProfileColors(
				"#006400", // dark green
				"#FFD700", // red
				"#353A27",
				"#ffffff", // white
				"#FFD700", // gold
				"#1B1D14"
			);
		}

		case GUEST_STALKEROS,
			 GUEST_SOURCECOOPLEAD,
			 GUEST_THEMASTER,
			 GUEST_NOCLICK:
		{
			SetUserProfileColors(
				"#AA6161",
				"#49565E",
				"#222235",
				"#ffffff", // white
				"#ff0000", // red
				"#49565E"
			);
		}

		case GUEST_FABER,
			 GUEST_CYVO,
			 GUEST_HECUCOLLECTIVEMEMBER:
		{
			SetUserProfileColors(
				"#5E97C2",
				"#0960A0",
				"#5a8f87",
				"#FFD700", // black
				"#ffae00", // black
				"#0960A0"
			);
		}

		case GUEST_BLACKBOXMEMBER,
			 GUEST_ORIGCREATORS,
			 GUEST_BLACKPRIEST:
		{
			SetUserProfileColors(
				"#ffffff", // white
				"#878787",
				"#000000", // black
				"#e0e0e0",
				"#ffffff", // white
				"#878787"
			);
		}

		case GUEST_ADAMBOMB,
			 GUEST_VOID,
			 GUEST_HUBI:
		{
			SetUserProfileColors(
				"#E67E22",
				"#ffffff", // white
				"#E37125",
				"#ffffff", // white
				"#ffffff", // white
				"#D4D3D8"
			);
		}

		case GUEST_SALO,
			 GUEST_NECRO:
		{
			SetUserProfileColors(
				"#E00661",
				"#D4D3D8",
				"#FE7644",
				"#fc90fb", // white
				"#FFD700", // gold
				"#C78462"
			);
		}

		default:
		{
			// Default theme for unknown users, GUEST_GOR, and any guest type
			// without a custom color set.
			SetUserProfileColors(
				"#00af00",
				"#FFD700",
				"#000000",
				"#ffffff",
				"#ffffff",
				"#00af00"
			);
		}
	}
}
#if defined HCAD_SPECIAL_GUESTS_DEBUG2
bool GetSpecialGuestDebugName(const char[] steamid64, char[] buffer, int maxlen)
{
	if ( StrEqual( steamid64, BLAKE_STEAMID64 ) )
	{
		strcopy( buffer, maxlen, "blake" );
		return true;
	}

	if (StrEqual(steamid64, "76561197961102600", false)) { strcopy(buffer, maxlen, "Adam-Bomb"); return true; }
	if (StrEqual(steamid64, "76561198041881220", false)) { strcopy(buffer, maxlen, "Void-995"); return true; }
	if (StrEqual(steamid64, "76561197967489794", false)) { strcopy(buffer, maxlen, "Hubi"); return true; }

	if (StrEqual(steamid64, "76561198110766640", false)) { strcopy(buffer, maxlen, "Hidden"); return true; }
	if (StrEqual(steamid64, "76561198025560622", false)) { strcopy(buffer, maxlen, "blackpriest007"); return true; }
	if (StrEqual(steamid64, "76561198349941420", false)) { strcopy(buffer, maxlen, "LastZlo"); return true; }
	if (StrEqual(steamid64, "76561198146406111", false)) { strcopy(buffer, maxlen, "RimaS.SK"); return true; }

	if (StrEqual(steamid64, "76561198249577996", false)) { strcopy(buffer, maxlen, "Faber"); return true; }
	if (StrEqual(steamid64, "76561198049257710", false)) { strcopy(buffer, maxlen, "Cyvo"); return true; }
	if (StrEqual(steamid64, "76561198161437557", false)) { strcopy(buffer, maxlen, "Imperial Officer"); return true; }
	if (StrEqual(steamid64, "76561197971619595", false)) { strcopy(buffer, maxlen, "StavaasEVG"); return true; }
	if (StrEqual(steamid64, "76561197972018075", false)) { strcopy(buffer, maxlen, "Validator"); return true; }
	if (StrEqual(steamid64, "76561198053856640", false)) { strcopy(buffer, maxlen, "Citizen5"); return true; }
	if (StrEqual(steamid64, "76561198050885177", false)) { strcopy(buffer, maxlen, "Dr.Lee Everett"); return true; }
	if (StrEqual(steamid64, "76561198072098435", false)) { strcopy(buffer, maxlen, "ICEBIRD112"); return true; }
	if (StrEqual(steamid64, "76561197969789250", false)) { strcopy(buffer, maxlen, "UnstoppableGiant"); return true; }
	if (StrEqual(steamid64, "76561198131663561", false)) { strcopy(buffer, maxlen, "Daver"); return true; }
	if (StrEqual(steamid64, "76561198050127445", false)) { strcopy(buffer, maxlen, "Jofoyo"); return true; }

	if (StrEqual(steamid64, "76561198813787617", false)) { strcopy(buffer, maxlen, "SerzHE"); return true; }
	if (StrEqual(steamid64, "76561198025761869", false)) { strcopy(buffer, maxlen, "hazar02"); return true; }
	if (StrEqual(steamid64, "76561199001798703", false)) { strcopy(buffer, maxlen, "MNO"); return true; }

	if (StrEqual(steamid64, "76561197983224468", false)) { strcopy(buffer, maxlen, "ꜱ△ʟᴏ ᴘᴏᴡᴇʀ"); return true; }
	if (StrEqual(steamid64, "76561198071553465", false)) { strcopy(buffer, maxlen, "Dr.Necro"); return true; }
	if (StrEqual(steamid64, "76561198023098849", false)) { strcopy(buffer, maxlen, "Alienmario"); return true; }
	if (StrEqual(steamid64, "76561197981106529", false)) { strcopy(buffer, maxlen, "ampreeT"); return true; }

	if (StrEqual(steamid64, "76561198015495922", false)) { strcopy(buffer, maxlen, "STALKEROS"); return true; }
	if (StrEqual(steamid64, "76561197970357445", false)) { strcopy(buffer, maxlen, "Bolloxed"); return true; }
	if (StrEqual(steamid64, "76561198012433678", false)) { strcopy(buffer, maxlen, "Tazik29"); return true; }
	if (StrEqual(steamid64, "76561198084645699", false)) { strcopy(buffer, maxlen, "lucia"); return true; }
	if (StrEqual(steamid64, "76561198356280039", false)) { strcopy(buffer, maxlen, "noclick"); return true; }
	if (StrEqual(steamid64, "76561198052527876", false)) { strcopy(buffer, maxlen, "TheMaster974"); return true; }
	if (StrEqual(steamid64, "76561198049667296", false)) { strcopy(buffer, maxlen, "GOR"); return true; }
	if (StrEqual(steamid64, "76561197961279779", false)) { strcopy(buffer, maxlen, "PollL[RUS]"); return true; }

	if (StrEqual(steamid64, "76561198066414125", false)) { strcopy(buffer, maxlen, "HECU Soldier"); return true; }

	return false;
}
#endif



public void OnGuestNumChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
#if defined HCAD_SPECIAL_GUESTS_DEBUG
	int guest = convar.IntValue;

	ApplyGuestProfileColors(guest);
	PrintToServer("[HCAD AVATAR] Debug guest type changed: %d", guest);
#endif
}

public void OnMapStart()
{
	g_bMapEffectsApplied = false;
	g_bLuciaPunishmentPending = false;

	if (!g_bLoaded)
	{
		g_iSinglePlayerIdentityAttempts = 0;
		g_bWaitingForSteamAccountLogged = false;
		RequestFrame(Frame_LoadSinglePlayerIdentity);
	}

	if (g_bIsTazik29)
		PrecacheModel(TAZIK29_MODEL, true);

	if (g_bIsBolloxed)
		PrecacheModel("models/humans/scientist.mdl", true);

	LockSkillIfNeeded();
	RequestFrame(Frame_ApplyGuestMapEffects);
}
    
public Plugin myinfo = {    
    name    = "Special Guests",    
    author  = "MyGamepedia",    
    version = "1.0",    
    url     = ""    
};

//-----------------------------------------------------------------------------
// Purpose: Preper SDKCalls.
//-----------------------------------------------------------------------------
void InitSDKCalls(GameData hGameConfig)
{
	StartPrepSDKCall(SDKCall_Static);  
	if (!PrepSDKCall_SetFromConf(hGameConfig, SDKConf_Address, "Error"))  
		SetFailState("Failed to find Error address via IAT.");  
	PrepSDKCall_AddParameter(SDKType_String, SDKPass_Pointer);  
	g_hCallError = EndPrepSDKCall(); 
  
    if (g_hCallError == null)  
        SetFailState("EndPrepSDKCall failed for Error.");  
}
  
public void OnPluginStart()  
{
    GameData gameConfig = LoadGameConfigFile("xenbase.games");
    if (gameConfig == null)
    {
        SetFailState("Failed to load gamedata: xenbase.games.txt");
    }

    InitSDKCalls(gameConfig);
	
	delete gameConfig;
	
    sv_hcad_user_avatar_path = CreateConVar("sv_hcad_user_avatar_path", "", "Full path to the last downloaded user avatar.");  
    sv_hcad_user_steamid64 = CreateConVar("sv_hcad_user_steamid64", "", "SteamID64 of the last processed user.");  
    
#if defined HCAD_SPECIAL_GUESTS_DEBUG2
	sv_hcad_user_steamid64_debug = CreateConVar("sv_hcad_user_steamid64_debug", ID_DLFT, "Debug override SteamID64 for special guest testing.");
#endif

	sv_hcad_user_friendsID = CreateConVar("sv_hcad_user_friendsID", "", "32-bit Steam Account ID of the last processed user.");  
    sv_hcad_user_name = CreateConVar("sv_hcad_user_name", "", "Steam display name of the last processed user.");
	sv_hcad_user_guestnum = CreateConVar("sv_hcad_user_guestnum", GUEST_DLFT, "Guest type value.");
	
	sv_hcad_user_guestnum.AddChangeHook(OnGuestNumChanged);
	sv_hcad_user_col_mainring = CreateConVar("sv_hcad_user_col_mainring", "#00af00", "Main circle color.");
	sv_hcad_user_col_subrings = CreateConVar("sv_hcad_user_col_subrings", "#FFD700", "Frame circles color.");
	sv_hcad_user_col_blckgrad = CreateConVar("sv_hcad_user_col_blckgrad", "#000000", "Main gradient color.");
	sv_hcad_user_col_usertext = CreateConVar("sv_hcad_user_col_usertext", "#ffffff", "Text color.");
	sv_hcad_user_col_gesttext = CreateConVar("sv_hcad_user_col_gesttext", "#ffffff", "Special guest text color.");
	sv_hcad_user_col_mborders = CreateConVar("sv_hcad_user_col_mborders", "#000000", "Frame gradients color.");

	g_cvSkill = FindConVar("skill");
	if (g_cvSkill != null)
		g_cvSkill.AddChangeHook(OnSkillChanged);

	g_cvSvCheats = FindConVar("sv_cheats");
	if (g_cvSvCheats != null)
		g_cvSvCheats.AddChangeHook(OnSvCheatsChanged);

#if defined HCAD_SPECIAL_GUESTS_DEBUG
	ApplyGuestProfileColors(sv_hcad_user_guestnum.IntValue);
#endif

	RegServerCmd("sv_hcad_triggererror", Cmd_TriggerError, "Trigger tier0 Error() with a message.");
}
  
public void Frame_LoadSinglePlayerIdentity(any data)
{  
    if (g_bLoaded)  
        return;  

	if (g_iSinglePlayerIdentityAttempts++ >= MAX_SINGLEPLAYER_IDENTITY_ATTEMPTS)
	{
		LogError("[HCAD AVATAR] Local player data was not ready after %d frames.", MAX_SINGLEPLAYER_IDENTITY_ATTEMPTS);
		return;
	}

	// Black Mesa singleplayer always uses the listen-server host in slot 1.
	int client = 1;
      
    if (!SteamWorks_IsLoaded())    
    {    
        PrintToServer("[HCAD AVATAR] SteamWorks not loaded / Steam not connected!");    
        return;    
    }    
    
    PlayerInfoT info = new PlayerInfoT();    
    if (!info.Fill(client))    
    {    
        delete info;    
		RequestFrame(Frame_LoadSinglePlayerIdentity);
        return;    
    }    

	if (info.friendsID == 0)
	{
		if (!g_bWaitingForSteamAccountLogged)
		{
			g_bWaitingForSteamAccountLogged = true;
			PrintToServer("[HCAD AVATAR] PlayerInfo is present, but Steam AccountID is still 0; waiting for real Steam data.");
		}

		delete info;
		RequestFrame(Frame_LoadSinglePlayerIdentity);
		return;
	}
    
    char steamid64[32];    
    if (!info.GetSteamID64String(steamid64, sizeof(steamid64))
		|| steamid64[0] == '\0'
		|| StrEqual(steamid64, STEAMID64_INDIVIDUAL_BASE, false))
    {    
        delete info;    
		RequestFrame(Frame_LoadSinglePlayerIdentity);
        return;    
    }  

#if defined HCAD_SPECIAL_GUESTS_DEBUG2
    bool bDebugSteamID64Override = false;
    char debugSteamID64[32];
    if (sv_hcad_user_steamid64_debug != null)
    {
        GetConVarString(sv_hcad_user_steamid64_debug, debugSteamID64, sizeof(debugSteamID64));
        TrimString(debugSteamID64);

        if (debugSteamID64[0] != '\0')
        {
            strcopy(steamid64, sizeof(steamid64), debugSteamID64);
            bDebugSteamID64Override = true;
            PrintToServer("[HCAD AVATAR] Debug2 enabled. Using debug SteamID64: %s", steamid64);
        }
        else
        {
            PrintToServer("[HCAD AVATAR] Debug2 enabled, but sv_hcad_user_steamid64_debug is empty. Using real SteamID64: %s", steamid64);
        }
    }
#endif
  
    // Save friendsID before deleting info  
    char friendsIDStr[16];  
    IntToString(info.friendsID, friendsIDStr, sizeof(friendsIDStr));  

	char name[MAX_NAME_LENGTH];
	info.GetName(name, sizeof(name));
  
    delete info;    
	g_bLoaded = true;
    
    PrintToServer("[HCAD AVATAR] SteamID64: %s", steamid64);    

#if defined HCAD_SPECIAL_GUESTS_DEBUG2
    if (bDebugSteamID64Override)
    {
        char debugName[MAX_NAME_LENGTH];
        if (GetSpecialGuestDebugName(steamid64, debugName, sizeof(debugName)))
        {
            strcopy(name, sizeof(name), debugName);
            PrintToServer("[HCAD AVATAR] Debug2 enabled. Using debug name: %s", name);
        }
        else
        {
            strcopy(name, sizeof(name), steamid64);
            PrintToServer("[HCAD AVATAR] Debug2 enabled. Unknown debug name, using SteamID64 as name: %s", name);
        }
    }
#endif

    ReplaceString(name, sizeof(name), "/",  "_");    
    ReplaceString(name, sizeof(name), "\\", "_");    
    ReplaceString(name, sizeof(name), ":",  "_");    
    ReplaceString(name, sizeof(name), "*",  "_");    
    ReplaceString(name, sizeof(name), "?",  "_");    
    ReplaceString(name, sizeof(name), "\"", "_");    
    ReplaceString(name, sizeof(name), "<",  "_");    
    ReplaceString(name, sizeof(name), ">",  "_");    
    ReplaceString(name, sizeof(name), "|",  "_");    
  
    // Set ConVars now that we have all the info.  
    // sv_hcad_user_avatar_path is set later in OnAvatarDownloaded.  
    SetConVarString(sv_hcad_user_steamid64, steamid64);  
    SetConVarString(sv_hcad_user_friendsID, friendsIDStr);  
    SetConVarString(sv_hcad_user_name,      name);  
	ConfigureGuestGameplay(steamid64);
    
    

#if defined HCAD_SPECIAL_GUESTS_DEBUG
	int guest = sv_hcad_user_guestnum.IntValue;
	PrintToServer("[HCAD AVATAR] Debug mode enabled. Using manual guest type: %d", guest);
#else
	int guest = GetSpecialGuestType(steamid64);
	SetConVarInt(sv_hcad_user_guestnum, guest);
	PrintToServer("[HCAD AVATAR] Guest type: %d", guest);
#endif

	ApplyGuestProfileColors(guest);

	SetConVarString(sv_hcad_user_avatar_path, "");
	SendAvatarProfileRequest(steamid64, name, 1);
}  
    
void WriteAvatarProfileContext(DataPack dp, const char[] name, const char[] steamid64, int attempt)
{
	dp.WriteString(name);
	dp.WriteString(steamid64);
	dp.WriteCell(attempt);
}

void ReadAvatarProfileContext(DataPack dp, char[] name, int nameLength,
							  char[] steamid64, int steamidLength, int &attempt)
{
	dp.Reset();
	dp.ReadString(name, nameLength);
	dp.ReadString(steamid64, steamidLength);
	attempt = dp.ReadCell();
}

bool ExtractTextAfterToken(const char[] source, const char[] token,
						   char terminator, char[] output, int outputLength)
{
	int pos = StrContains(source, token, false);
	if (pos == -1)
		return false;

	pos += strlen(token);
	int written = 0;

	while (source[pos] != terminator && source[pos] != '\0' && written < outputLength - 1)
		output[written++] = source[pos++];

	output[written] = '\0';
	return written > 0;
}

bool ExtractAvatarUrlFromXml(const char[] body, char[] avatarUrl, int avatarUrlLength)
{
	if (ExtractTextAfterToken(body, "<avatarFull><![CDATA[", ']', avatarUrl, avatarUrlLength)
		|| ExtractTextAfterToken(body, "<avatarFull>", '<', avatarUrl, avatarUrlLength))
	{
		ReplaceString(avatarUrl, avatarUrlLength, "&amp;", "&", false);
		return true;
	}

	return false;
}

void PrintAvatarResponseSnippet(const char[] body)
{
	char snippet[256];
	strcopy(snippet, sizeof(snippet), body);
	ReplaceString(snippet, sizeof(snippet), "\r", " ");
	ReplaceString(snippet, sizeof(snippet), "\n", " ");
	ReplaceString(snippet, sizeof(snippet), "\t", " ");
	PrintToServer("[HCAD AVATAR] Response starts with: %s", snippet);
}

void ScheduleAvatarProfileRetry(const char[] steamid64, const char[] name, int attempt)
{
	DataPack retryContext = new DataPack();
	WriteAvatarProfileContext(retryContext, name, steamid64, attempt);
	CreateTimer(AVATAR_PROFILE_RETRY_DELAY, Timer_RetryAvatarProfile, retryContext, TIMER_DATA_HNDL_CLOSE);

	PrintToServer("[HCAD AVATAR] Retrying Steam profile request in %.1f seconds (attempt %d/%d).",
		AVATAR_PROFILE_RETRY_DELAY, attempt, MAX_AVATAR_PROFILE_ATTEMPTS);
}

void HandleAvatarProfileFailure(const char[] steamid64, const char[] name,
								int attempt, const char[] reason)
{
	PrintToServer("[HCAD AVATAR] Steam profile attempt %d/%d failed: %s",
		attempt, MAX_AVATAR_PROFILE_ATTEMPTS, reason);

	if (attempt < MAX_AVATAR_PROFILE_ATTEMPTS)
	{
		ScheduleAvatarProfileRetry(steamid64, name, attempt + 1);
		return;
	}

	PrintToServer("[HCAD AVATAR] XML retries exhausted; trying the Steam profile HTML fallback.");
	SendAvatarHtmlRequest(steamid64, name);
}

void SendAvatarProfileRequest(const char[] steamid64, const char[] name, int attempt)
{
	DataPack context = new DataPack();
	WriteAvatarProfileContext(context, name, steamid64, attempt);

	char url[384];
	FormatEx(url, sizeof(url),
		"https://steamcommunity.com/profiles/%s/?xml=1&l=english&_hcad=%d_%d",
		steamid64, GetTime(), attempt);

	Handle request = SteamWorks_CreateHTTPRequest(k_EHTTPMethodGET, url);
	if (request == null)
	{
		delete context;
		HandleAvatarProfileFailure(steamid64, name, attempt, "could not create the HTTP request");
		return;
	}

	SteamWorks_SetHTTPRequestUserAgentInfo(request, AVATAR_HTTP_USER_AGENT);
	SteamWorks_SetHTTPRequestNetworkActivityTimeout(request, 15);
	SteamWorks_SetHTTPRequestHeaderValue(request, "Accept", "application/xml,text/xml;q=0.9,*/*;q=0.8");
	SteamWorks_SetHTTPRequestHeaderValue(request, "Cache-Control", "no-cache");

	bool contextSet = SteamWorks_SetHTTPRequestContextValue(request, context);
	bool callbackSet = contextSet && SteamWorks_SetHTTPCallbacks(request, OnSummaryReceived);
	bool sent = callbackSet && SteamWorks_SendHTTPRequest(request);

	if (!sent)
	{
		char reason[128];
		FormatEx(reason, sizeof(reason), "request setup failed (context=%d callback=%d sent=%d)",
			contextSet, callbackSet, sent);
		delete context;
		delete request;
		HandleAvatarProfileFailure(steamid64, name, attempt, reason);
		return;
	}

	PrintToServer("[HCAD AVATAR] XML profile request sent for SteamID64 %s (attempt %d/%d).",
		steamid64, attempt, MAX_AVATAR_PROFILE_ATTEMPTS);
}

public Action Timer_RetryAvatarProfile(Handle timer, any data)
{
	DataPack context = view_as<DataPack>(data);
	char name[MAX_NAME_LENGTH];
	char steamid64[32];
	int attempt;
	ReadAvatarProfileContext(context, name, sizeof(name), steamid64, sizeof(steamid64), attempt);
	SendAvatarProfileRequest(steamid64, name, attempt);
	return Plugin_Stop;
}

public void OnSummaryReceived(Handle request, bool failure, bool success,
							  EHTTPStatusCode statusCode, any data)
{
	DataPack context = view_as<DataPack>(data);

	if (failure || !success || statusCode != k_EHTTPStatusCode200OK)
	{
		char name[MAX_NAME_LENGTH];
		char steamid64[32];
		int attempt;
		ReadAvatarProfileContext(context, name, sizeof(name), steamid64, sizeof(steamid64), attempt);

		char reason[128];
		FormatEx(reason, sizeof(reason), "HTTP failure=%d success=%d status=%d", failure, success, statusCode);
		delete context;
		delete request;
		HandleAvatarProfileFailure(steamid64, name, attempt, reason);
		return;
	}

	if (!SteamWorks_GetHTTPResponseBodyCallback(request, OnSummaryBodyReceived, context))
	{
		char name[MAX_NAME_LENGTH];
		char steamid64[32];
		int attempt;
		ReadAvatarProfileContext(context, name, sizeof(name), steamid64, sizeof(steamid64), attempt);
		delete context;
		delete request;
		HandleAvatarProfileFailure(steamid64, name, attempt, "could not read the XML response body");
		return;
	}

	delete request;
}

public int OnSummaryBodyReceived(const char[] body, any data, int size)
{
	DataPack context = view_as<DataPack>(data);
	char name[MAX_NAME_LENGTH];
	char steamid64[32];
	int attempt;
	ReadAvatarProfileContext(context, name, sizeof(name), steamid64, sizeof(steamid64), attempt);
	delete context;

	PrintToServer("[HCAD AVATAR] XML body received, size=%d (attempt %d/%d).",
		size, attempt, MAX_AVATAR_PROFILE_ATTEMPTS);

	char avatarUrl[512];
	if (ExtractAvatarUrlFromXml(body, avatarUrl, sizeof(avatarUrl)))
	{
		StartAvatarImageDownload(name, avatarUrl);
		return 0;
	}

	char steamError[256];
	if (ExtractTextAfterToken(body, "<error><![CDATA[", ']', steamError, sizeof(steamError))
		|| ExtractTextAfterToken(body, "<error>", '<', steamError, sizeof(steamError)))
	{
		HandleAvatarProfileFailure(steamid64, name, attempt, steamError);
		return 0;
	}

	PrintAvatarResponseSnippet(body);
	HandleAvatarProfileFailure(steamid64, name, attempt, "XML response did not contain avatarFull");
	return 0;
}

void SendAvatarHtmlRequest(const char[] steamid64, const char[] name)
{
	DataPack context = new DataPack();
	context.WriteString(name);
	context.WriteString(steamid64);

	char url[320];
	FormatEx(url, sizeof(url), "https://steamcommunity.com/profiles/%s/?l=english&_hcad=%d",
		steamid64, GetTime());

	Handle request = SteamWorks_CreateHTTPRequest(k_EHTTPMethodGET, url);
	if (request == null)
	{
		PrintToServer("[HCAD AVATAR] Failed to create the HTML fallback request.");
		delete context;
		return;
	}

	SteamWorks_SetHTTPRequestUserAgentInfo(request, AVATAR_HTTP_USER_AGENT);
	SteamWorks_SetHTTPRequestNetworkActivityTimeout(request, 15);
	SteamWorks_SetHTTPRequestHeaderValue(request, "Accept", "text/html,*/*;q=0.8");
	SteamWorks_SetHTTPRequestHeaderValue(request, "Cache-Control", "no-cache");

	bool contextSet = SteamWorks_SetHTTPRequestContextValue(request, context);
	bool callbackSet = contextSet && SteamWorks_SetHTTPCallbacks(request, OnProfileHtmlReceived);
	bool sent = callbackSet && SteamWorks_SendHTTPRequest(request);

	if (!sent)
	{
		PrintToServer("[HCAD AVATAR] Failed to send HTML fallback (context=%d callback=%d sent=%d).",
			contextSet, callbackSet, sent);
		delete context;
		delete request;
		return;
	}

	PrintToServer("[HCAD AVATAR] Steam profile HTML fallback request sent.");
}

public void OnProfileHtmlReceived(Handle request, bool failure, bool success,
								 EHTTPStatusCode statusCode, any data)
{
	DataPack context = view_as<DataPack>(data);

	if (failure || !success || statusCode != k_EHTTPStatusCode200OK)
	{
		PrintToServer("[HCAD AVATAR] HTML fallback failed (failure=%d success=%d status=%d).",
			failure, success, statusCode);
		delete context;
		delete request;
		return;
	}

	if (!SteamWorks_GetHTTPResponseBodyCallback(request, OnProfileHtmlBodyReceived, context))
	{
		PrintToServer("[HCAD AVATAR] Could not read the HTML fallback response body.");
		delete context;
		delete request;
		return;
	}

	delete request;
}

public int OnProfileHtmlBodyReceived(const char[] body, any data, int size)
{
	DataPack context = view_as<DataPack>(data);
	context.Reset();

	char name[MAX_NAME_LENGTH];
	char steamid64[32];
	context.ReadString(name, sizeof(name));
	context.ReadString(steamid64, sizeof(steamid64));
	delete context;

	PrintToServer("[HCAD AVATAR] HTML fallback body received, size=%d.", size);

	char avatarUrl[512];
	if (!ExtractTextAfterToken(body, "<meta property=\"og:image\" content=\"", '"', avatarUrl, sizeof(avatarUrl)))
	{
		PrintToServer("[HCAD AVATAR] HTML fallback has no og:image for SteamID64 %s.", steamid64);
		PrintAvatarResponseSnippet(body);
		return 0;
	}

	ReplaceString(avatarUrl, sizeof(avatarUrl), "&amp;", "&", false);
	StartAvatarImageDownload(name, avatarUrl);
	return 0;
}

void StartAvatarImageDownload(const char[] name, const char[] avatarUrl)
{
	if (strncmp(avatarUrl, "https://", strlen("https://"), false) != 0)
	{
		PrintToServer("[HCAD AVATAR] Refusing non-HTTPS avatar URL: %s", avatarUrl);
		return;
	}

	PrintToServer("[HCAD AVATAR] Avatar URL: %s", avatarUrl);

	CreateDirectory("ui", 511);
	CreateDirectory("ui/users", 511);

	char fullDir[PLATFORM_MAX_PATH];
	FormatEx(fullDir, sizeof(fullDir), "ui/users/%s", name);
	CreateDirectory(fullDir, 511);

	char destPath[PLATFORM_MAX_PATH];
	FormatEx(destPath, sizeof(destPath), "ui/users/%s/avatar.jpg", name);

	DataPack context = new DataPack();
	context.WriteString(destPath);

	Handle request = SteamWorks_CreateHTTPRequest(k_EHTTPMethodGET, avatarUrl);
	if (request == null)
	{
		PrintToServer("[HCAD AVATAR] Failed to create avatar image request.");
		delete context;
		return;
	}

	SteamWorks_SetHTTPRequestUserAgentInfo(request, AVATAR_HTTP_USER_AGENT);
	SteamWorks_SetHTTPRequestNetworkActivityTimeout(request, 15);
	SteamWorks_SetHTTPRequestHeaderValue(request, "Accept", "image/avif,image/webp,image/jpeg,image/*,*/*;q=0.8");

	bool contextSet = SteamWorks_SetHTTPRequestContextValue(request, context);
	bool callbackSet = contextSet && SteamWorks_SetHTTPCallbacks(request, OnAvatarDownloaded);
	bool sent = callbackSet && SteamWorks_SendHTTPRequest(request);

	if (!sent)
	{
		PrintToServer("[HCAD AVATAR] Failed to send avatar request (context=%d callback=%d sent=%d).",
			contextSet, callbackSet, sent);
		delete context;
		delete request;
		return;
	}

	PrintToServer("[HCAD AVATAR] Avatar image request sent, saving to: %s", destPath);
}

public void OnAvatarDownloaded(Handle request, bool failure, bool success,
								EHTTPStatusCode statusCode, any data)
{
	DataPack context = view_as<DataPack>(data);
	context.Reset();

	char destPath[PLATFORM_MAX_PATH];
	context.ReadString(destPath, sizeof(destPath));
	delete context;

	if (failure || !success || statusCode != k_EHTTPStatusCode200OK)
	{
		PrintToServer("[HCAD AVATAR] Avatar download failed (failure=%d success=%d status=%d).",
			failure, success, statusCode);
		delete request;
		return;
	}

	char contentType[128];
	int contentTypeSize;
	if (SteamWorks_GetHTTPResponseHeaderSize(request, "Content-Type", contentTypeSize)
		&& contentTypeSize > 0 && contentTypeSize <= sizeof(contentType)
		&& SteamWorks_GetHTTPResponseHeaderValue(request, "Content-Type", contentType, sizeof(contentType))
		&& strncmp(contentType, "image/", strlen("image/"), false) != 0)
	{
		PrintToServer("[HCAD AVATAR] Avatar response is not an image (Content-Type: %s).", contentType);
		delete request;
		return;
	}

	if (!SteamWorks_WriteHTTPResponseBodyToFile(request, destPath))
	{
		PrintToServer("[HCAD AVATAR] Failed to write avatar response to: %s", destPath);
		delete request;
		return;
	}

	SetConVarString(sv_hcad_user_avatar_path, destPath);
	PrintToServer("[HCAD AVATAR] Avatar saved to: %s", destPath);
	delete request;
}

public Action Cmd_TriggerError(int args)  
{  
    if (args < 1)  
    {  
        PrintToServer("Usage: hcad_error <message>");  
        return Plugin_Handled;  
    }  
  
    char msg[512];  
    GetCmdArgString(msg, sizeof(msg));  
  
   //SDKCall(g_hCallError, msg);  
    return Plugin_Handled;  
}
