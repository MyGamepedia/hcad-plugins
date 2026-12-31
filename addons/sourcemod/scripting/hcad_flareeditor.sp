#pragma newdecls required
#pragma semicolon 1
#pragma dynamic 131072

#include <sourcemod>
#include <sdktools>

//Notes:
//m_flFlareAttenuation - float
//m_iFlareType - int (0/1)
//m_flGlowProxySize - float
//m_iFlareStyle - int (0-12)
//m_flFlare01_color - int (RGB)
//m_strFlare01_params - string
//m_strFlare01_texture - string
//m_flFlare01_intensity - Vector3 (float[3])
//m_flFlare01_sizes - Vector3 (float[3])
//m_strTargetName - string

//DISK/CLA - 3
//BOW - 1
//DISKH - 4
//RAY - 2

ConVar h_flare_ent_ind; //ent index
ConVar h_flare_key_num; //number of lens (01-20) to change
ConVar h_flare_key_col; //color
ConVar h_flare_key_siz; //sizes
ConVar h_flare_key_int; //intensity
ConVar h_flare_key_fnc; //function
ConVar h_flare_key_par; //params
ConVar h_flare_key_tex; //texture
ConVar h_flare_key_typ; //type (sun or normal)
ConVar h_flare_key_att; //attenuation
ConVar h_flare_key_stl; //style
ConVar h_flare_key_gpz; //glow proxy size
ConVar h_flare_key_ang; //glow proxy size
ConVar h_flare_ent_cop; //source env_lensflare used to load values into editor cvars
ConVar h_flare_save_to_vmf; //entity index requested for export to the current map VMF
ConVar h_flare_workdir; //workspace containing the current map VMF

// UI entity-selection data.
ConVar h_flare_pos;                 //position of the requested env_lensflare
ConVar h_flare_maxents;             //maximum entity count returned for the current request
ConVar h_flare_isflare;             //1 if requested entity is env_lensflare, otherwise 0
ConVar h_flare_requested_ent_index; //entity index requested by the UI
ConVar h_player_vision_pos;         //player eye position
ConVar h_player_vision_ang;         //player eye angles

bool g_bSyncingConVars = false;

