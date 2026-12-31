#if defined _bms_client_entity_manager_included
  #endinput
#endif
#define _bms_client_entity_manager_included
/**
 * Networked callbacks use entindices for SourceMod compatibility. Client-only
 * callbacks use packed CBaseHandle values. EntIndexToEntRefClient produces a
 * proper high-bit-marked reference containing the client entry index + serial;
 * all client-ref natives accept that proper form as well.
 */

native Address GetEntityAddressClient(int clientEntRef);
native int GetEntityRefFromAddressClient(Address clientAddress);
native int GetEntityCountClient();
native int GetEntityRefByOrdinalClient(int ordinal);
native int LoadEntityFromHandleAddressClient(Address address);
native bool IsValidEntityClient(int clientEntRef);
native int EntIndexToEntRefClient(int entityIndex);
native int EntRefToEntIndexClient(int clientEntRef, bool warn = true);
// Returns the matching server classname only in single-player (maxClients < 2).
// In multiplayer it returns the client C++ type name instead.
native bool GetEntityClassnameClient(int clientEntRef, char[] buffer, int maxlength);

// With bSearchByClassname=true, server classnames are searched only in
// single-player (maxClients < 2). In multiplayer the option is forced to false
// and the search uses the client C++ type name.
native int FindEntityByClassnameClient(int startEnt,
                                       const char[] classname,
                                       bool bSearchByClassname = true);

/** Low-level client C_BaseEntity memory access. */
native int GetEntDataClient(int entity, int offset, int size = 4);
native void SetEntDataClient(int entity, int offset, any value,
                             int size = 4, bool changeState = false);
native float GetEntDataFloatClient(int entity, int offset);
native void SetEntDataFloatClient(int entity, int offset, float value,
                                  bool changeState = false);
native int GetEntDataEnt2Client(int entity, int offset);
native void SetEntDataEnt2Client(int entity, int offset, int other,
                                 bool changeState = false);
native void GetEntDataVectorClient(int entity, int offset, float vec[3]);
native void SetEntDataVectorClient(int entity, int offset,
                                   const float vec[3], bool changeState = false);
native int GetEntDataStringClient(int entity, int offset,
                                  char[] buffer, int maxlen);
native int SetEntDataStringClient(int entity, int offset,
                                  const char[] buffer, int maxlen,
                                  bool changeState = false);
native void GetEntDataArrayClient(int entity, int offset, any[] array,
                                  int arraySize, int dataSize = 4);
native void SetEntDataArrayClient(int entity, int offset, const any[] array,
                                  int arraySize, int dataSize = 4,
                                  bool changeState = false);

/**
 * Named client property access. Prop_Data walks the virtual client datamap.
 * Prop_Send walks ClientClass::m_pRecvTable (the receive-side equivalent of a
 * server SendTable). Purely client-only derived fields generally exist only in
 * Prop_Data, although inherited RecvProps remain available.
 */
native int GetEntPropClient(int entity, PropType type, const char[] prop,
                            int size = 4, int element = 0);
native void SetEntPropClient(int entity, PropType type, const char[] prop,
                             any value, int size = 4, int element = 0);
native float GetEntPropFloatClient(int entity, PropType type,
                                   const char[] prop, int element = 0);
native void SetEntPropFloatClient(int entity, PropType type,
                                  const char[] prop, float value,
                                  int element = 0);
native int GetEntPropEntClient(int entity, PropType type,
                               const char[] prop, int element = 0);
native void SetEntPropEntClient(int entity, PropType type,
                                const char[] prop, int other,
                                int element = 0);
native void GetEntPropVectorClient(int entity, PropType type,
                                   const char[] prop, float vec[3],
                                   int element = 0);
native void SetEntPropVectorClient(int entity, PropType type,
                                   const char[] prop, const float vec[3],
                                   int element = 0);
native int GetEntPropStringClient(int entity, PropType type,
                                  const char[] prop, char[] buffer,
                                  int maxlen, int element = 0);
native int SetEntPropStringClient(int entity, PropType type,
                                  const char[] prop, const char[] buffer,
                                  int element = 0);
native int GetEntPropArraySizeClient(int entity, PropType type,
                                     const char[] prop);
