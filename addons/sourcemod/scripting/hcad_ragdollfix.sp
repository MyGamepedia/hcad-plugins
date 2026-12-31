#pragma semicolon 1
#pragma newdecls required
#include <sourcemod>
#include <sdktools>
#include <dhooks>
#include <sdkhooks>
#include <sourcescramble>
// The caller's 1024-entry stack buffer is private to CalculatePhysicsImpactDamage.
// Guard the count there as well as rejecting stale owners in the detours.
MemoryPatch impactBound;
bool boundActive;
bool g_bLinux;
MemoryPatch g_hEndTouchNullBody;
bool g_bEndTouchPatched;
int g_iRefHandleOffset;
int g_iOwnerGetterOffset;

//-----------------------------------------------------------------------------
// Purpose: Validate the continuation targets outside the two inline patch ranges.
//-----------------------------------------------------------------------------
void PrepareLinuxGuards( GameData data, Address impact )
{
	// Counts above 1024 and negative counts take the original zero-damage exit.
	// Empty lists skip the loop, and nonempty lists enter at the first body read.
	if ( LoadFromAddress( impact + 0x57, NumberType_Int32 ) != 0x8BB7048B
		|| LoadFromAddress( impact + 0x68, NumberType_Int32 ) != 0xEFD4958B
		|| LoadFromAddress( impact + 0x106, NumberType_Int32 ) != 0x8B0C458B )
	{
		SetFailState( "Unexpected Linux impact loop targets" );
	}

	// GCC folded the contact helper into EndTouch. The null path must advance
	// the index without creating or destroying an IPhysicsFrictionSnapshot.
	Address contact = Entry( data, "CountPhysicsObjectEntityContacts" );
	if ( LoadFromAddress( contact + 0x4B, NumberType_Int32 ) != 0x014090FF
		|| LoadFromAddress( contact + 0xB9, NumberType_Int32 ) != 0xEFC08583
		|| LoadFromAddress( contact + 0xCC, NumberType_Int16 ) != 0x850F
		|| LoadFromAddress( contact + 0xCE, NumberType_Int32 ) != -0xA3 )
	{
		SetFailState( "Unexpected Linux EndTouch loop targets" );
	}

	g_hEndTouchNullBody = MemoryPatch.CreateFromConf( data, "EndTouchNullBody" );
	if ( !g_hEndTouchNullBody || !g_hEndTouchNullBody.Validate() )
	{
		SetFailState( "Cannot validate EndTouchNullBody" );
	}
}

//-----------------------------------------------------------------------------
// Purpose: Check the platform-specific object list loop before enabling either guard.
//-----------------------------------------------------------------------------
void PrepareImpactGuard( GameData data )
{
	Address start = Entry( data, "CalculatePhysicsImpactDamage::ObjectList" );
	if ( g_bLinux )
	{
		PrepareLinuxGuards( data, start );
	}
	else
	{
		Address loop = start + 0x35;
		Address exitZero = start - 0x139;
		// The stock JNE must already use the zero-damage epilogue.
		if ( LoadFromAddress( loop, NumberType_Int32 ) != 0xFC858C8B
			|| LoadFromAddress( start + 0x66, NumberType_Int32 ) != 0xEFEC858B
			|| LoadFromAddress( exitZero, NumberType_Int32 ) != 0x5E5FEED9
			|| LoadFromAddress( loop + 0x16, NumberType_Int16 ) != 0x850F
			|| LoadFromAddress( loop + 0x18, NumberType_Int32 ) != -0x18A )
		{
			SetFailState( "Unexpected CalculatePhysicsImpactDamage branch targets" );
		}
	}

	impactBound = MemoryPatch.CreateFromConf( data, "ImpactCountBounds" );
	if ( !impactBound || !impactBound.Validate() )
	{
		SetFailState( "Cannot validate ImpactCountBounds" );
	}
}

public void OnPluginEnd()
{
	if ( g_bEndTouchPatched )
	{
		g_hEndTouchNullBody.Disable();
	}
	delete g_hEndTouchNullBody;

    if (boundActive)
        impactBound.Disable();
    delete impactBound;
}


public Plugin myinfo = {
    name = "HCAD Ragdoll Fix", author = "Codex", version = "1.7.1",
    description = "Black Mesa x86 restore and ragdoll collision guards"
};

// CBaseEntityList::m_EntPtrArray in this BMS build. Only the engine table
// may supply an address to dereference. GameData from a body can be stale.
#define ENT_SLOTS 8192
Address listGlobal, pureCall, paused;
StringMap slots;
char previous[ENT_SLOTS][16];
int rejected, pureVirtual;
bool indexed;
DynamicDetour freezeObject;
int freezeGuards, normalizedRemovals, normalizedOverlays;

// The Win32 DHooks detour thunk uses CDQ when pushing ThisPointer_Address.
// SDKCall and LoadAddressFromAddress zero-extend uintptr_t. Keep the same
// 32 pointer bits for comparisons, including addresses at/above 0x80000000.
Address NormalizeThisPointer(Address value)
{
    if (value >= 0) return value;
    int64 unit = 65536;
    return value + unit*unit;
}