public void OnPluginStart()
{
	//new cvars
	h_flare_ent_ind = CreateConVar("sv_hcad_mle_flare_index", "-1", "env_lensflare entity index.", 0, false, 0.0, false, 1.0);
	h_flare_key_num = CreateConVar("sv_hcad_mle_flare_num", "1", "The number of properties to change.", 0, true, 1.0, true, 20.0);
	h_flare_key_col = CreateConVar("sv_hcad_mle_flare_color", "255 255 255", "RBG color value to set for the lens flare.", 0, false, 0.0, false, 1.0);
	h_flare_key_fnc = CreateConVar("sv_hcad_mle_flare_function", "CLA", "Function to set for the lens flare.", 0, false, 0.0, false, 1.0);
	h_flare_key_par = CreateConVar("sv_hcad_mle_flare_parameters", "1.0 10 10", "Function parameters to set for the lens flare.", 0, false, 0.0, false, 1.0);
	h_flare_key_siz = CreateConVar("sv_hcad_mle_flare_sizes", "1.0 1.0 1.0", "Size values to set for the lens flare.", 0, false, 0.0, false, 1.0);
	h_flare_key_int = CreateConVar("sv_hcad_mle_flare_intensity", "1.0 1.0 1.0", "Intensity values to set for the lens flare.", 0, false, 0.0, false, 1.0);
	h_flare_key_tex = CreateConVar("sv_hcad_mle_flare_texture", "effects/lensflare/spot", "Texture to set for the lens flare.", 0, false, 0.0, false, 1.0);
	h_flare_key_typ = CreateConVar("sv_hcad_mle_flare_type", "0", "Type to set for the lens flare (0 - normal, 1 - sun flare).", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	h_flare_key_att = CreateConVar("sv_hcad_mle_flare_attenuation", "0", "Attenuation to set for the lens flare.", 0, false, 0.0, false, 1.0);
	h_flare_key_stl = CreateConVar("sv_hcad_mle_flare_style", "0", "Style to set for the lens flare (0-12).", 0, false, 0.0, false, 1.0);
	h_flare_key_gpz = CreateConVar("sv_hcad_mle_flare_gpz", "2.0", "Glow proxy size to set for the lens flare.", 0, false, 0.0, false, 1.0);
	h_flare_key_ang = CreateConVar("sv_hcad_mle_flare_angles", "0 0 0", "Y, Z and X angles to set for the lens flare.", 0, false, 0.0, false, 1.0);
	h_flare_ent_cop = CreateConVar("sv_hcad_mle_flare_copy", "-1", "Source env_lensflare index used to load editor values. -1 uses sv_hcad_mle_flare_index.", 0, false, 0.0, false, 1.0);
	h_flare_save_to_vmf = CreateConVar("sv_hcad_mle_flare_savetovmf", "-1", "Set to an env_lensflare entity index to export its editor-managed values to the current map VMF.");
	h_flare_workdir = CreateConVar("sv_hcad_mle_flare_workdir", "game/maps", "Directory containing VMF source files. game/ is treated as the current game directory; file:// paths are also supported.");

	// Values exchanged with the UI when it searches for env_lensflare entities.
	h_flare_pos = CreateConVar("sv_hcad_mle_flare_pos", "0 0 0", "World position of the env_lensflare requested through sv_hcad_mle_requastedentindex.", FCVAR_REPLICATED);
	h_flare_maxents = CreateConVar("sv_hcad_mle_maxents", "0", "Maximum entity count returned by sv_hcad_mle_requastdata.", FCVAR_REPLICATED, true, 0.0);
	h_flare_isflare = CreateConVar("sv_hcad_mle_isflare", "0", "Whether the requested entity is env_lensflare: 0 = no, 1 = yes.", FCVAR_REPLICATED, true, 0.0, true, 1.0);
	h_flare_requested_ent_index = CreateConVar("sv_hcad_mle_requastedentindex", "-1", "Entity index whose type and position should be queried by the UI.");
	h_player_vision_pos = CreateConVar("sv_hcad_mle_playervisionpos", "0 0 0", "Eye position of the player who last used sv_hcad_mle_requastdata.", FCVAR_REPLICATED);
	h_player_vision_ang = CreateConVar("sv_hcad_mle_playervisionang", "0 0 0", "Eye angles of the player who last used sv_hcad_mle_requastdata.", FCVAR_REPLICATED);

	RegConsoleCmd("sv_hcad_mle_requastdata", Command_RequestData, "Updates max entity count, player eye position and player eye angles for the UI.");
	
	//hook cvar changes
	HookConVarChange(h_flare_ent_ind, OnIndChanged);
	HookConVarChange(h_flare_key_num, OnNumChanged);
	HookConVarChange(h_flare_key_col, OnColChanged);
	HookConVarChange(h_flare_key_par, OnParChanged);
	HookConVarChange(h_flare_key_siz, OnSizChanged);
	HookConVarChange(h_flare_key_int, OnIntChanged);
	HookConVarChange(h_flare_key_tex, OnTexChanged);
	HookConVarChange(h_flare_key_stl, OnStlChanged);
	HookConVarChange(h_flare_key_fnc, OnFncChanged);
	HookConVarChange(h_flare_key_gpz, OnGpzChanged);
	HookConVarChange(h_flare_key_typ, OnTypChanged);
	HookConVarChange(h_flare_key_att, OnAttChanged);
	HookConVarChange(h_flare_key_ang, OnAngChanged);
	HookConVarChange(h_flare_ent_cop, OnCopyChanged);
	HookConVarChange(h_flare_save_to_vmf, OnSaveToVmfChanged);
	HookConVarChange(h_flare_requested_ent_index, OnRequestedEntityIndexChanged);
}

//reset everything when a map is started
public void OnMapStart()
{
	g_bSyncingConVars = true;

	SetConVarInt(h_flare_ent_ind, -1);
	SetConVarInt(h_flare_ent_cop, -1);
	SetConVarInt(h_flare_save_to_vmf, -1);
	SetConVarInt(h_flare_key_num, 1);
	SetConVarString(h_flare_key_col, "255 255 255");
	SetConVarString(h_flare_key_fnc, "CLA");
	SetConVarString(h_flare_key_par, "1.0 10 10");
	SetConVarString(h_flare_key_siz, "1.0 1.0 1.0");
	SetConVarString(h_flare_key_int, "1.0 1.0 1.0");
	SetConVarString(h_flare_key_tex, "effects/lensflare/spot");
	SetConVarInt(h_flare_key_typ, 0);
	SetConVarFloat(h_flare_key_att, 0.0);
	SetConVarInt(h_flare_key_stl, 0);
	SetConVarFloat(h_flare_key_gpz, 2.0);
	SetConVarString(h_flare_key_ang, "0 0 0");

	SetConVarString(h_flare_pos, "0 0 0");
	SetConVarInt(h_flare_maxents, GetMaxEntities());
	SetConVarInt(h_flare_isflare, 0);
	SetConVarInt(h_flare_requested_ent_index, -1);
	SetConVarString(h_player_vision_pos, "0 0 0");
	SetConVarString(h_player_vision_ang, "0 0 0");

	g_bSyncingConVars = false;
}

public Plugin myinfo =
{
	name =			"[HCAD] MyGamepedia's Lens Flare Editor",
	author =		"MyGamepedia",
	description =	"Provides console variables that allows you to edit lens flares.",
	version =		"1.3",
	url =			""
}

//LensFlare doesn't update most kvs after Prop_Data/Send or DispatchKeyValue, we just creating newflare and copy old
int CreateNewFlare(int oldflare)
{
    if (!IsValidEntity(oldflare) || oldflare == -1)
		return -1;
	
    int ent = CreateEntityByName("env_lensflare");
    if (ent == -1)
		return -1; //return if new is not created

	// Runtime recreation used to lose the original Hammer ID. Keep it so the
	// replacement entity can still be matched to its source block in the VMF.
	int hammerId = 0;
	if (HasEntProp(oldflare, Prop_Data, "m_iHammerID"))
		hammerId = GetEntProp(oldflare, Prop_Data, "m_iHammerID");

	if (hammerId > 0 && HasEntProp(ent, Prop_Data, "m_iHammerID"))
		SetEntProp(ent, Prop_Data, "m_iHammerID", hammerId);
	
	float fVal; //int value
    int iVal; //float value
	char buffer[256]; //property value
	float vec[3]; //vector values
	char propName[64]; //property name
	char kvName[64]; //keyvalue name
	
	//copy all 20 lens (100 properties) 
	for (int i = 1; i <= 20; i++)
	{
		//add 0 before num if is 1-9
		char index[3];
		if (i <= 9)
		{
			Format(index, sizeof(index), "0%d", i);
		}
		else
		{
			Format(index, sizeof(index), "%d", i);
		}

		// ---- texture ----
		Format(propName, sizeof(propName), "m_strFlare%s_texture", index); //formar kv we want to copy and num for it
		GetEntPropString(oldflare, Prop_Data, propName, buffer, sizeof(buffer)); //copy from old flare
		Format(kvName, sizeof(kvName), "Flare%s_texture", index); //format as new kv
		DispatchKeyValue(ent, kvName, buffer); //set new kv and val for it

		// ---- params ----
		Format(propName, sizeof(propName), "m_strFlare%s_params", index);
		GetEntPropString(oldflare, Prop_Data, propName, buffer, sizeof(buffer));
		Format(kvName, sizeof(kvName), "Flare%s_params", index);
		DispatchKeyValue(ent, kvName, buffer);

		// ---- sizes ----
		Format(propName, sizeof(propName), "m_flFlare%s_sizes", index);
		GetEntPropVector(oldflare, Prop_Data, propName, vec);
		SetEntPropVector(ent, Prop_Data, propName, vec);

		// ---- intensity ----
		Format(propName, sizeof(propName), "m_flFlare%s_intensity", index);
		GetEntPropVector(oldflare, Prop_Data, propName, vec);
		SetEntPropVector(ent, Prop_Data, propName, vec);

		// ---- color ----
		Format(propName, sizeof(propName), "m_flFlare%s_color", index);
		iVal = GetEntProp(oldflare, Prop_Data, propName);
		SetEntProp(ent, Prop_Data, propName, iVal);
	}

	//copy attenuation
    fVal = GetEntPropFloat(oldflare, Prop_Data, "m_flFlareAttenuation");
    SetEntPropFloat(ent, Prop_Data, "m_flFlareAttenuation", fVal);

    //flare type
    iVal = GetEntProp(oldflare, Prop_Data, "m_iFlareType");
    SetEntProp(ent, Prop_Data, "m_iFlareType", iVal);

	//glow proxy size
    fVal = GetEntPropFloat(oldflare, Prop_Data, "m_flGlowProxySize");
    SetEntPropFloat(ent, Prop_Data, "m_flGlowProxySize", fVal);

	//style
    iVal = GetEntProp(oldflare, Prop_Data, "m_iFlareStyle");
    SetEntProp(ent, Prop_Data, "m_iFlareStyle", iVal);

	//targetname
    GetEntPropString(oldflare, Prop_Data, "m_iName", buffer, sizeof(buffer));
    DispatchKeyValue(ent, "targetname", buffer);

    GetEntPropVector(oldflare, Prop_Send, "m_vecOrigin", vec); //get origin
    TeleportEntity(ent, vec, NULL_VECTOR, NULL_VECTOR); //teleport to the point we need in the world 

    GetEntPropVector(oldflare, Prop_Data, "m_angRotation", vec); //get angles
    TeleportEntity(ent, NULL_VECTOR, vec, NULL_VECTOR); //set new angles
	
	//set enabled state when spawned
	DispatchKeyValue(ent, "spawnflags", "1"); //enabled
	
	AcceptEntityInput(oldflare, "Kill"); //kill old flare

    DispatchSpawn(ent); //spawn new

	// DispatchSpawn should not normally touch m_iHammerID, but write it again
	// afterwards so future VMF exports cannot lose the map identity.
	if (hammerId > 0 && HasEntProp(ent, Prop_Data, "m_iHammerID"))
		SetEntProp(ent, Prop_Data, "m_iHammerID", hammerId);
	
	return ent; //return index of new flare so we can check if new flare is created
}



bool IsLensFlareEntity(int entity)
{
	if (entity == -1 || !IsValidEntity(entity))
		return false;

	char classname[64];
	GetEntityClassname(entity, classname, sizeof(classname));
	return StrEqual(classname, "env_lensflare");
}

void FormatFlareNumber(int number, char[] buffer, int maxlen)
{
	if (number < 10)
		Format(buffer, maxlen, "0%d", number);
	else
		Format(buffer, maxlen, "%d", number);
}

void FormatVectorValue(const float value[3], char[] buffer, int maxlen)
{
	char x[32];
	char y[32];
	char z[32];

	FloatToString(value[0], x, sizeof(x));
	FloatToString(value[1], y, sizeof(y));
	FloatToString(value[2], z, sizeof(z));
	Format(buffer, maxlen, "%s %s %s", x, y, z);
}

void SetVectorConVar(ConVar convar, const float value[3])
{
	char buffer[128];
	FormatVectorValue(value, buffer, sizeof(buffer));
	SetConVarString(convar, buffer);
}

void ClearRequestedEntityData()
{
	SetConVarInt(h_flare_isflare, 0);
	SetConVarString(h_flare_pos, "0 0 0");
}

void UpdateRequestedEntityData(int entity)
{
	// Clear the previous response first so the UI cannot mistake stale
	// coordinates for data belonging to the newly requested index.
	ClearRequestedEntityData();

	if (!IsLensFlareEntity(entity))
		return;

	float position[3];
	GetEntPropVector(entity, Prop_Send, "m_vecOrigin", position);

	SetVectorConVar(h_flare_pos, position);
	SetConVarInt(h_flare_isflare, 1);
}

bool UpdatePlayerVisionData(int client)
{
	//we hardcore this to one as we are not for mp
	if (client != 1)
		return false;

	float visionPosition[3];
	float viewOffset[3];
	float visionAngles[3];

	// Replicates GetClientEyePosition without using that native:
	// GetAbsOrigin() + GetViewOffset().
	GetEntPropVector(client, Prop_Send, "m_vecOrigin", visionPosition);
	GetEntPropVector(client, Prop_Data, "m_vecViewOffset", viewOffset);

	visionPosition[0] += viewOffset[0];
	visionPosition[1] += viewOffset[1];
	visionPosition[2] += viewOffset[2];

	// Replicates GetClientEyeAngles without using that native.
	GetEntPropVector(client, Prop_Data, "m_angEyeAngles", visionAngles);

	SetVectorConVar(h_player_vision_pos, visionPosition);
	SetVectorConVar(h_player_vision_ang, visionAngles);
	return true;
}

public void OnRequestedEntityIndexChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bSyncingConVars)
		return;

	UpdateRequestedEntityData(GetConVarInt(h_flare_requested_ent_index));
}

public Action Command_RequestData(int client, int args)
{
	SetConVarInt(h_flare_maxents, GetMaxEntities());

	if (!UpdatePlayerVisionData(1))
	{
		SetConVarString(h_player_vision_pos, "0 0 0");
		SetConVarString(h_player_vision_ang, "0 0 0");
		ReplyToCommand(client, "[LENSFLARE Editor] sv_hcad_mle_requastdata must be sent by an in-game player.");
		return Plugin_Handled;
	}

	return Plugin_Handled;
}


