#if defined _playerinfotable_included  
  #endinput  
#endif  
#define _playerinfotable_included  
  
/**  
 * Wraps the engine's player_info_t struct.  
 * Must be freed with delete or CloseHandle().  
 */  
methodmap PlayerInfoT < Handle  
{  
    /**  
     * Creates an empty player_info_t container.  
     * Call Fill() to populate it.  
     */  
    public native PlayerInfoT();  
  
    /**  
     * Fills this container with data from the engine for the given client.  
     *  
     * @param client    Client index (1-based).  
     * @return          true on success, false if the engine returned no data.  
     */  
    public native bool Fill(int client);  
  
    /**  
     * Copies the player's name into the buffer.  
     */  
    public native void GetName(char[] buffer, int maxlen);  
  
    /**  
     * Copies the player's auth/GUID string (e.g. "STEAM_0:1:12345") into the buffer.  
     */  
    public native void GetGUID(char[] buffer, int maxlen);  
  
    /**  
     * Copies the player's Steam friends name into the buffer.  
     */  
    public native void GetFriendsName(char[] buffer, int maxlen);  
  
    /** Server-local user ID. */  
    property int userID {  
        public native get();  
    }  
  
    /** Steam account ID (lower 32 bits of SteamID64). */  
    property int friendsID {  
        public native get();  
    }  
  
    /** True if this slot is a bot. */  
    property bool fakeplayer {  
        public native get();  
    }  
  
    /** True if this slot is the HLTV proxy. */  
    property bool isHLTV {  
        public native get();  
    }  
  
    /** Number of custom files the server has downloaded from this client. */  
    property int filesDownloaded {  
        public native get();  
    }  
  
    /**  
     * Returns the CRC32 of a custom file slot (0–3).  
     * A value of 0 means the slot is empty.  
     */  
    public native int GetCustomFile(int index);  
	
	/**  
	 * Fills buffer with the SteamID64 string (e.g. "76561198881330306").  
	 * Works on LAN/singleplayer servers unlike GetClientAuthId.  
	 *  
	 * @param buffer    Buffer to store the SteamID64 string.  
	 * @param maxlen    Size of the buffer.  
	 * @return          true on success.  
	 */  
	public native bool GetSteamID64String(char[] buffer, int maxlen);
}

public Extension __ext_playerinfotable =  
{  
    name = "PlayerInfoTable",  
    file = "playerinfotable.ext",  
    autoload = 1,  
    required = 1,  
};