native bool HasEntPropClient(int entity, PropType type, const char[] prop);

/**
 * Returns a RecvProp offset. With actual=false this is the property's local
 * offset; with actual=true it is the recursively accumulated entity offset.
 */
native int GetEntSendPropOffsClient(int entity, const char[] prop,
                                    bool actual = false);

/** Writes the selected client entity's CBaseHandle to an Address. */
native void StoreEntityToHandleAddressClient(Address addr, int entity);

/** Returns ClientClass::GetName(), the client counterpart of ServerClass. */
native bool GetEntityNetClassClient(int entity, char[] clsname, int maxlength);

/** True only for a valid client object whose client entindex is not -1. */
native bool IsEntNetworkableClient(int entity);

/**
 * Calls virtual C_BaseEntity::SUB_Remove for a client-only entity. Networked
 * entities are left intact and produce a normal console warning.
 */
native void RemoveEntityClient(int entity);

forward void OnEntityCreatedClient(int clientEntRef,
                                   const char[] classname,
                                   Address clientAddress);
forward void OnEntityDestroyedClient(int clientEntRef);

public Extension __ext_bms_client_entity_manager =
{
  name = "BMS-Client-Entity-Manager",
  file = "bms_client_entity_manager.ext",
#if defined AUTOLOAD_EXTENSIONS
  autoload = 1,
#else
  autoload = 0,
#endif
#if defined REQUIRE_EXTENSIONS
  required = 1,
#else
  required = 0,
#endif
};

#if !defined REQUIRE_EXTENSIONS
public void __ext_bms_client_entity_manager_SetNTVOptional()
{
  MarkNativeAsOptional("GetEntityAddressClient");
  MarkNativeAsOptional("GetEntityRefFromAddressClient");
  MarkNativeAsOptional("GetEntityCountClient");
  MarkNativeAsOptional("GetEntityRefByOrdinalClient");
  MarkNativeAsOptional("LoadEntityFromHandleAddressClient");
  MarkNativeAsOptional("IsValidEntityClient");
  MarkNativeAsOptional("EntIndexToEntRefClient");
  MarkNativeAsOptional("EntRefToEntIndexClient");
  MarkNativeAsOptional("GetEntityClassnameClient");
  MarkNativeAsOptional("FindEntityByClassnameClient");
  MarkNativeAsOptional("GetEntDataClient");
  MarkNativeAsOptional("GetEntDataEnt2Client");
  MarkNativeAsOptional("GetEntDataFloatClient");
  MarkNativeAsOptional("GetEntDataStringClient");
  MarkNativeAsOptional("GetEntDataVectorClient");
  MarkNativeAsOptional("GetEntPropClient");
  MarkNativeAsOptional("GetEntPropArraySizeClient");
  MarkNativeAsOptional("GetEntPropEntClient");
  MarkNativeAsOptional("GetEntPropFloatClient");
  MarkNativeAsOptional("GetEntPropStringClient");
  MarkNativeAsOptional("GetEntPropVectorClient");
  MarkNativeAsOptional("SetEntDataClient");
  MarkNativeAsOptional("SetEntDataEnt2Client");
  MarkNativeAsOptional("SetEntDataFloatClient");
  MarkNativeAsOptional("SetEntDataStringClient");
  MarkNativeAsOptional("SetEntDataVectorClient");
  MarkNativeAsOptional("SetEntPropClient");
  MarkNativeAsOptional("SetEntPropEntClient");
  MarkNativeAsOptional("SetEntPropFloatClient");
  MarkNativeAsOptional("SetEntPropStringClient");
  MarkNativeAsOptional("SetEntPropVectorClient");
  MarkNativeAsOptional("StoreEntityToHandleAddressClient");
  MarkNativeAsOptional("GetEntDataArrayClient");
  MarkNativeAsOptional("GetEntSendPropOffsClient");
  MarkNativeAsOptional("HasEntPropClient");
  MarkNativeAsOptional("SetEntDataArrayClient");
  MarkNativeAsOptional("GetEntityNetClassClient");
  MarkNativeAsOptional("IsEntNetworkableClient");
  MarkNativeAsOptional("RemoveEntityClient");
}
#endif