#define VMF_LINE_MAX 4096
#define VMF_KEY_MAX 64
#define VMF_VALUE_MAX 512
#define VMF_PATH_MAX 1024

static const char VMF_CHANGE_MARKER[] = "// Changed by MyGamepedia's Lens Flare Editor";

enum VmfEntitySearchResult
{
	VmfEntitySearch_NotFound = 0,
	VmfEntitySearch_Found,
	VmfEntitySearch_WrongClass,
	VmfEntitySearch_Duplicate
};

void StripLineEnding(char[] line)
{
	int length = strlen(line);

	while (length > 0 && (line[length - 1] == '\n' || line[length - 1] == '\r'))
	{
		line[--length] = '\0';
	}
}

void CopyTrimmedString(const char[] source, char[] destination, int maxlen)
{
	strcopy(destination, maxlen, source);
	TrimString(destination);
}

void RemoveStringPrefix(char[] value, int prefixLength)
{
	int length = strlen(value);

	if (prefixLength <= 0 || prefixLength > length)
		return;

	int writePos = 0;
	for (int readPos = prefixLength; readPos <= length; readPos++)
		value[writePos++] = value[readPos];
}

void NormalizeWorkspacePath(char[] workspace, int maxlen)
{
	TrimString(workspace);
	ReplaceString(workspace, maxlen, "\\", "/");

	if (workspace[0] == '\0')
	{
		strcopy(workspace, maxlen, "maps");
		return;
	}

	// Accept raw absolute paths too, but normalize them to SourceMod's
	// documented file:// notation.
	bool windowsAbsolute =
		strlen(workspace) >= 3
		&& ((workspace[0] >= 'A' && workspace[0] <= 'Z')
			|| (workspace[0] >= 'a' && workspace[0] <= 'z'))
		&& workspace[1] == ':'
		&& workspace[2] == '/';

	bool posixAbsolute = workspace[0] == '/';

	if (StrContains(workspace, "file://", false) != 0 && (windowsAbsolute || posixAbsolute))
	{
		char absolutePath[VMF_PATH_MAX];
		strcopy(absolutePath, sizeof(absolutePath), workspace);
		Format(workspace, maxlen, "file://%s", absolutePath);
	}

	// Absolute paths use SourceMod's documented file:// notation and must not
	// be rewritten relative to the game directory.
	if (StrContains(workspace, "file://", false) == 0)
	{
		while (strlen(workspace) > 7 && workspace[strlen(workspace) - 1] == '/')
			workspace[strlen(workspace) - 1] = '\0';
		return;
	}

	while (StrContains(workspace, "./", false) == 0)
		RemoveStringPrefix(workspace, 2);

	// "game/maps" is a user-facing alias for "<current game dir>/maps".
	if (StrEqual(workspace, "game", false))
	{
		workspace[0] = '\0';
	}
	else if (StrContains(workspace, "game/", false) == 0)
	{
		RemoveStringPrefix(workspace, 5);
	}

	while (workspace[0] == '/')
		RemoveStringPrefix(workspace, 1);

	while (strlen(workspace) > 0 && workspace[strlen(workspace) - 1] == '/')
		workspace[strlen(workspace) - 1] = '\0';

	if (workspace[0] == '\0')
		strcopy(workspace, maxlen, "maps");
}

bool StringEndsWith(const char[] value, const char[] suffix, bool caseSensitive = true)
{
	int valueLength = strlen(value);
	int suffixLength = strlen(suffix);

	if (suffixLength > valueLength)
		return false;

	for (int i = 0; i < suffixLength; i++)
	{
		char left = value[valueLength - suffixLength + i];
		char right = suffix[i];

		if (!caseSensitive)
		{
			if (left >= 'A' && left <= 'Z')
				left += 'a' - 'A';
			if (right >= 'A' && right <= 'Z')
				right += 'a' - 'A';
		}

		if (left != right)
			return false;
	}

	return true;
}

void NormalizeMapName(char[] mapName, int maxlen)
{
	TrimString(mapName);
	ReplaceString(mapName, maxlen, "\\", "/");

	if (StrContains(mapName, "maps/", false) == 0)
		RemoveStringPrefix(mapName, 5);

	int length = strlen(mapName);
	if (length > 4 && StringEndsWith(mapName, ".bsp", false))
		mapName[length - 4] = '\0';
	else if (length > 4 && StringEndsWith(mapName, ".vmf", false))
		mapName[length - 4] = '\0';
}

void GetMapBaseName(const char[] mapName, char[] baseName, int maxlen)
{
	int slash = FindCharInString(mapName, '/', true);
	int readPos = slash == -1 ? 0 : slash + 1;
	int writePos = 0;
	int length = strlen(mapName);

	while (readPos <= length && writePos < maxlen - 1)
		baseName[writePos++] = mapName[readPos++];

	baseName[writePos] = '\0';
}

void JoinVmfPath(const char[] workspace, const char[] mapName, char[] path, int maxlen)
{
	Format(path, maxlen, "%s/%s.vmf", workspace, mapName);
}

bool ResolveCurrentMapVmfPath(char[] path, int maxlen)
{
	char workspace[VMF_PATH_MAX];
	GetConVarString(h_flare_workdir, workspace, sizeof(workspace));
	NormalizeWorkspacePath(workspace, sizeof(workspace));

	char mapName[PLATFORM_MAX_PATH];
	GetCurrentMap(mapName, sizeof(mapName));
	NormalizeMapName(mapName, sizeof(mapName));

	if (mapName[0] == '\0')
	{
		PrintToServer("[LENSFLARE Editor] Cannot export: current map name is empty.");
		return false;
	}

	JoinVmfPath(workspace, mapName, path, maxlen);
	if (FileExists(path))
		return true;

	// Workshop and mounted maps can contain directory components while the
	// editable VMF in the workspace uses only the map's base name.
	char baseName[PLATFORM_MAX_PATH];
	GetMapBaseName(mapName, baseName, sizeof(baseName));

	if (!StrEqual(baseName, mapName))
	{
		JoinVmfPath(workspace, baseName, path, maxlen);
		if (FileExists(path))
			return true;
	}

	PrintToServer("[LENSFLARE Editor] Cannot export: VMF for map \"%s\" was not found in workspace \"%s\".", mapName, workspace);
	return false;
}

int GetLensFlareHammerId(int entity)
{
	if (!IsLensFlareEntity(entity))
		return 0;

	if (!HasEntProp(entity, Prop_Data, "m_iHammerID"))
		return 0;

	return GetEntProp(entity, Prop_Data, "m_iHammerID");
}

void CountVmfBraces(const char[] line, int &openBraces, int &closeBraces)
{
	openBraces = 0;
	closeBraces = 0;

	bool inQuotes = false;
	bool escaped = false;
	int length = strlen(line);

	for (int i = 0; i < length; i++)
	{
		char current = line[i];

		if (!inQuotes && current == '/' && i + 1 < length && line[i + 1] == '/')
			break;

		if (current == '"' && !escaped)
		{
			inQuotes = !inQuotes;
			escaped = false;
			continue;
		}

		if (current == '\\' && inQuotes && !escaped)
		{
			escaped = true;
			continue;
		}

		escaped = false;

		if (!inQuotes)
		{
			if (current == '{')
				openBraces++;
			else if (current == '}')
				closeBraces++;
		}
	}
}

bool ReadVmfQuotedToken(const char[] text, int &position, char[] output, int maxlen)
{
	int length = strlen(text);

	while (position < length && (text[position] == ' ' || text[position] == '\t'))
		position++;

	if (position >= length || text[position] != '"')
		return false;

	position++;

	int writePos = 0;
	bool escaped = false;

	while (position < length)
	{
		char current = text[position++];

		if (escaped)
		{
			if (writePos < maxlen - 1)
				output[writePos++] = current;

			escaped = false;
			continue;
		}

		if (current == '\\')
		{
			escaped = true;
			continue;
		}

		if (current == '"')
		{
			output[writePos] = '\0';
			return true;
		}

		if (writePos < maxlen - 1)
			output[writePos++] = current;
	}

	output[0] = '\0';
	return false;
}

bool ParseVmfKeyValue(const char[] line, char[] key, int keyMaxlen, char[] value, int valueMaxlen)
{
	int position = 0;

	if (!ReadVmfQuotedToken(line, position, key, keyMaxlen))
		return false;

	if (!ReadVmfQuotedToken(line, position, value, valueMaxlen))
		return false;

	return true;
}

