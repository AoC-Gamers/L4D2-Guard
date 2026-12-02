void Database_OnConfigExecuted()
{
	if (guard_db)
		return;
	
	char databaseName[64];
	g_cvDatabase.GetString(databaseName, sizeof(databaseName));

	if (databaseName[0] == '\0' || IsCharSpace(databaseName[0])) /* The config name is empty */
		return;
	
	if (!SQL_CheckConfig(databaseName)) {
		LogError("Database config '%s' doesn't exist in databases.cfg", databaseName);
		return;
	}
	Database.Connect(OnDatabaseConnected, databaseName);
}

public void OnDatabaseConnected(Database db, const char[] error, any data)
{
	if (!db) {
		LogError("Couldn't connect to the database. Please verify your config.");
		return;
	}
	guard_db = db;

	InitDatabase();
}

void InitDatabase()
{
	/* SQLite syntax, but seems valid for MySQL too */
	// Preserve the schema of existing optional detector databases.
	guard_db.Query(OnDatabaseInit, "CREATE TABLE IF NOT EXISTS lilac_detections("
		... "name varchar(128) NOT NULL, " /* Honestly, you can deal with less bytes. 32 is fine too, but since you shouldn't have a ton of detections, that should be okay. */
		... "steamid varchar(32) NOT NULL, "
		... "ip varchar(16) NOT NULL, "
		... "cheat varchar(50) NOT NULL, "
		... "timestamp INTEGER NOT NULL, "
		... "detection INTEGER NOT NULL, "
		... "pos1 FLOAT NOT NULL, "
		... "pos2 FLOAT NOT NULL, "
		... "pos3 FLOAT NOT NULL, "
		... "ang1 FLOAT NOT NULL, "
		... "ang2 FLOAT NOT NULL, "
		... "ang3 FLOAT NOT NULL, "
		... "map varchar(128) NOT NULL, "
		... "team INTEGER NOT NULL, "
		... "weapon varchar(64) NOT NULL, "
		... "data1 FLOAT NOT NULL, "
		... "data2 FLOAT NOT NULL, "
		... "latency_inc FLOAT NOT NULL, "
		... "latency_out FLOAT NOT NULL, "
		... "loss_inc FLOAT NOT NULL, "
		... "loss_out FLOAT NOT NULL, "
		... "choke_inc FLOAT NOT NULL, "
		... "choke_out FLOAT NOT NULL, "
		... "connection_ticktime FLOAT NOT NULL, "
		... "game_ticktime FLOAT NOT NULL, "
		... "lilac_version varchar(20) NOT NULL)");
	
	/* Sets the right charset to store player names, in case you don't know how to configure your DB (lol).
	 * This only sets the connection charset. */
	guard_db.SetCharset("utf8mb4");
}

public void OnDatabaseInit(Database db, DBResultSet results, const char[] error, any data)
{
	if (!results) {
		LogError("Database initation query failed (%s)", error);
		delete guard_db;
	}
}

/**
 * Logs a row when the L4D2 Guard database is connected.
 *
 * @param client        Client index.
 * @param cheat         Cheat name.
 * @param detection     Detection number, an admitted or dispatched ban request
 *                      (DATABASE_BAN), DATABASE_KICK or DATABASE_LOG_ONLY.
 * @param data1         First optional numeric value.
 * @param data2         Second optional numeric value.
 */
void database_log(int client, const char[] cheat, int detection=DATABASE_BAN, float data1=0.0, float data2=0.0)
{
	if (!guard_db)
		return;

	char steamid[32], ip[16], map[128], weapon[64];
	float pos[3], ang[3];

	char name[MAX_NAME_LENGTH];
	char safe_name[(sizeof(name)*2)+1];
	if (!GetClientName(client, name, sizeof(name)))
		strcopy(safe_name, sizeof(safe_name), "<no name>");
	else {
		TrimString(name);
		guard_db.Escape(name, safe_name, sizeof(safe_name));
		if (strlen(safe_name) >= 128) /* prevents exploits: don't exceed 127 characters else somes names could break the query */
			strcopy(safe_name, sizeof(safe_name), "<no name>");
	}

	GetClientAuthId(client, AuthId_Steam2, steamid, sizeof(steamid), true);
	GetClientIP(client, ip, sizeof(ip), true);

	GetClientAbsOrigin(client, pos);
	GetCurrentMap(map, sizeof(map));
	GetClientWeapon(client, weapon, sizeof(weapon));

	get_player_log_angles(client, 0, true, ang);

	FormatEx(sql_buffer, sizeof(sql_buffer), "INSERT INTO lilac_detections("
		... "name, "
		... "steamid, "
		... "ip, "
		... "cheat, "
		... "timestamp, "
		... "detection, " /* detection '0' means a ban, '-1' means a kick. Everything else is a detection number. */
		... "pos1, "
		... "pos2, "
		... "pos3, "
		... "ang1, "
		... "ang2, "
		... "ang3, "
		... "map, "
		... "team, "
		... "weapon, "
		... "data1, "
		... "data2, "
		... "latency_inc, "
		... "latency_out, "
		... "loss_inc, "
		... "loss_out, "
		... "choke_inc, "
		... "choke_out, "
		... "connection_ticktime, "
		... "game_ticktime, "
		... "lilac_version) "
		... "VALUES("
		... "'%s', "
		... "'%s', "
		... "'%s', "
		... "'%s', "
		... "'%i', "
		... "'%i', "
		... "'%.0f', "
		... "'%.0f', "
		... "'%.0f', "
		... "'%.5f', "
		... "'%.5f', "
		... "'%.5f', "
		... "'%s', "
		... "'%i', "
		... "'%s', "
		... "'%f', "
		... "'%f', "
		... "'%f', "
		... "'%f', "
		... "'%f', "
		... "'%f', "
		... "'%f', "
		... "'%f', "
		... "'%f', "
		... "'%f', "
		... "'%s')",
		safe_name,
		steamid,
		ip,
		cheat,
		GetTime(),
		detection,
		pos[0],
		pos[1],
		pos[2],
		ang[0],
		ang[1],
		ang[2],
		map,
		view_as<int>(L4D_GetClientTeam(client)),
		weapon,
		data1,
		data2,
		GetClientAvgLatency(client, NetFlow_Incoming),
		GetClientAvgLatency(client, NetFlow_Outgoing),
		GetClientAvgLoss(client, NetFlow_Incoming),
		GetClientAvgLoss(client, NetFlow_Outgoing),
		GetClientAvgChoke(client, NetFlow_Incoming),
		GetClientAvgChoke(client, NetFlow_Outgoing),
		GetClientTime(client),
		GetGameTime(),
		PLUGIN_VERSION);
	guard_db.Query(OnDetectionInserted, sql_buffer);
}

public void OnDetectionInserted(Database db, DBResultSet results, const char[] error, any data)
{
	if (!results)
		LogError("Detection insertion query failed (%s)", error);
}
