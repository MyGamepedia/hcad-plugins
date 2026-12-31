#pragma semicolon 1
#pragma newdecls required
#define CBASENPC_BLACKMESA

#include <sourcemod>
#include <sdkhooks>
#include <sdktools>
#include <sdktools_functions>
#include <dhooks>
#include <cbasenpc>

public void OnPluginStart()
{
	//add gonarch_actor class
	CEntityFactory gonactor = new CEntityFactory("gonarch_actor", Hook_GonarchActor_Constructor); 
	gonactor.DeriveFromClass("generic_actor");
    gonactor.BeginDataMapDesc("CGonarch_Actor");
	gonactor
	.DefineIntField("m_bIsDead", 1) //''i'm dead'' field
	.EndDataMapDesc();
	gonactor.Install();
}

//-----------------------------------------------------------------------------
// Purpose: gonarch_actor constructor.
//-----------------------------------------------------------------------------
void Hook_GonarchActor_Constructor(int iEntRef)
{
	int iGon = EntRefToEntIndex(iEntRef);
	
	SDKHook(iGon, SDKHook_OnTakeDamage, Hook_GonActorTakeDamage); //damage method hook
	SDKHook(iGon, SDKHook_SpawnPost, Hook_GonActorSpawnPost);
	SetEntProp(iGon, Prop_Data, "m_bIsDead", 0); //we are not dead by def
}

//-----------------------------------------------------------------------------
// Purpose: Set alien blood type.
//-----------------------------------------------------------------------------
public void Hook_GonActorSpawnPost(int iEntIndex)
{
	SetEntProp(iEntIndex, Prop_Data, "m_bloodColor", 2); //set alien blood type 
}

//-----------------------------------------------------------------------------
// Purpose: Custom damage logic.
//-----------------------------------------------------------------------------
public Action Hook_GonActorTakeDamage(int iVictim, int& iAttacker, int& iInflictor, float& flDamage, int& iDamageType)
{
	//we are dead, set health back but don't do anything
	if (GetEntProp(iVictim, Prop_Data, "m_bIsDead"))
	{
		SetEntProp(iVictim, Prop_Data, "m_iHealth", 99999);
		return Plugin_Handled;
	}
	
	int iCurHealth = GetEntProp(iVictim, Prop_Data, "m_iHealth");
	
	float iHPWillHave = iCurHealth - flDamage;
	
	//we are not going to die
	if (iHPWillHave > 1)
		return Plugin_Continue;
		
	int iLogicRelay = CreateEntityByName("logic_relay");
	
	//don't let it die, instead, try next time, if we didn't managed to create logic_relay
	if (iLogicRelay == -1)
		return Plugin_Handled;
	
	SetEntProp(iVictim, Prop_Data, "m_iHealth", 99999);
	
	DispatchSpawn(iLogicRelay); //spawn
	
	//output logic relay will use
	SetVariantString("OnTrigger relay_deathlogic:Trigger::0.0:1");
	AcceptEntityInput(iLogicRelay, "AddOutput", -1, -1, 0);
	AcceptEntityInput(iLogicRelay, "Trigger", -1, -1, 0);
	
	SetEntProp(iVictim, Prop_Data, "m_bIsDead", 1); //we are dead now
	
	return Plugin_Handled;
}