void GetLeadingWhitespace(const char[] line, char[] whitespace, int maxlen)
{
	int writePos = 0;
	int length = strlen(line);

	for (int i = 0; i < length && writePos < maxlen - 1; i++)
	{
		if (line[i] != ' ' && line[i] != '\t')
			break;

		whitespace[writePos++] = line[i];
	}

	whitespace[writePos] = '\0';
}

VmfEntitySearchResult FindVmfEntityBlock(
	const char[] path,
	int hammerId,
	int &entityHeaderLine,
	int &entityOpenBraceLine,
	int &entityCloseBraceLine,
	bool &hasChangeMarker)
{
	File file = OpenFile(path, "r");
	if (file == null)
		return VmfEntitySearch_NotFound;

	char line[VMF_LINE_MAX];
	char trimmed[512];
	char previousTrimmed[512];
	char key[VMF_KEY_MAX];
	char value[VMF_VALUE_MAX];

	previousTrimmed[0] = '\0';

	int lineNumber = 0;
	int depth = 0;
	bool pendingEntity = false;
	bool insideEntity = false;
	int candidateHeaderLine = -1;
	int candidateOpenBraceLine = -1;
	bool candidateMarker = false;
	bool candidateIdMatches = false;
	bool candidateClassMatches = false;
	bool idFoundWithWrongClass = false;
	int idMatches = 0;
	int validMatches = 0;

	while (!file.EndOfFile() && file.ReadLine(line, sizeof(line)))
	{
		lineNumber++;
		StripLineEnding(line);
		CopyTrimmedString(line, trimmed, sizeof(trimmed));

		int openBraces;
		int closeBraces;
		CountVmfBraces(line, openBraces, closeBraces);

		int depthBefore = depth;

		if (!insideEntity && depthBefore == 0)
		{
			if (StrEqual(trimmed, "entity", false))
			{
				pendingEntity = true;
				candidateHeaderLine = lineNumber;
				candidateOpenBraceLine = -1;
				candidateMarker = StrEqual(previousTrimmed, VMF_CHANGE_MARKER, false);
				candidateIdMatches = false;
				candidateClassMatches = false;
			}
			else if (pendingEntity && StrEqual(trimmed, VMF_CHANGE_MARKER, false))
			{
				candidateMarker = true;
			}
		}

		if (pendingEntity && !insideEntity && depthBefore == 0 && openBraces > 0)
		{
			insideEntity = true;
			pendingEntity = false;
			candidateOpenBraceLine = lineNumber;
		}
		else if (insideEntity && depthBefore == 1)
		{
			if (ParseVmfKeyValue(line, key, sizeof(key), value, sizeof(value)))
			{
				if (StrEqual(key, "id", false) && StringToInt(value) == hammerId)
					candidateIdMatches = true;
				else if (StrEqual(key, "classname", false) && StrEqual(value, "env_lensflare", false))
					candidateClassMatches = true;
			}
		}

		depth += openBraces - closeBraces;
		if (depth < 0)
			depth = 0;

		if (insideEntity && depth == 0)
		{
			if (candidateIdMatches)
			{
				idMatches++;

				if (candidateClassMatches)
				{
					validMatches++;

					if (validMatches == 1)
					{
						entityHeaderLine = candidateHeaderLine;
						entityOpenBraceLine = candidateOpenBraceLine;
						entityCloseBraceLine = lineNumber;
						hasChangeMarker = candidateMarker;
					}
				}
				else
				{
					idFoundWithWrongClass = true;
				}
			}

			insideEntity = false;
			candidateHeaderLine = -1;
			candidateOpenBraceLine = -1;
			candidateMarker = false;
			candidateIdMatches = false;
			candidateClassMatches = false;
		}

		strcopy(previousTrimmed, sizeof(previousTrimmed), trimmed);
	}

	delete file;

	if (idMatches > 1)
		return VmfEntitySearch_Duplicate;
	if (validMatches == 1)
		return VmfEntitySearch_Found;
	if (idFoundWithWrongClass)
		return VmfEntitySearch_WrongClass;

	return VmfEntitySearch_NotFound;
}

void FormatFloatForVmf(float number, char[] output, int maxlen)
{
	FloatToString(number, output, maxlen);

	int exponentPosition = FindCharInString(output, 'e');
	if (exponentPosition == -1)
		exponentPosition = FindCharInString(output, 'E');

	if (exponentPosition != -1)
		return;

	int dotPosition = FindCharInString(output, '.');
	if (dotPosition == -1)
		return;

	int length = strlen(output);
	while (length > dotPosition + 1 && output[length - 1] == '0')
		output[--length] = '\0';

	if (length > 0 && output[length - 1] == '.')
		output[--length] = '\0';

	if (StrEqual(output, "-0"))
		strcopy(output, maxlen, "0");
}

void FormatVectorForVmf(const float vector[3], char[] output, int maxlen)
{
	char x[32];
	char y[32];
	char z[32];

	FormatFloatForVmf(vector[0], x, sizeof(x));
	FormatFloatForVmf(vector[1], y, sizeof(y));
	FormatFloatForVmf(vector[2], z, sizeof(z));

	Format(output, maxlen, "%s %s %s", x, y, z);
}

void EscapeVmfValue(const char[] value, char[] escapedValue, int maxlen)
{
	int writePos = 0;
	int length = strlen(value);

	for (int i = 0; i < length && writePos < maxlen - 1; i++)
	{
		char current = value[i];

		if ((current == '\\' || current == '"') && writePos < maxlen - 2)
			escapedValue[writePos++] = '\\';

		if (writePos < maxlen - 1)
			escapedValue[writePos++] = current;
	}

	escapedValue[writePos] = '\0';
}

void AddManagedVmfValue(StringMap values, ArrayList keys, const char[] key, const char[] value)
{
	keys.PushString(key);
	values.SetString(key, value);
}

bool BuildLensFlareVmfValues(int entity, StringMap values, ArrayList keys)
{
	if (!IsLensFlareEntity(entity))
		return false;

	char index[3];
	char key[VMF_KEY_MAX];
	char propName[VMF_KEY_MAX];
	char value[VMF_VALUE_MAX];
	float vector[3];
	int packedColor;

	for (int i = 1; i <= 20; i++)
	{
		FormatFlareNumber(i, index, sizeof(index));

		Format(propName, sizeof(propName), "m_flFlare%s_color", index);
		packedColor = GetEntProp(entity, Prop_Data, propName);
		Format(key, sizeof(key), "Flare%s_color", index);
		Format(value, sizeof(value), "%d %d %d",
			packedColor & 0xFF,
			(packedColor >> 8) & 0xFF,
			(packedColor >> 16) & 0xFF);
		AddManagedVmfValue(values, keys, key, value);

		Format(propName, sizeof(propName), "m_flFlare%s_intensity", index);
		GetEntPropVector(entity, Prop_Data, propName, vector);
		FormatVectorForVmf(vector, value, sizeof(value));
		Format(key, sizeof(key), "Flare%s_intensity", index);
		AddManagedVmfValue(values, keys, key, value);

		Format(propName, sizeof(propName), "m_strFlare%s_params", index);
		GetEntPropString(entity, Prop_Data, propName, value, sizeof(value));
		Format(key, sizeof(key), "Flare%s_params", index);
		AddManagedVmfValue(values, keys, key, value);

		Format(propName, sizeof(propName), "m_flFlare%s_sizes", index);
		GetEntPropVector(entity, Prop_Data, propName, vector);
		FormatVectorForVmf(vector, value, sizeof(value));
		Format(key, sizeof(key), "Flare%s_sizes", index);
		AddManagedVmfValue(values, keys, key, value);

		Format(propName, sizeof(propName), "m_strFlare%s_texture", index);
		GetEntPropString(entity, Prop_Data, propName, value, sizeof(value));
		Format(key, sizeof(key), "Flare%s_texture", index);
		AddManagedVmfValue(values, keys, key, value);
	}

	FormatFloatForVmf(GetEntPropFloat(entity, Prop_Data, "m_flFlareAttenuation"), value, sizeof(value));
	AddManagedVmfValue(values, keys, "FlareAttenuation", value);

	IntToString(GetEntProp(entity, Prop_Data, "m_iFlareType"), value, sizeof(value));
	AddManagedVmfValue(values, keys, "FlareType", value);

	IntToString(GetEntProp(entity, Prop_Data, "m_iFlareStyle"), value, sizeof(value));
	AddManagedVmfValue(values, keys, "FlareStyle", value);

	FormatFloatForVmf(GetEntPropFloat(entity, Prop_Data, "m_flGlowProxySize"), value, sizeof(value));
	AddManagedVmfValue(values, keys, "GlowProxySize", value);

	GetEntPropVector(entity, Prop_Data, "m_angRotation", vector);
	FormatVectorForVmf(vector, value, sizeof(value));
	AddManagedVmfValue(values, keys, "angles", value);

	return true;
}