void Remember(int slot, Address list)
{
    Address entity = LoadAddressFromAddress(list+4+16*slot);
    Forget(slot);
    if (!entity) return;
    Int64ToStringEx(entity, previous[slot], sizeof(previous[]));
    slots.SetValue(previous[slot], slot);
}

public void OnMapStart()
{
    indexed = false;
    slots.Clear();
    Address list = LoadAddressFromAddress(listGlobal);
    if (!list || !IsValidEntity(0) || LoadAddressFromAddress(list+4) != GetEntityAddress(0))
        SetFailState("Entity list layout mismatch");
    for (int i; i<ENT_SLOTS; i++)
    {
        previous[i][0] = 0;
        Remember(i, list);
    }
    freezeGuards = 0;
    missingZero = missingChild = badCount = 0;
    frictionCalls = frictionBadOwner = frictionBadMethod = 0;
    indexed = true;
    LogMessage("HCAD 1.7.1: ragdoll guards ready, %d owners", slots.Size);
}

public void OnMapEnd()
{
    indexed = false;
    slots.Clear();
    normalizedRemovals = normalizedOverlays = 0;
    globalCalls = overlays = cleaned = declined = 0;
    depth = 0;
    transitionInfo = Address_Null;
}

public void OnEntityCreated(int entity, const char[] classname)
{
    if (indexed && entity != -1) Remember(entity & (ENT_SLOTS-1), LoadAddressFromAddress(listGlobal));
}

public void OnEntityDestroyed(int entity)
{
    if (!indexed || entity == -1) return;
    Forget(entity & (ENT_SLOTS-1));
}

void Forget(int slot)
{
    if (!previous[slot][0]) return;
    int old;
    if (slots.GetValue(previous[slot], old) && old == slot) slots.Remove(previous[slot]);
    previous[slot][0] = 0;
}

public void OnClientPutInServer(int client)
{
    if (indexed) Remember(client, LoadAddressFromAddress(listGlobal));
}

bool UsableOwner(Address owner, Address list)
{
    char key[24];
    Int64ToStringEx(owner, key, sizeof(key));
    int slot;
    if (!slots.GetValue(key, slot)) return false;
    Address current = LoadAddressFromAddress(list+4+16*slot);
    if (current != owner) return false;
	// A destructing entity can stay visible after its vtable has changed
	// to a base table with a pure virtual GetRefEHandle entry.
    Address table = LoadAddressFromAddress(current);
    if (!table) return false;
    Address method = LoadAddressFromAddress( table + g_iRefHandleOffset );
    if (!method || method == pureCall)
    {
        pureVirtual++;
        return false;
    }
    Address enumerateMethod = LoadAddressFromAddress(table+listMethod);
    if (!enumerateMethod || enumerateMethod == pureCall)
    {
        invalidLists++;
        return false;
    }
    return true;
}

int listMethod, cleared, extraBodies, badCollisions, badEnds, invalidLists;
DynamicDetour onRemove, postCollision, endTouch;
int root, count, group, first, stride, capacity, lastUpdateTick;
int missingZero, missingChild, badCount;
Handle castRagdoll, getGameFlags, baseRestore, removeEntity;
DynamicDetour restore, enumerate, update, penetrate, contacts;
int removed, filtered, skipped, ignored, empty;

int Offset(GameData data, const char[] name)
{
    int value = data.GetOffset(name);
    if (value <= 0) SetFailState("Missing offset %s", name);
    return value;
}

Address Entry(GameData data, const char[] name)
{
    Address addr = data.GetMemSig(name);
    if (!addr) SetFailState("Unresolved server signature: %s", name);
    return addr;
}

Handle Call(GameData data, const char[] name, bool member, bool result)
{
    StartPrepSDKCall(member ? SDKCall_Raw : SDKCall_Static);
    if (!PrepSDKCall_SetAddress(Entry(data, name))) SetFailState("Cannot prepare %s", name);
    if (!member) PrepSDKCall_AddParameter(SDKType_Address, SDKPass_Plain);
    if (result) PrepSDKCall_SetReturnInfo(SDKType_Address, SDKPass_Plain);
    Handle call = EndPrepSDKCall();
    if (!call) SetFailState("Cannot create SDKCall %s", name);
    return call;
}