bool FindCanonicalManagedVmfKey(
	ArrayList keys,
	const char[] candidate,
	char[] canonicalKey,
	int canonicalMaxlen)
{
	for (int i = 0; i < keys.Length; i++)
	{
		keys.GetString(i, canonicalKey, canonicalMaxlen);

		if (StrEqual(canonicalKey, candidate, false))
			return true;
	}

	canonicalKey[0] = '\0';
	return false;
}

bool IsFlareColorVmfKey(const char[] key)
{
	int length = strlen(key);

	return length == 13
		&& StrContains(key, "Flare", false) == 0
		&& key[5] >= '0' && key[5] <= '9'
		&& key[6] >= '0' && key[6] <= '9'
		&& StringEndsWith(key, "_color", false);
}

bool ReadWhitespaceSeparatedToken(
	const char[] text,
	int requestedToken,
	char[] output,
	int maxlen)
{
	int position = 0;
	int token = 0;
	int length = strlen(text);

	while (position < length)
	{
		while (position < length && (text[position] == ' ' || text[position] == '\t'))
			position++;

		if (position >= length)
			break;

		int start = position;
		while (position < length && text[position] != ' ' && text[position] != '\t')
			position++;

		if (token == requestedToken)
		{
			int writePos = 0;
			for (int i = start; i < position && writePos < maxlen - 1; i++)
				output[writePos++] = text[i];

			output[writePos] = '\0';
			return writePos > 0;
		}

		token++;
	}

	output[0] = '\0';
	return false;
}

void PreserveUneditedVmfColorAlpha(
	const char[] oldValue,
	char[] newValue,
	int maxlen)
{
	// The editor exposes only R G B. If the original VMF has a fourth color
	// component, keep it rather than changing a value the editor cannot edit.
	char alpha[32];
	if (!ReadWhitespaceSeparatedToken(oldValue, 3, alpha, sizeof(alpha)))
		return;

	char rgb[VMF_VALUE_MAX];
	strcopy(rgb, sizeof(rgb), newValue);
	Format(newValue, maxlen, "%s %s", rgb, alpha);
}

bool WriteManagedVmfKey(File output, const char[] indentation, const char[] key, const char[] value)
{
	char escapedValue[VMF_VALUE_MAX * 2];
	EscapeVmfValue(value, escapedValue, sizeof(escapedValue));
	return output.WriteLine("%s\"%s\" \"%s\"", indentation, key, escapedValue);
}

bool WriteMissingManagedVmfKeys(
	File output,
	StringMap values,
	ArrayList keys,
	StringMap seen,
	const char[] indentation)
{
	char key[VMF_KEY_MAX];
	char value[VMF_VALUE_MAX];
	int ignored;

	for (int i = 0; i < keys.Length; i++)
	{
		keys.GetString(i, key, sizeof(key));

		if (seen.GetValue(key, ignored))
			continue;

		if (!values.GetString(key, value, sizeof(value)))
			continue;

		if (!WriteManagedVmfKey(output, indentation, key, value))
			return false;

		seen.SetValue(key, 1);
	}

	return true;
}

bool RewriteLensFlareVmf(
	const char[] sourcePath,
	const char[] temporaryPath,
	int entityHeaderLine,
	int entityOpenBraceLine,
	int entityCloseBraceLine,
	bool hasChangeMarker,
	StringMap values,
	ArrayList keys)
{
	File input = OpenFile(sourcePath, "r");
	if (input == null)
		return false;

	File output = OpenFile(temporaryPath, "w");
	if (output == null)
	{
		delete input;
		return false;
	}

	StringMap seen = new StringMap();

	char line[VMF_LINE_MAX];
	char trimmed[512];
	char key[VMF_KEY_MAX];
	char canonicalKey[VMF_KEY_MAX];
	char oldValue[VMF_VALUE_MAX];
	char newValue[VMF_VALUE_MAX];
	char indentation[128];
	char managedIndentation[128];
	strcopy(managedIndentation, sizeof(managedIndentation), "\t");

	int lineNumber = 0;
	int targetDepth = 0;
	bool missingValuesWritten = false;
	bool writeSucceeded = true;

	while (!input.EndOfFile() && input.ReadLine(line, sizeof(line)))
	{
		lineNumber++;
		StripLineEnding(line);
		CopyTrimmedString(line, trimmed, sizeof(trimmed));

		if (lineNumber == entityOpenBraceLine && !hasChangeMarker)
		{
			if (!output.WriteLine("%s", VMF_CHANGE_MARKER))
			{
				writeSucceeded = false;
				break;
			}
		}

		bool insideTarget = lineNumber >= entityHeaderLine && lineNumber <= entityCloseBraceLine;

		if (insideTarget)
		{
			int openBraces;
			int closeBraces;
			CountVmfBraces(line, openBraces, closeBraces);
			int depthBefore = targetDepth;

			if (lineNumber == entityOpenBraceLine)
			{
				targetDepth += openBraces - closeBraces;
			}
			else
			{
				if (depthBefore == 1)
				{
					if (!missingValuesWritten && StrEqual(trimmed, "editor", false))
					{
						if (!WriteMissingManagedVmfKeys(output, values, keys, seen, managedIndentation))
						{
							writeSucceeded = false;
							break;
						}

						missingValuesWritten = true;
					}

					if (ParseVmfKeyValue(line, key, sizeof(key), oldValue, sizeof(oldValue))
						&& FindCanonicalManagedVmfKey(keys, key, canonicalKey, sizeof(canonicalKey))
						&& values.GetString(canonicalKey, newValue, sizeof(newValue)))
					{
						GetLeadingWhitespace(line, indentation, sizeof(indentation));
						if (indentation[0] != '\0')
							strcopy(managedIndentation, sizeof(managedIndentation), indentation);

						if (IsFlareColorVmfKey(canonicalKey))
						PreserveUneditedVmfColorAlpha(oldValue, newValue, sizeof(newValue));

					if (!WriteManagedVmfKey(output, indentation, key, newValue))
						{
							writeSucceeded = false;
							break;
						}

						seen.SetValue(canonicalKey, 1);

						targetDepth += openBraces - closeBraces;
						continue;
					}

					if (!missingValuesWritten && closeBraces > 0 && depthBefore - closeBraces <= 0)
					{
						if (!WriteMissingManagedVmfKeys(output, values, keys, seen, managedIndentation))
						{
							writeSucceeded = false;
							break;
						}

						missingValuesWritten = true;
					}
				}

				targetDepth += openBraces - closeBraces;
			}
		}

		if (!output.WriteLine("%s", line))
		{
			writeSucceeded = false;
			break;
		}
	}

	if (writeSucceeded && !missingValuesWritten)
		writeSucceeded = false;

	if (!output.Flush())
	{
		// On some SourceMod builds Flush() can report false for normal files.
		// The close below still flushes buffered output, so this is not fatal.
	}

	delete seen;
	delete input;
	delete output;

	return writeSucceeded;
}

bool CommitTemporaryVmf(const char[] originalPath, const char[] temporaryPath, char[] backupPath, int backupMaxlen)
{
	Format(backupPath, backupMaxlen, "%s.mle_backup", originalPath);

	if (FileExists(backupPath) && !DeleteFile(backupPath))
	{
		PrintToServer("[LENSFLARE Editor] Cannot replace old VMF backup: %s", backupPath);
		return false;
	}

	if (!RenameFile(backupPath, originalPath))
	{
		PrintToServer("[LENSFLARE Editor] Cannot create VMF backup: %s", backupPath);
		return false;
	}

	if (!RenameFile(originalPath, temporaryPath))
	{
		PrintToServer("[LENSFLARE Editor] Cannot replace the original VMF with the exported file.");

		if (!RenameFile(originalPath, backupPath))
			PrintToServer("[LENSFLARE Editor] CRITICAL: failed to restore the original VMF from backup.");

		return false;
	}

	return true;
}

bool ExportLensFlareToCurrentMapVmf(int entity)
{
	if (!IsLensFlareEntity(entity))
	{
		PrintToServer("[LENSFLARE Editor] Cannot export: entity %d is not a valid env_lensflare.", entity);
		return false;
	}

	int hammerId = GetLensFlareHammerId(entity);
	if (hammerId <= 0)
	{
		PrintToServer("[LENSFLARE Editor] Cannot export env_lensflare %d: m_iHammerID is %d. Only map-created entities with a preserved Hammer ID can be written back to VMF.", entity, hammerId);
		return false;
	}

	char vmfPath[VMF_PATH_MAX];
	if (!ResolveCurrentMapVmfPath(vmfPath, sizeof(vmfPath)))
		return false;

	int entityHeaderLine;
	int entityOpenBraceLine;
	int entityCloseBraceLine;
	bool hasChangeMarker;

	VmfEntitySearchResult searchResult = FindVmfEntityBlock(
		vmfPath,
		hammerId,
		entityHeaderLine,
		entityOpenBraceLine,
		entityCloseBraceLine,
		hasChangeMarker);

	if (searchResult == VmfEntitySearch_NotFound)
	{
		PrintToServer("[LENSFLARE Editor] Cannot export: no VMF entity block with \"id\" \"%d\" was found.", hammerId);
		return false;
	}

	if (searchResult == VmfEntitySearch_WrongClass)
	{
		PrintToServer("[LENSFLARE Editor] Cannot export: VMF id %d exists, but its classname is not env_lensflare.", hammerId);
		return false;
	}

	if (searchResult == VmfEntitySearch_Duplicate)
	{
		PrintToServer("[LENSFLARE Editor] Cannot export: VMF contains multiple entity blocks with id %d.", hammerId);
		return false;
	}

	StringMap values = new StringMap();
	ArrayList keys = new ArrayList(ByteCountToCells(VMF_KEY_MAX));

	if (!BuildLensFlareVmfValues(entity, values, keys))
	{
		delete values;
		delete keys;
		return false;
	}

	char temporaryPath[VMF_PATH_MAX];
	Format(temporaryPath, sizeof(temporaryPath), "%s.mle_tmp", vmfPath);

	if (FileExists(temporaryPath) && !DeleteFile(temporaryPath))
	{
		PrintToServer("[LENSFLARE Editor] Cannot remove stale temporary file: %s", temporaryPath);
		delete values;
		delete keys;
		return false;
	}

	bool rewritten = RewriteLensFlareVmf(
		vmfPath,
		temporaryPath,
		entityHeaderLine,
		entityOpenBraceLine,
		entityCloseBraceLine,
		hasChangeMarker,
		values,
		keys);

	delete values;
	delete keys;

	if (!rewritten)
	{
		if (FileExists(temporaryPath))
			DeleteFile(temporaryPath);

		PrintToServer("[LENSFLARE Editor] Cannot export: failed while writing temporary VMF.");
		return false;
	}

	char backupPath[VMF_PATH_MAX];
	if (!CommitTemporaryVmf(vmfPath, temporaryPath, backupPath, sizeof(backupPath)))
	{
		if (FileExists(temporaryPath))
			DeleteFile(temporaryPath);
		return false;
	}

	PrintToServer(
		"[LENSFLARE Editor] Exported env_lensflare %d (Hammer ID %d) to %s. Previous VMF saved as %s.",
		entity,
		hammerId,
		vmfPath,
		backupPath);

	return true;
}

public void OnSaveToVmfChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bSyncingConVars)
		return;

	int entity = GetConVarInt(h_flare_save_to_vmf);

	if (entity >= 0)
		ExportLensFlareToCurrentMapVmf(entity);

	// Reset the trigger so exporting the same entity again still causes a
	// ConVar change and therefore another export.
	g_bSyncingConVars = true;
	SetConVarInt(h_flare_save_to_vmf, -1);
	g_bSyncingConVars = false;
}


void SplitFlareParameters(const char[] input, char[] functionName, int functionMaxlen, char[] parameters, int parametersMaxlen)
{
	char value[256];
	strcopy(value, sizeof(value), input);
	TrimString(value);

	functionName[0] = '\0';
	parameters[0] = '\0';

	int separator = FindCharInString(value, ' ');
	if (separator == -1)
	{
		strcopy(functionName, functionMaxlen, value);
		return;
	}

	value[separator] = '\0';
	strcopy(functionName, functionMaxlen, value);

	int readPos = separator + 1;
	while (value[readPos] == ' ')
		readPos++;

	int writePos = 0;
	while (value[readPos] != '\0' && writePos < parametersMaxlen - 1)
	{
		parameters[writePos++] = value[readPos++];
	}
	parameters[writePos] = '\0';
	TrimString(parameters);
}

void UpdateFlareEntityReferences(int oldflare, int newflare)
{
	if (!IsLensFlareEntity(newflare))
		return;

	int copySource = GetConVarInt(h_flare_ent_cop);

	g_bSyncingConVars = true;
	SetConVarInt(h_flare_ent_ind, newflare);

	// If sv_hcad_mle_flare_copy pointed at the entity that was replaced,
	// keep it pointed at the replacement too.
	if (copySource == oldflare)
		SetConVarInt(h_flare_ent_cop, newflare);

	g_bSyncingConVars = false;
}

int GetConfiguredCopySource()
{
	int source = GetConVarInt(h_flare_ent_cop);
	if (source == -1)
		source = GetConVarInt(h_flare_ent_ind);

	return source;
}

bool CopyFlareToEditorConVars(int source, bool printResult)
{
	if (!IsLensFlareEntity(source))
	{
		if (printResult)
			PrintToServer("[LENSFLARE Editor] The copy source is not a valid env_lensflare entity.");
		return false;
	}

	int number = GetConVarInt(h_flare_key_num);
	if (number < 1 || number > 20)
		return false;

	char index[3];
	FormatFlareNumber(number, index, sizeof(index));

	char propName[64];
	char value[256];
	char functionName[32];
	char parameters[224];
	float vectorValue[3];
	int packedColor;

	g_bSyncingConVars = true;

	// Selected flare element: texture.
	Format(propName, sizeof(propName), "m_strFlare%s_texture", index);
	GetEntPropString(source, Prop_Data, propName, value, sizeof(value));
	SetConVarString(h_flare_key_tex, value);

	// Selected flare element: function and its parameters are stored together.
	Format(propName, sizeof(propName), "m_strFlare%s_params", index);
	GetEntPropString(source, Prop_Data, propName, value, sizeof(value));
	SplitFlareParameters(value, functionName, sizeof(functionName), parameters, sizeof(parameters));
	SetConVarString(h_flare_key_fnc, functionName);
	SetConVarString(h_flare_key_par, parameters);

	// Selected flare element: sizes.
	Format(propName, sizeof(propName), "m_flFlare%s_sizes", index);
	GetEntPropVector(source, Prop_Data, propName, vectorValue);
	FormatVectorValue(vectorValue, value, sizeof(value));
	SetConVarString(h_flare_key_siz, value);

	// Selected flare element: intensity.
	Format(propName, sizeof(propName), "m_flFlare%s_intensity", index);
	GetEntPropVector(source, Prop_Data, propName, vectorValue);
	FormatVectorValue(vectorValue, value, sizeof(value));
	SetConVarString(h_flare_key_int, value);

	// Selected flare element: packed BGR integer converted back to R G B.
	Format(propName, sizeof(propName), "m_flFlare%s_color", index);
	packedColor = GetEntProp(source, Prop_Data, propName);
	Format(value, sizeof(value), "%d %d %d", packedColor & 0xFF, (packedColor >> 8) & 0xFF, (packedColor >> 16) & 0xFF);
	SetConVarString(h_flare_key_col, value);

	// Entity-wide values.
	SetConVarFloat(h_flare_key_att, GetEntPropFloat(source, Prop_Data, "m_flFlareAttenuation"));
	SetConVarInt(h_flare_key_typ, GetEntProp(source, Prop_Data, "m_iFlareType"));
	SetConVarFloat(h_flare_key_gpz, GetEntPropFloat(source, Prop_Data, "m_flGlowProxySize"));
	SetConVarInt(h_flare_key_stl, GetEntProp(source, Prop_Data, "m_iFlareStyle"));

	GetEntPropVector(source, Prop_Data, "m_angRotation", vectorValue);
	FormatVectorValue(vectorValue, value, sizeof(value));
	SetConVarString(h_flare_key_ang, value);

	g_bSyncingConVars = false;

	if (printResult)
		PrintToServer("[LENSFLARE Editor] Loaded flare %02d values from env_lensflare %d into the editor ConVars.", number, source);

	return true;
}

bool CopyConfiguredFlareToEditor(bool printResult)
{
	return CopyFlareToEditorConVars(GetConfiguredCopySource(), printResult);
}

public void OnCopyChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bSyncingConVars)
		return;

	int source = GetConVarInt(h_flare_ent_cop);

	// -1 means that the currently edited entity is also the source.
	if (source == -1)
	{
		CopyConfiguredFlareToEditor(true);
		return;
	}

	if (!IsLensFlareEntity(source))
	{
		PrintToServer("[LENSFLARE Editor] sv_hcad_mle_flare_copy must contain a valid env_lensflare index or -1.");

		g_bSyncingConVars = true;
		SetConVarInt(h_flare_ent_cop, -1);
		g_bSyncingConVars = false;

		CopyConfiguredFlareToEditor(false);
		return;
	}

	CopyFlareToEditorConVars(source, true);
}