public void OnPluginStart()
{
    char dir[64];
    GetGameFolderName(dir, sizeof(dir));
    if (!StrEqual(dir, "hcad", false) || Address_PointerSize != 4)
        SetFailState("Requires HCAD x86");

    GameData data = new GameData("xenbase.games");
    if (!data) SetFailState("Missing xenbase.games.txt");
	int operatingSystem = data.GetOffset( "_OS_Detector_" );
	if ( operatingSystem != 0 && operatingSystem != 1 )
	{
		SetFailState( "Missing or unsupported _OS_Detector_" );
	}
	g_bLinux = operatingSystem == 1;
	g_iRefHandleOffset = ( g_bLinux ? 3 : 2 ) * 4;
	g_iOwnerGetterOffset = Offset( data, "GetGameData" ) * 4;

    lastUpdateTick = Offset(data, "LastUpdateTick");
    root = Offset(data, "Root");
    count = Offset(data, "Count");
    group = Offset(data, "Group");
    first = Offset(data, "FirstBody");
    stride = Offset(data, "Stride");
    capacity = Offset(data, "Capacity");
    if ( root != ( g_bLinux ? 504 : 484 ) || count != ( g_bLinux ? 1200 : 1180 )
		|| group != count + 8 || first != count + 24 || stride != 24 || capacity != 24 )
        SetFailState("Inconsistent ragdoll layout");

    castRagdoll = Call(data, "Ragdoll_GetRagdoll", false, true);
    baseRestore = Call(data, "CBaseAnimating::OnRestore", true, false);
    removeEntity = Call(data, "UTIL_Remove", false, false);
    StartPrepSDKCall(SDKCall_Raw);
    PrepSDKCall_SetVirtual(Offset(data, "GetGameFlags"));
    PrepSDKCall_SetReturnInfo(SDKType_PlainOldData, SDKPass_Plain);
    getGameFlags = EndPrepSDKCall();
    if (!getGameFlags) SetFailState("Cannot prepare GetGameFlags");

    Address updateFn = Entry(data, "CRagdollProp::VPhysicsUpdate");
    // Only known 32-bit layouts. Check the root reload and group read before hooking.
	if ( g_bLinux )
	{
		Address listFn = Entry( data, "CRagdollProp::VPhysicsGetObjectList" );
		if ( LoadFromAddress( Entry( data, "CRagdollProp::OnRestore" ) + 0x19, NumberType_Int32 ) != root
			|| LoadFromAddress( listFn + 0x0D, NumberType_Int32 ) != count
			|| LoadFromAddress( listFn + 0x26, NumberType_Int32 ) != first
			|| LoadFromAddress( updateFn + 0x2B6, NumberType_Int32 ) != group
			|| LoadFromAddress( updateFn + 0x27, NumberType_Int32 ) != lastUpdateTick
			|| LoadFromAddress( updateFn + 0x2B, NumberType_Int16 ) != 0x840F )
		{
			SetFailState( "Unexpected ragdoll field accesses in server.so" );
		}
	}
    else if (LoadFromAddress(Entry(data, "CRagdollProp::OnRestore")+77, NumberType_Int32) != root
        || LoadFromAddress(updateFn+489, NumberType_Int32) != group
        || lastUpdateTick != 0x9A8 || LoadFromAddress(updateFn+42, NumberType_Int32) != lastUpdateTick
        || LoadFromAddress(updateFn+46, NumberType_Int16) != 0x840F)
        SetFailState("Unexpected field accesses in server.dll");

    // Hook concrete implementations, including calls on non-edict entities.
    restore = new DynamicDetour(Entry(data, "CRagdollProp::OnRestore"), CallConv_THISCALL, ReturnType_Void, ThisPointer_Address);
    enumerate = new DynamicDetour(Entry(data, "CRagdollProp::VPhysicsGetObjectList"), CallConv_THISCALL, ReturnType_Int, ThisPointer_Address);
    enumerate.AddParam(HookParamType_ObjectPtr);
    enumerate.AddParam(HookParamType_Int);
    update = new DynamicDetour(updateFn, CallConv_THISCALL, ReturnType_Void, ThisPointer_Address);
    update.AddParam(HookParamType_ObjectPtr);
    penetrate = new DynamicDetour(Entry(data, "CCollisionEvent::ShouldSolvePenetration"), CallConv_THISCALL, ReturnType_Int);
    for (int i; i < 4; i++) penetrate.AddParam(HookParamType_ObjectPtr);
    penetrate.AddParam(HookParamType_Float);
	if ( g_bLinux )
	{
		// GetAddress follows the relocated GOT slots. The PC-relative
		// displacements themselves are never valid pointers.
		listGlobal = data.GetAddress( "EntityListGlobal" );
		pureCall = data.GetAddress( "_purecall" );
		paused = data.GetAddress( "PhysicsPaused" );
	}
	else
	{
		contacts = new DynamicDetour( Entry( data, "CountPhysicsObjectEntityContacts" ), CallConv_CDECL, ReturnType_Int );
		contacts.AddParam( HookParamType_ObjectPtr );
		contacts.AddParam( HookParamType_ObjectPtr );
		listGlobal = LoadAddressFromAddress( Entry( data, "RestoreHandleLookup" ) + 15 );
		pureCall = Entry( data, "_purecall" );
		paused = LoadAddressFromAddress( Entry( data, "CCollisionEvent::ShouldSolvePenetration" ) + 11 );
	}
	if ( !listGlobal || !paused || !pureCall )
	{
		SetFailState( "Invalid server globals" );
	}
    slots = new StringMap();
    PrepareImpactGuard(data);
    PrepareCollisionGuards(data);
    PrepareOverlay(data);
    PrepareFriction(data);
    Address freezeFn = Entry(data, "CCollisionEvent::ShouldFreezeObject");
	if ( g_bLinux )
	{
		if ( LoadFromAddress( freezeFn + 0x3A, NumberType_Int16 ) != 0x90FF
			|| LoadFromAddress( freezeFn + 0x3C, NumberType_Int32 ) != 0x18C )
		{
			SetFailState( "Unexpected Linux ShouldFreezeObject dispatch" );
		}
	}
    else if (LoadFromAddress(freezeFn+0x39, NumberType_Int16) != 0x90FF
        || LoadFromAddress(freezeFn+0x3B, NumberType_Int32) != 0x188
        || LoadFromAddress(freezeFn+0x17B, NumberType_Int16) != 0x04C2)
        SetFailState("Unexpected ShouldFreezeObject dispatch");
    freezeObject = new DynamicDetour(freezeFn, CallConv_THISCALL, ReturnType_Bool);
    freezeObject.AddParam(HookParamType_ObjectPtr);
    delete data;

    if ( ( !g_bLinux && !contacts.Enable( Hook_Pre, Contacts ) ) || !penetrate.Enable(Hook_Pre, Penetration)
        || !update.Enable(Hook_Pre, Update) || !enumerate.Enable(Hook_Pre, ListBodies)
        || !restore.Enable(Hook_Pre, Restore) || !postCollision.Enable(Hook_Pre, AfterImpact)
        || !endTouch.Enable(Hook_Pre, EndContact) || !onRemove.Enable(Hook_Pre, Removing)
        || !friction.Enable(Hook_Pre, BeforeFriction)
        || !freezeObject.Enable(Hook_Pre, BeforeFreeze))
        SetFailState("Unable to install ragdoll detours");
    if (!impactBound.Enable())
        SetFailState("Failed to enable ImpactCountBounds");
    boundActive = true;
	if ( g_bLinux )
	{
		if ( !g_hEndTouchNullBody.Enable() )
		{
			impactBound.Disable();
			boundActive = false;
			SetFailState( "Failed to enable EndTouchNullBody" );
		}
		g_bEndTouchPatched = true;
	}
    RegServerCmd("hcad_ragdollfix_status", Status);
}