//when angles is changed
public void OnAngChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bSyncingConVars)
		return;

	int flare = GetConVarInt(h_flare_ent_ind);
	
	if(!IsLensFlareEntity(flare))
	{
		PrintToServer("[LENSFLARE Editor] No valid env_lensflare entity index in sv_hcad_mle_flare_index!");
		return;
	}
	
	//get angles
	char angles[256];
	GetConVarString(h_flare_key_ang, angles, sizeof(angles));
	
	DispatchKeyValue(flare, "angles", angles); //we don't need to create new flare for this, just change the value
	
	PrintToServer("[LENSFLARE Editor] Used new ANGLES value for this env_lensflare!");
}

//when attenuation is changed
public void OnAttChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bSyncingConVars)
		return;

	int flare = GetConVarInt(h_flare_ent_ind);
	
	if(!IsLensFlareEntity(flare))
	{
		PrintToServer("[LENSFLARE Editor] No valid env_lensflare entity index in sv_hcad_mle_flare_index!");
		return;
	}
	
	float attenuation = GetConVarFloat(h_flare_key_att);
	
	SetEntPropFloat(flare, Prop_Data, "m_flFlareAttenuation", attenuation);
	
	int newflare = CreateNewFlare(flare);
	
	UpdateFlareEntityReferences(flare, newflare);
	
	if(IsLensFlareEntity(newflare))
	{
		if(attenuation > 0)
		{
			PrintToServer("[LENSFLARE Editor] New ATTENUATION value for env_lensflare is used!");
		}
		else
		{
			PrintToServer("[LENSFLARE Editor] Now attenuation IS NOT USED (0 value) for this env_lensflare!");
		}
	}
	else
	{
		PrintToServer("[LENSFLARE Editor] New env_lensflare IS NOT CREATED!");	
	}
}

//when color is chsnged
public void OnColChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bSyncingConVars)
		return;

	int flare = GetConVarInt(h_flare_ent_ind);
	
	if(!IsLensFlareEntity(flare))
	{
		PrintToServer("[LENSFLARE Editor] No valid env_lensflare entity index in sv_hcad_mle_flare_index!");
		return;
	}
	
	int num = GetConVarInt(h_flare_key_num);
	
	char keyvalue[128];
	
	if (num >= 1 && num <= 9)
	{
		Format(keyvalue, sizeof(keyvalue), "m_flFlare0%d_color", num);
	}
	else
	{
		Format(keyvalue, sizeof(keyvalue), "m_flFlare%d_color", num);
	}
	
	int len = strlen(newValue);
    char numBuf[16];
    int bufPos = 0;
    int part = 0; // 0 = r, 1 = g, 2 = b

    int r = 0;
	int g = 0;
	int b = 0;

	//get integer values from the string (3 times) by skipping space
    for (int i = 0; i <= len; i++)
    {
        char c = newValue[i];

        if (c == ' ' || c == '\0')
        {
            numBuf[bufPos] = '\0';
            int val = StringToInt(numBuf);

            if (part == 0)
                r = val;
            else if (part == 1)
                g = val;
            else if (part == 2)
                b = val;

            bufPos = 0;
            part++;

            if (c == '\0' || part > 2)
                break;
        }
        else
        {
            if (bufPos < sizeof(numBuf) - 1)
            {
                numBuf[bufPos++] = c;
            }
        }
    }


	int rgb = (b << 16) | (g << 8) | r; //calc int value for the rgb color
	
	SetEntProp(flare, Prop_Data, keyvalue, rgb);
	
	int newflare = CreateNewFlare(flare);
	
	UpdateFlareEntityReferences(flare, newflare);
	
	if(IsLensFlareEntity(newflare))
	{
		PrintToServer("[LENSFLARE Editor] New COLOR for env_lensflare is used!");
	}
	else
	{
		PrintToServer("[LENSFLARE Editor] New env_lensflare IS NOT CREATED!");	
	}
}

//when function is changed
public void OnFncChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bSyncingConVars)
		return;

	int flare = GetConVarInt(h_flare_ent_ind);

	if (!IsLensFlareEntity(flare))
	{
		PrintToServer("[LENSFLARE Editor] No valid env_lensflare entity index in sv_hcad_mle_flare_index!");
		return;
	}

	char func[128];
	strcopy(func, sizeof(func), newValue);

	int count = 0;
	if (StrEqual(func, "DISK") || StrEqual(func, "CLA"))
		count = 3;
	else if (StrEqual(func, "BOW"))
		count = 1;
	else if (StrEqual(func, "DISKH"))
		count = 4;
	else if (StrEqual(func, "RAY"))
		count = 2;
	else
	{
		PrintToServer("[LENSFLARE Editor] This function doesn't exist for the default Black Mesa env_lensflare. CLA is used instead.");
		strcopy(func, sizeof(func), "CLA");
		count = 3;

		g_bSyncingConVars = true;
		SetConVarString(h_flare_key_fnc, func);
		g_bSyncingConVars = false;
	}

	int num = GetConVarInt(h_flare_key_num);
	if (num < 1 || num > 20)
	{
		PrintToServer("[LENSFLARE Editor] No valid flare element number in sv_hcad_mle_flare_num!");
		return;
	}

	char parameters[256];
	GetConVarString(h_flare_key_par, parameters, sizeof(parameters));

	char parts[5][32];
	int found = ExplodeString(parameters, " ", parts, sizeof(parts), sizeof(parts[]));

	char outStr[256];
	strcopy(outStr, sizeof(outStr), func);
	for (int i = 0; i < count && i < found; i++)
		Format(outStr, sizeof(outStr), "%s %s", outStr, parts[i]);

	char keyvalue[128];
	if (num <= 9)
		Format(keyvalue, sizeof(keyvalue), "Flare0%d_params", num);
	else
		Format(keyvalue, sizeof(keyvalue), "Flare%d_params", num);

	DispatchKeyValue(flare, keyvalue, outStr);

	int newflare = CreateNewFlare(flare);
	UpdateFlareEntityReferences(flare, newflare);

	if (IsLensFlareEntity(newflare))
		PrintToServer("[LENSFLARE Editor] Function %s is used and env_lensflare was recreated!", func);
	else
		PrintToServer("[LENSFLARE Editor] New env_lensflare IS NOT CREATED!");
}
//when glow proxy size is changed
public void OnGpzChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bSyncingConVars)
		return;

	int flare = GetConVarInt(h_flare_ent_ind);
	
	if(!IsLensFlareEntity(flare))
	{
		PrintToServer("[LENSFLARE Editor] No valid env_lensflare entity index in sv_hcad_mle_flare_index!");
		return;
	}
	
	float gpz = GetConVarFloat(h_flare_key_gpz);
	
	SetEntPropFloat(flare, Prop_Data, "m_flGlowProxySize", gpz);
	
	int newflare = CreateNewFlare(flare);
	
	UpdateFlareEntityReferences(flare, newflare);
	
	if(IsLensFlareEntity(newflare))
	{
		PrintToServer("[LENSFLARE Editor] New GLOW PROXY SIZE for env_lensflare is used!");
	}
	else
	{
		PrintToServer("[LENSFLARE Editor] New env_lensflare IS NOT CREATED!");	
	}
}

//when ent index changed
public void OnIndChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bSyncingConVars)
		return;

	int flare = GetConVarInt(h_flare_ent_ind); //get int (ent index)
	
	char classname[64];
	
	//check if is a valid entity
	if(!IsLensFlareEntity(flare))
	{
		PrintToServer("[LENSFLARE Editor] This entity doesn't exist!");
		g_bSyncingConVars = true;
		SetConVarInt(h_flare_ent_ind, -1);
		g_bSyncingConVars = false;
		return;
	}
	else
	{
		GetEntityClassname(flare, classname, sizeof(classname)); //get classname
	}
	
	//do not accept if is not env_lensflare and set -1 (def value)
	if(!StrEqual(classname, "env_lensflare"))
	{
		PrintToServer("[LENSFLARE Editor] It is not env_lensflare, the value was set to -1!");
		g_bSyncingConVars = true;
		SetConVarInt(h_flare_ent_ind, -1);
		g_bSyncingConVars = false;
		return;
	}
	
	else
	{
		PrintToServer("[LENSFLARE Editor] It is a valid env_lensflare entity."); //accept if everything is all right

		if (GetConVarInt(h_flare_ent_cop) == -1)
			CopyFlareToEditorConVars(flare, false);
	}
}