public Action Status(int args)
{
    PrintToServer("[HCAD] removed=%d filtered=%d null_contacts=%d skipped_updates=%d self_penetrations=%d", removed, filtered, empty, skipped, ignored);
    PrintToServer("[HCAD 1.7.1] indexed=%d rejected_pairs=%d pure_virtual=%d", indexed, rejected, pureVirtual);
    PrintToServer("[HCAD] global_calls=%d ragdoll_overlays=%d cleaned=%d declined=%d", globalCalls, overlays, cleaned, declined);
    PrintToServer("[HCAD] friction_calls=%d friction_bad_owner=%d friction_bad_method=%d", frictionCalls, frictionBadOwner, frictionBadMethod);
    PrintToServer("[HCAD] normalized_overlays=%d normalized_removals=%d freeze_guards=%d", normalizedOverlays, normalizedRemovals, freezeGuards);
    PrintToServer("[HCAD] missing_list0=%d missing_child=%d invalid_count=%d", missingZero, missingChild, badCount);
    PrintToServer("[HCAD] impact_bounds=%d inline_endtouch=%d", boundActive, g_bEndTouchPatched);
    PrintToServer("[HCAD] detached=%d extra=%d rejected_impacts=%d rejected_endtouch=%d invalid_lists=%d", cleared, extraBodies, badCollisions, badEnds, invalidLists);
    return Plugin_Handled;
}

public MRESReturn Restore(Address rawEnt)
{
    Address ent = NormalizeThisPointer(rawEnt);
    int n = LoadFromAddress(ent+count, NumberType_Int32);
    Address body = LoadAddressFromAddress(ent+root);
    if (body && n > 0 && n <= capacity) return MRES_Ignored;

    // Mirror the stock root fixup before base restore. Bound the destructor's loop.
    if (n < 0 || n > capacity)
        StoreToAddress(ent+count, n < 0 ? 0 : capacity, NumberType_Int32, false);
    StoreAddressToAddress(ent+first, body, false);
    StoreToAddress(ent+first+8, -1, NumberType_Int32, false);
    for (int i=4; i<=12; i+=4) StoreToAddress(ent+first-i, 0, NumberType_Int32, false);
    SDKCall(baseRestore, ent);
    SDKCall(removeEntity, ent);
    removed++;
    LogMessage("Scheduled invalid ragdoll for removal (count=%d, missing root=%d)", n, !body);
    return MRES_Supercede;
}

public MRESReturn ListBodies(Address rawEnt, DHookReturn ret, DHookParam args)
{
    Address ent = NormalizeThisPointer(rawEnt);
    Address dest = args.GetAddress(1);
    int limit = args.Get(2);
    int n = LoadFromAddress(ent+count, NumberType_Int32);
    // Preserve the native return path when no compaction is necessary.
    if (dest && n >= 0 && n <= capacity && n <= limit)
    {
        int i;
        while (i < n && LoadAddressFromAddress(ent+first+i*stride)) i++;
        if (i == n) return MRES_Ignored;
    }
    int written;
    // Compact only the caller's buffer. Bone indices in the ragdoll must stay stable.
    for (int i; dest && i<n && i<capacity && written<limit; i++)
    {
        Address body = LoadAddressFromAddress(ent+first+i*stride);
        if (!body) continue;
        StoreAddressToAddress(dest+4*written, body, false);
        written++;
    }
    if (written != n) filtered++;
    ret.Value = written;
    return MRES_Supercede;
}

public MRESReturn Contacts(DHookReturn ret, DHookParam args)
{
    if (args.GetAddress(1)) return MRES_Ignored;
    empty++;
    ret.Value = 0;
    return MRES_Supercede;
}

public MRESReturn Update(Address rawEnt, DHookParam args)
{
    Address ent = NormalizeThisPointer(rawEnt);
    // The original function returns immediately on subsequent calls for the
    // same tick. Avoid scanning the list once per active bone in that case.
    if (LoadFromAddress(ent+lastUpdateTick, NumberType_Int32) == GetGameTickCount())
        return MRES_Ignored;

    // The group can exist before OnRestore rebinds list[0]. The final pass
    // of RagdollSolveSeparation and the collision filter loop dereference
    // every slot. Do not compact the skeleton or mark this tick as processed.
    int n = LoadFromAddress(ent+count, NumberType_Int32);
    if (n <= 0 || n > capacity)
        badCount++;
    else if (LoadAddressFromAddress(ent+group))
    {
        int i;
        while (i < n && LoadAddressFromAddress(ent+first+i*stride)) i++;
        if (i == n) return MRES_Ignored;
        int hits;
        if (i == 0) hits = ++missingZero;
        else hits = ++missingChild;
        if (hits <= 3)
            LogMessage("Deferred VPhysicsUpdate owner=%li missing=list[%d] count=%d has_root=%d", ent, i, n, !!LoadAddressFromAddress(ent+root));
    }
    skipped++;
    return MRES_Supercede;
}

public MRESReturn Penetration(DHookReturn ret, DHookParam args)
{
    Address ent = args.GetAddress(3);
    // Match the engine's early return during level initialization.
    if (LoadFromAddress(paused, NumberType_Int8)) return MRES_Ignored;
    Address other = args.GetAddress(4);
    Address list = LoadAddressFromAddress(listGlobal);
    if (!indexed || !list || !ent || !other || !UsableOwner(ent, list)
        || (ent != other && !UsableOwner(other, list)))
    {
        rejected++;
        ret.Value = 0;
        return MRES_Supercede;
    }
    if (ent != other) return MRES_Ignored;
    Address obj = args.GetAddress(1);
    if (!obj || !(SDKCall(getGameFlags, obj) & 8)) return MRES_Ignored;
    Address rag;
    SDKCall(castRagdoll, rag, ent);
    if (rag && LoadAddressFromAddress(rag+group-count)) return MRES_Ignored;
    // Match the game's self-penetration branch. Never mutate joints in simulation.
    ignored++;
    ret.Value = 0;
    return MRES_Supercede;
}


// The owner accessors move by one slot on Linux because of the destructor pair.
// Only pass objects supplied by the engine or the current environment to them.
Address physEnvGlobal;
Handle getOwner, clearOwner, allBodies;



Handle PhysicsMethod(int slot, bool result, bool outputCount)
{
    StartPrepSDKCall(SDKCall_Raw);
    PrepSDKCall_SetVirtual(slot);
    if (outputCount)
        PrepSDKCall_AddParameter(SDKType_PlainOldData, SDKPass_Pointer, 0, VENCODE_FLAG_COPYBACK);
    else if (!result)
        PrepSDKCall_AddParameter(SDKType_Address, SDKPass_Plain, VDECODE_FLAG_ALLOWNULL);
    if (result) PrepSDKCall_SetReturnInfo(SDKType_Address, SDKPass_Plain);
    Handle method = EndPrepSDKCall();
    if (!method) SetFailState("Cannot prepare physics method %d", slot);
    return method;
}

void PrepareCollisionGuards(GameData data)
{
    listMethod = Offset(data, "GetObjectListSlot") * 4;
    int operand = Offset(data, "PhysEnvOperand");
	if ( g_bLinux )
	{
		if ( operand != 48 || listMethod != 0x2C0 || Offset( data, "GetGameData" ) != 18
			|| Offset( data, "SetGameData" ) != 17 || Offset( data, "EnvironmentList" ) != 48
			|| Offset( data, "GetGameFlags" ) != 20
			|| LoadFromAddress( Entry( data, "RagdollDestroy" ) + operand, NumberType_Int32 ) != -0xAA0 )
		{
			SetFailState( "Unsupported Linux VPhysics layout" );
		}
		physEnvGlobal = data.GetAddress( "PhysicsEnvironment" );
	}
	else
	{
		if ( operand != 34 || listMethod != 0x2BC || Offset( data, "GetGameData" ) != 17
			|| Offset( data, "SetGameData" ) != 16 || Offset( data, "EnvironmentList" ) != 47 )
		{
			SetFailState( "Unsupported Win32 VPhysics layout" );
		}
		physEnvGlobal = LoadAddressFromAddress( Entry( data, "RagdollDestroy" ) + operand );
	}
    if (!physEnvGlobal) SetFailState("Missing physenv");
    getOwner = PhysicsMethod(Offset(data, "GetGameData"), true, false);
    clearOwner = PhysicsMethod(Offset(data, "SetGameData"), false, false);
    allBodies = PhysicsMethod(Offset(data, "EnvironmentList"), true, true);

    onRemove = new DynamicDetour(Entry(data, "CRagdollProp::UpdateOnRemove"), CallConv_THISCALL, ReturnType_Void, ThisPointer_Address);
    postCollision = new DynamicDetour(Entry(data, "CCollisionEvent::PostCollision"), CallConv_THISCALL, ReturnType_Void);
    postCollision.AddParam(HookParamType_ObjectPtr);
    endTouch = new DynamicDetour(Entry(data, "CCollisionEvent::EndTouch"), CallConv_THISCALL, ReturnType_Void);
    for (int i; i<3; i++) endTouch.AddParam(HookParamType_ObjectPtr);
}