//when intensity is changed
public void OnIntChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bSyncingConVars)
		return;

	int flare = GetConVarInt(h_flare_ent_ind);
	
	if(!IsLensFlareEntity(flare))
	{
		PrintToServer("[LENSFLARE Editor] No valid env_lensflare entity index in sv_hcad_mle_flare_index!");
		return;
	}
	
	char intensity[256];
	GetConVarString(h_flare_key_int, intensity, sizeof(intensity));
	
	int num = GetConVarInt(h_flare_key_num);
	
	char keyvalue[128];
	
	if (num >= 1 && num <= 9)
	{
		Format(keyvalue, sizeof(keyvalue), "Flare0%d_intensity", num);
	}
	else
	{
		Format(keyvalue, sizeof(keyvalue), "Flare%d_intensity", num);
	}
	
	DispatchKeyValue(flare, keyvalue, intensity);
	
	int newflare = CreateNewFlare(flare);
	
	UpdateFlareEntityReferences(flare, newflare);
	
	if(IsLensFlareEntity(newflare))
	{
		PrintToServer("[LENSFLARE Editor] Used new INTENSITY value for this env_lensflare!");
	}
	else
	{
		PrintToServer("[LENSFLARE Editor] New env_lensflare IS NOT CREATED!");	
	}
}

//when lens number changed
public void OnNumChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bSyncingConVars)
		return;

	int num = GetConVarInt(h_flare_key_num);

	if (num < 1 || num > 20)
	{
		g_bSyncingConVars = true;
		SetConVarInt(h_flare_key_num, 1);
		g_bSyncingConVars = false;
	}

	CopyConfiguredFlareToEditor(false);
}
//when parameter value changed
public void OnParChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bSyncingConVars)
		return;

	//get flare and check if is valid
	int flare = GetConVarInt(h_flare_ent_ind);
	
	if(!IsLensFlareEntity(flare))
	{
		PrintToServer("[LENSFLARE Editor] No valid env_lensflare entity index in sv_hcad_mle_flare_index!");
		return;
	}
	
	
	int count = 0;
	
	char func[128];
	GetConVarString(h_flare_key_fnc, func, sizeof(func));
	
	//find out how many numbers we need to set (different for different funcs)
    if (StrEqual(func, "DISK"))	
	{
        count = 3;
	}
    else if (StrEqual(func, "CLA"))	
	{
        count = 3;
	}
    else if (StrEqual(func, "BOW"))
	{
        count = 1;
	}
    else if (StrEqual(func, "DISKH"))
	{
        count = 4;
	}
    else if (StrEqual(func, "RAY"))
	{
        count = 2;
	}
	
	//created string that we will use as a value for the property
	char outStr[256];
    char parts[5][32];
    int found = ExplodeString(newValue, " ", parts, sizeof(parts), sizeof(parts[]));

    Format(outStr, sizeof(outStr), "%s", func);

	for (int i = 0; i < count && i < found; i++)
	{
		Format(outStr, sizeof(outStr), "%s %s", outStr, parts[i]);
	}
	
	//get number and use it to define what lens we want to change
	int num = GetConVarInt(h_flare_key_num);
	
	//if 1-9 - add 0 before the number
	char keyvalue[128];
	if (num >= 1 && num <= 9)
	{
		Format(keyvalue, sizeof(keyvalue), "Flare0%d_params", num);
	}
	else
	{
		Format(keyvalue, sizeof(keyvalue), "Flare%d_params", num);
	}
	
	DispatchKeyValue(flare, keyvalue, outStr); //change value is the keyvalue
	
	//create new flare to change lensflare and get entity index from it
	int newflare = CreateNewFlare(flare);
	
	UpdateFlareEntityReferences(flare, newflare); //use new flare so the user don't need to reset value every time something changed
	
	if(IsLensFlareEntity(newflare))
	{
		PrintToServer("[LENSFLARE Editor] New PARAMETERS for env_lensflare is used!"); //say everything is all right
	}
	else
	{
		PrintToServer("[LENSFLARE Editor] New env_lensflare IS NOT CREATED!");	//if no new flare - warn
	}
}

//when sizes is changed
public void OnSizChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bSyncingConVars)
		return;

	int flare = GetConVarInt(h_flare_ent_ind);
	
	if(!IsLensFlareEntity(flare))
	{
		PrintToServer("[LENSFLARE Editor] No valid env_lensflare entity index in sv_hcad_mle_flare_index!");
		return;
	}
	
	char sizes[256];
	GetConVarString(h_flare_key_siz, sizes, sizeof(sizes));
	
	int num = GetConVarInt(h_flare_key_num);
	
	char keyvalue[128];
	
	if (num >= 1 && num <= 9)
	{
		Format(keyvalue, sizeof(keyvalue), "Flare0%d_sizes", num);
	}
	else
	{
		Format(keyvalue, sizeof(keyvalue), "Flare%d_sizes", num);
	}
	
	DispatchKeyValue(flare, keyvalue, sizes);
	
	int newflare = CreateNewFlare(flare);
	
	UpdateFlareEntityReferences(flare, newflare);
	
	if(IsLensFlareEntity(newflare))
	{
		PrintToServer("[LENSFLARE Editor] Used new SIZE values for this env_lensflare!");
	}
	else
	{
		PrintToServer("[LENSFLARE Editor] New env_lensflare IS NOT CREATED!");	
	}
}

//when style is changed
public void OnStlChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bSyncingConVars)
		return;

	int flare = GetConVarInt(h_flare_ent_ind);
	
	if(!IsLensFlareEntity(flare))
	{
		PrintToServer("[LENSFLARE Editor] No valid env_lensflare entity index in sv_hcad_mle_flare_index!");
		return;
	}
	
	int style = GetConVarInt(h_flare_key_stl);
	char stylenum[128];
	
	//if 1-12 set the value, if no - use def
	if (style >= 0 && style <= 12)
	{
		Format(stylenum, sizeof(stylenum), "%d", style);
		DispatchKeyValue(flare, "FlareStyle", stylenum);
		
		int newflare = CreateNewFlare(flare);
	
		UpdateFlareEntityReferences(flare, newflare);
		
		if(IsLensFlareEntity(newflare))
		{
			PrintToServer("[LENSFLARE Editor] New STYLE for env_lensflare is used!");
		}
		else
		{
			PrintToServer("[LENSFLARE Editor] New env_lensflare IS NOT CREATED!");	
		}
	}
	else
	{
		PrintToServer("[LENSFLARE Editor] The value IS NOT valid! Used 0 now.");
		g_bSyncingConVars = true;
		SetConVarInt(h_flare_key_stl, 0);
		g_bSyncingConVars = false;
		return;
	}
}

//when texture is changed
public void OnTexChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bSyncingConVars)
		return;

	int flare = GetConVarInt(h_flare_ent_ind);
	
	if(!IsLensFlareEntity(flare))
	{
		PrintToServer("[LENSFLARE Editor] No valid env_lensflare entity index in sv_hcad_mle_flare_index!");
		return;
	}
	
	int num = GetConVarInt(h_flare_key_num);
	
	char keyvalue[128];
	
	if (num >= 1 && num <= 9)
	{
		Format(keyvalue, sizeof(keyvalue), "Flare0%d_texture", num);
	}
	else
	{
		Format(keyvalue, sizeof(keyvalue), "Flare%d_texture", num);
	}
	
	DispatchKeyValue(flare, keyvalue, newValue);
	
	int newflare = CreateNewFlare(flare);
	
	UpdateFlareEntityReferences(flare, newflare);
	
	if(IsLensFlareEntity(newflare))
	{
		PrintToServer("[LENSFLARE Editor] New TEXTURE for env_lensflare is used!");
	}
	else
	{
		PrintToServer("[LENSFLARE Editor] New env_lensflare IS NOT CREATED!");	
	}
}
//when lensflare type (NORMAL or SUN) is changed
public void OnTypChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bSyncingConVars)
		return;

	int flare = GetConVarInt(h_flare_ent_ind);
	
	if(!IsLensFlareEntity(flare))
	{
		PrintToServer("[LENSFLARE Editor] No valid env_lensflare entity index in sv_hcad_mle_flare_index!");
		return;
	}
	
	int typ = GetConVarInt(h_flare_key_typ); //get new  type we want to set
	
	SetEntProp(flare, Prop_Data, "m_iFlareType", typ); //change value is the keyvalue
	
	int newflare = CreateNewFlare(flare);
	
	UpdateFlareEntityReferences(flare, newflare);
	
	if(IsLensFlareEntity(newflare))
	{
		//say what type used now
		if(typ >= 1)
		{
			PrintToServer("[LENSFLARE Editor] Used SUN FLARE type for this env_lensflare!");
		}
		else
		{
			PrintToServer("[LENSFLARE Editor] Used NORMAL type for this env_lensflare!");
		}
	}
	else
	{
		PrintToServer("[LENSFLARE Editor] New env_lensflare IS NOT CREATED!");	
	}
}