bool ListedBody(Address ent, Address body)
{
    int n = LoadFromAddress(ent+count, NumberType_Int32);
    for (int i; i<n && i<capacity; i++)
        if (LoadAddressFromAddress(ent+first+i*stride) == body) return true;
    return false;
}

//-----------------------------------------------------------------------------
// Purpose: Recognize the leaf GetGameData implementation before using the fast path.
//-----------------------------------------------------------------------------
bool IsPlainOwnerGetter( Address getter )
{
	if ( !g_bLinux )
	{
		return LoadFromAddress( getter, NumberType_Int32 ) == 0xC304418B;
	}

	// Linux takes this from the stack and returns the field at +4.
	return LoadFromAddress( getter, NumberType_Int32 ) == 0x8BE58955
		&& LoadFromAddress( getter + 4, NumberType_Int32 ) == 0x8B5D0845
		&& LoadFromAddress( getter + 7, NumberType_Int32 ) == 0xC304408B;
}

// DestroyObject can queue destruction. Clear only links to THIS retiring entity
// while the bodies are still registered. Never call DestroyObject a second time.
// Walk the environment rather than invoking methods on saved pointers.
public MRESReturn Removing(Address rawEnt)
{
    if (!indexed || !rawEnt) return MRES_Ignored;
    if (rawEnt < 0) normalizedRemovals++;
    Address ent = NormalizeThisPointer(rawEnt);
    Address env = LoadAddressFromAddress(physEnvGlobal);
    if (!env) return MRES_Ignored;
    Address objects;
    int total;
    SDKCall(allBodies, env, objects, total);
    if (!objects || total < 1 || total > 65536) return MRES_Ignored;

    // Cache the class only for this walk. The fast path is allowed solely for
    // a verified getter returning body+4 contents. Otherwise use the SDK.
    Address plainClass;
    int detached, extra;
    for (int i; i<total; i++)
    {
        Address body = LoadAddressFromAddress(objects+4*i);
        if (!body) continue;
        Address owner;
        Address vtable = LoadAddressFromAddress(body);
        if (!vtable) continue;
        if (!plainClass)
        {
			Address getter = LoadAddressFromAddress( vtable + g_iOwnerGetterOffset );
			if ( getter && IsPlainOwnerGetter( getter ) )
			{
				plainClass = vtable;
			}
        }
        if (vtable == plainClass && LoadAddressFromAddress(body+4) != ent) continue;
        SDKCall(getOwner, body, owner);
        if (owner != ent) continue;
        bool listed = ListedBody(ent, body);
        // Do not touch unrelated controllers or objects handed to another owner.
        if (!listed && !(SDKCall(getGameFlags, body) & 8)) continue;
        SDKCall(clearOwner, body, Address_Null);
        detached++;
        if (!listed) extra++;
    }
    cleared += detached;
    extraBodies += extra;
    if (extra && extraBodies <= 32)
        LogMessage("Removing ragdoll: detached %d bodies, including %d outside its list", detached, extra);
    return MRES_Ignored;
}

// Invalid pGameData must be rejected before the game invokes VPhysicsCollision
// or asks the contact partner for VPhysicsGetObjectList. No entity SDKCall on it.
bool ValidPair(Address a, Address b)
{
    if (!a || !b) return false;
    Address list = LoadAddressFromAddress(listGlobal);
    if (!list) return false;
    Address left, right;
    SDKCall(getOwner, a, left);
    SDKCall(getOwner, b, right);
    return left && right && UsableOwner(left, list) && (left == right || UsableOwner(right, list));
}

public MRESReturn AfterImpact(DHookParam args)
{
    if (!indexed) return MRES_Ignored;
    Address event = args.GetAddress(1);
    if (event && ValidPair(LoadAddressFromAddress(event), LoadAddressFromAddress(event+4)))
        return MRES_Ignored;
    badCollisions++;
    if (badCollisions <= 3) LogMessage("Skipped PostCollision with a missing or retired owner");
    return MRES_Supercede;
}

public MRESReturn EndContact(DHookParam args)
{
    if (!indexed || ValidPair(args.GetAddress(1), args.GetAddress(2))) return MRES_Ignored;
    badEnds++;
    return MRES_Supercede;
}

// RestoreGlobalEntity writes the destination EHANDLE immediately before
// invoking VPhysicsDestroyObject. The normal OnMapStart owner index is not ready yet.
DynamicDetour globalRestore, destroyRoot;
Handle forgetModel, removePairs, destroyRagdoll;
Address managerSlot, hashSlot, transitionInfo;
int handleOffset, depth, globalCalls, overlays, cleaned, declined;

void PrepareOverlay(GameData data)
{
    Address fn = Entry(data, "CEntitySaveRestoreBlockHandler::RestoreGlobalEntity");
    handleOffset = Offset(data, "TransitionHandle");
	if ( g_bLinux )
	{
		if ( handleOffset != 16 || LoadFromAddress( fn + 0x161, NumberType_Int32 ) != 0x8B104689
			|| LoadFromAddress( fn + 0x169, NumberType_Int16 ) != 0x90FF
			|| LoadFromAddress( fn + 0x16B, NumberType_Int32 ) != 0x2A0
			|| LoadFromAddress( Entry( data, "CRagdollProp::UpdateOnRemove" ) + Offset( data, "ModelManagerOperand" ), NumberType_Int32 ) != -0x44
			|| LoadFromAddress( Entry( data, "PhysEntityCollisionsAreDisabled" ) + Offset( data, "CollisionHashOperand" ), NumberType_Int32 ) != 0xA23DC )
		{
			SetFailState( "Unexpected Linux global restore dispatch" );
		}
		managerSlot = data.GetAddress( "PhysicsModelManager" );
	}
	else
	{
		// At +0xED the DWORD spans mov eax, [edi] (8B 07) and the call opcode (FF 90).
		if ( handleOffset != 16 || LoadFromAddress( fn + 0xEA, NumberType_Int32 ) != 0x8B104689
			|| LoadFromAddress( fn + 0xED, NumberType_Int32 ) != 0x90FF078B
			|| LoadFromAddress( fn + 0xF1, NumberType_Int32 ) != 0x29C )
		{
			SetFailState( "Unexpected global restore dispatch" );
		}
		managerSlot = LoadAddressFromAddress( Entry( data, "CRagdollProp::UpdateOnRemove" ) + Offset( data, "ModelManagerOperand" ) );
	}
	hashSlot = data.GetAddress( "g_EntityCollisionHash" );
    if (!managerSlot || !hashSlot) SetFailState("Missing transition globals");
    forgetModel = PhysicsMethod(Offset(data, "ForgetModel"), false, false);
    removePairs = PhysicsMethod(Offset(data, "RemoveAllPairsForObject"), false, false);
    destroyRagdoll = Call(data, "RagdollDestroy", false, false);
    globalRestore = new DynamicDetour(fn, CallConv_THISCALL, ReturnType_Int);
    for (int i; i<3; i++) globalRestore.AddParam(HookParamType_ObjectPtr);
    destroyRoot = new DynamicDetour(Entry(data, "CBaseEntity::VPhysicsDestroyObject"), CallConv_THISCALL, ReturnType_Void, ThisPointer_Address);
    if (!globalRestore.Enable(Hook_Pre, BeginGlobal) || !globalRestore.Enable(Hook_Post, FinishGlobal)
        || !destroyRoot.Enable(Hook_Pre, BeforeRootDestroy))
        SetFailState("Cannot install global restore hooks");
}

public MRESReturn BeginGlobal(DHookReturn ret, DHookParam args)
{
    globalCalls++;
    if (++depth == 1) transitionInfo = args.GetAddress(3);
    return MRES_Ignored;
}

public MRESReturn FinishGlobal(DHookReturn ret, DHookParam args)
{
    if (--depth == 0) transitionInfo = Address_Null;
    return MRES_Ignored;
}

bool IsDestination(Address ent)
{
    if (depth != 1 || !transitionInfo || !ent) return false;
    int ref = LoadFromAddress(transitionInfo+handleOffset, NumberType_Int32);
    Address list = LoadAddressFromAddress(listGlobal);
    if (ref == -1 || !list) return false;
    Address slot = list + 16*(ref & (ENT_SLOTS-1));
    return LoadAddressFromAddress(slot+4) == ent && LoadFromAddress(slot+8, NumberType_Int32) == (ref >>> 13);
}

// Check membership before calling methods on any saved body. No partial
// teardown if the destination does not have a complete, live ragdoll.
bool CompleteDestination(Address ent, int n)
{
    if (n < 1 || n > capacity || !LoadAddressFromAddress(ent+group)
        || LoadAddressFromAddress(ent+root) != LoadAddressFromAddress(ent+first)) return false;
    Address env = LoadAddressFromAddress(physEnvGlobal);
    if (!env) return false;
    int total;
    Address objects;
    SDKCall(allBodies, env, objects, total);
    if (!objects || total < n || total > 65536) return false;
    for (int i; i<n; i++)
    {
        Address body = LoadAddressFromAddress(ent+first+i*stride);
        if (!body) return false;
        for (int j; j<i; j++)
            if (LoadAddressFromAddress(ent+first+j*stride) == body) return false;
        int k;
        while (k<total && LoadAddressFromAddress(objects+4*k) != body) k++;
        if (k == total) return false;
        Address owner;
        SDKCall(getOwner, body, owner);
        if (owner != ent) return false;
    }
    return true;
}

public MRESReturn BeforeRootDestroy(Address rawEnt)
{
    if (depth != 1 || !transitionInfo) return MRES_Ignored;
    bool extended = rawEnt < 0;
    Address ent = NormalizeThisPointer(rawEnt);
    if (!IsDestination(ent)) return MRES_Ignored;
    Address rag;
    SDKCall(castRagdoll, rag, ent);
    if (rag != ent+count) return MRES_Ignored;
    transitionInfo = Address_Null;
    overlays++;
    if (extended) normalizedOverlays++;
    int n = LoadFromAddress(rag, NumberType_Int32);
    Address manager = LoadAddressFromAddress(managerSlot);
    Address hash = LoadAddressFromAddress(hashSlot);
    if (!manager || !hash || !CompleteDestination(ent,n))
    {
        declined++;
        LogMessage("Global ragdoll: kept stock cleanup (count=%d root=%d group=%d)", n, !!LoadAddressFromAddress(ent+root), !!LoadAddressFromAddress(ent+group));
        return MRES_Ignored;
    }

    // Only the physics portion of CRagdollProp::UpdateOnRemove. Preserve
    // the destination entity and its own collision pairs across the overlay.
    for (int i; i<n; i++)
    {
        Address body = LoadAddressFromAddress(ent+first+i*stride);
        SDKCall(forgetModel, manager, body);
        SDKCall(removePairs, hash, body);
        SDKCall(clearOwner, body, Address_Null);
    }
    StoreAddressToAddress(ent+root, Address_Null, false);
    SDKCall(destroyRagdoll, rag);
    cleaned++;
    LogMessage("Global ragdoll: released %d destination bodies before restore, owner=%li normalized=%d", n, ent, extended);
    return MRES_Supercede;
}

// BMS x86. The server callback dispatches owner->VPhysicsFriction with
// four stack arguments. An invalid receiver can unbalance the caller's
// saved registers before VPhysics advances to the next friction synapse.
DynamicDetour friction;
Address baseFriction, followerFriction;
int frictionOffset, frictionCalls, frictionBadOwner, frictionBadMethod;

void PrepareFriction(GameData data)
{
    Address fn = Entry(data, "CCollisionEvent::Friction");
    frictionOffset = 4*Offset(data, "VPhysicsFrictionSlot");
	if ( g_bLinux )
	{
		if ( frictionOffset != 0x2B8 || LoadFromAddress( fn + 0xD8, NumberType_Int16 ) != 0x92FF
			|| LoadFromAddress( fn + 0xDA, NumberType_Int32 ) != frictionOffset )
		{
			SetFailState( "Unexpected Linux Friction dispatch" );
		}
	}
    else if (frictionOffset != 0x2B4
        || LoadFromAddress(fn+0x9C, NumberType_Int16) != 0x90FF
        || LoadFromAddress(fn+0x9E, NumberType_Int32) != frictionOffset
        || LoadFromAddress(fn+0xDD, NumberType_Int16) != 0x14C2)
        SetFailState("Unexpected CCollisionEvent::Friction dispatch");
    baseFriction = Entry(data, "CBaseEntity::VPhysicsFriction");
    followerFriction = Entry(data, "CBoneFollower::VPhysicsFriction");
    friction = new DynamicDetour(fn, CallConv_THISCALL, ReturnType_Void);
    friction.AddParam(HookParamType_ObjectPtr);
    friction.AddParam(HookParamType_Float);
    friction.AddParam(HookParamType_Int);
    friction.AddParam(HookParamType_Int);
    friction.AddParam(HookParamType_ObjectPtr);
}

// The stock callback explicitly accepts null GameData and still emits
// surface effects. Only validate the body being dispatched, not the peer.
bool SafeFrictionOwner(Address owner, Address list, Address &method)
{
    if (!owner) return true;
    if (!list || !UsableOwner(owner, list)) return false;
    Address table = LoadAddressFromAddress(owner);
    method = LoadAddressFromAddress(table+frictionOffset);
    if (!method || method == pureCall) return false;
    // All 684 primary CBaseEntity tables in this build use one of these
    // two methods or CWorld's empty override. Identify world by live slot 0.
    return method == baseFriction || method == followerFriction
        || owner == LoadAddressFromAddress(list+4);
}

public MRESReturn BeforeFriction(DHookParam args)
{
    if (!indexed) return MRES_Ignored;
    frictionCalls++;
    Address body = args.GetAddress(1);
    Address owner, method;
    if (body && args.GetAddress(5))
    {
        SDKCall(getOwner, body, owner);
        if (SafeFrictionOwner(owner, LoadAddressFromAddress(listGlobal), method))
            return MRES_Ignored;
    }
    int rejectedCount;
    if (method) rejectedCount = ++frictionBadMethod;
    else rejectedCount = ++frictionBadOwner;
    if (rejectedCount <= 5)
        LogMessage("Skipped Friction body=%li owner=%li method=%li energy=%.3f surfaces=%d/%d",
            body, owner, method, args.Get(2), args.Get(3), args.Get(4));
    return MRES_Supercede;
}

// VPhysics has exhausted this object's per-tick collision budget. Return
// the stock freeze decision for missing owners before GetServerVehicle or
// debris damage dispatch. Never dereference GameData from a retired owner.
public MRESReturn BeforeFreeze(DHookReturn ret, DHookParam args)
{
    if (!indexed) return MRES_Ignored;
    Address body = args.GetAddress(1);
    Address owner;
    if (body)
    {
        SDKCall(getOwner, body, owner);
        if (!owner) return MRES_Ignored; // Win32 server+1fc59c jumps to return true
        Address list = LoadAddressFromAddress(listGlobal);
        if (list && UsableOwner(owner, list)) return MRES_Ignored;
    }
    freezeGuards++;
    if (freezeGuards <= 3)
        LogMessage("ShouldFreezeObject: limited body=%li with missing owner=%li", body, owner);
    ret.Value = true;
    return MRES_Supercede;
}
