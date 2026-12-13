/*
	L4D2 Guard
	Copyright (C) 2018-2023 J_Tanzanite
	L4D2 Guard: modified by AoC-Gamers on 2026-12-01 for Left 4 Dead 2.

	This program is free software: you can redistribute it and/or modify
	it under the terms of the GNU General Public License as published by
	the Free Software Foundation, either version 3 of the License, or
	(at your option) any later version.

	This program is distributed in the hope that it will be useful,
	but WITHOUT ANY WARRANTY; without even the implied warranty of
	MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
	GNU General Public License for more details.

	You should have received a copy of the GNU General Public License
	along with this program.  If not, see <https://www.gnu.org/licenses/>.
*/

#include <sourcemod>
#include <sdktools>
#undef REQUIRE_PLUGIN
#include <l4d2_guard>
#define REQUIRE_PLUGIN

#pragma semicolon 1
#pragma newdecls required

public Plugin myinfo =
{
	name = "L4D2 Guard SQL",
	author = "J_Tanzanite, lechuga",
	description = "Stores Guard audit events in MySQL, PostgreSQL or SQLite",
	version = "1.3.0"
};

ConVar g_cvDatabase;
Database guard_db;
char selectedConfig[64];
int connectionGeneration;
bool connecting;
int schemaAttempts;

enum struct PluginRuntimeState
{
	bool hasSourceTVManager;
}

PluginRuntimeState g_Runtime;

#include "l4d2_guard/recording.sp"

public void OnAllPluginsLoaded()
{
	g_Runtime.hasSourceTVManager = LibraryExists("sourcetvmanager");
}

public void OnLibraryAdded(const char[] name)
{
	if (StrEqual(name, "sourcetvmanager"))
		g_Runtime.hasSourceTVManager = true;
}

public void OnLibraryRemoved(const char[] name)
{
	if (StrEqual(name, "sourcetvmanager"))
		g_Runtime.hasSourceTVManager = false;
}

public void OnPluginStart()
{
	g_cvDatabase = CreateConVar("l4d2_guard_database", "",
		"SQL satellite connection name from databases.cfg (MySQL, PostgreSQL or SQLite). Leave empty to disable SQL logging. Changes apply on satellite reload or map change.",
		FCVAR_PROTECTED);
}

public void OnConfigsExecuted()
{
	char config[sizeof(selectedConfig)];
	g_cvDatabase.GetString(config, sizeof(config));
	TrimString(config);
	if (!StrEqual(config, selectedConfig)) {
		connectionGeneration++;
		connecting = false;
		delete guard_db;
		strcopy(selectedConfig, sizeof(selectedConfig), config);
	}

	if (!config[0] || guard_db != null || connecting)
		return;
	if (!SQL_CheckConfig(config)) {
		LogError("Database config '%s' does not exist in databases.cfg", config);
		return;
	}

	schemaAttempts = 0;
	connecting = true;
	Database.Connect(OnDatabaseConnected, config, connectionGeneration);
}

public void OnDatabaseConnected(Database db, const char[] error, any generation)
{
	if (generation != connectionGeneration || db == null) {
		if (generation == connectionGeneration) {
			connecting = false;
			LogError("Cannot connect to '%s': %s", selectedConfig, error);
		}
		delete db;
		return;
	}

	char driver[32], charset[16];
	db.Driver.GetIdentifier(driver, sizeof(driver));
	if (StrEqual(driver, "mysql"))
		strcopy(charset, sizeof(charset), "utf8mb4");
	else if (StrEqual(driver, "pgsql"))
		strcopy(charset, sizeof(charset), "UTF8");

	if (charset[0] && !db.SetCharset(charset))
		LogError("Driver '%s' could not set charset '%s' for '%s'; using connection default.", driver, charset, selectedConfig);

	db.Query(OnDatabaseInit, "CREATE TABLE IF NOT EXISTS guard_detections("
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
		... "guard_version varchar(20) NOT NULL, server_tick INTEGER, demo_tick INTEGER, hit_count INTEGER, hitgroups TEXT, "
		... "infected_class VARCHAR(16), first_infected_class VARCHAR(16))", generation);
	delete db;
}

public void OnDatabaseInit(Database db, DBResultSet results, const char[] error, any generation)
{
	if (generation != connectionGeneration)
		return;
	if (error[0]) {
		connecting = false;
		LogError("Cannot initialize '%s': %s", selectedConfig, error);
		return;
	}
	ReadAuditColumns(db, generation);
}

static void ReadAuditColumns(Database db, int generation)
{
	db.Query(OnAuditColumnsRead, "SELECT * FROM guard_detections WHERE 1=0", generation);
}

public void OnAuditColumnsRead(Database db, DBResultSet results, const char[] error, any generation)
{
	if (generation != connectionGeneration)
		return;
	if (results == null || error[0]) {
		connecting = false;
		LogError("Cannot inspect guard_detections in '%s': %s", selectedConfig, error);
		return;
	}

	static const char columns[][] = {
		"server_tick", "demo_tick", "hit_count", "hitgroups", "infected_class", "first_infected_class"
	};
	static const char migrations[][] = {
		"ALTER TABLE guard_detections ADD COLUMN server_tick INTEGER",
		"ALTER TABLE guard_detections ADD COLUMN demo_tick INTEGER",
		"ALTER TABLE guard_detections ADD COLUMN hit_count INTEGER",
		"ALTER TABLE guard_detections ADD COLUMN hitgroups TEXT",
		"ALTER TABLE guard_detections ADD COLUMN infected_class VARCHAR(16)",
		"ALTER TABLE guard_detections ADD COLUMN first_infected_class VARCHAR(16)"
	};
	int field;
	for (int i = 0; i < sizeof(columns); i++) {
		if (results.FieldNameToNum(columns[i], field))
			continue;
		if (schemaAttempts >= sizeof(columns)) {
			connecting = false;
			LogError("Missing column '%s' in '%s'. Grant ALTER or migrate guard_detections before reloading.", columns[i], selectedConfig);
			return;
		}
		schemaAttempts++;
		db.Query(OnAuditColumnAdded, migrations[i], generation);
		return;
	}
	guard_db = view_as<Database>(CloneHandle(db));
	connecting = false;
}

public void OnAuditColumnAdded(Database db, DBResultSet results, const char[] error, any generation)
{
	if (generation != connectionGeneration)
		return;
	// Another server sharing this database can finish the same ALTER first.
	ReadAuditColumns(db, generation);
}

public void L4D2Guard_OnAudit(int client, const char[] cheat, int detection, float data1, float data2,
	const float ang[3], const char[] version)
{
	if (guard_db == null || !IsClientInGame(client))
		return;

	char steamid[32], ip[16], map[128], weapon[64], name[MAX_NAME_LENGTH];
	float pos[3];
	if (!GetClientName(client, name, sizeof(name)))
		strcopy(name, sizeof(name), "<no name>");
	TrimString(name);
	GetClientAuthId(client, AuthId_Steam2, steamid, sizeof(steamid), true);
	GetClientIP(client, ip, sizeof(ip), true);

	GetClientAbsOrigin(client, pos);
	GetCurrentMap(map, sizeof(map));
	GetClientWeapon(client, weapon, sizeof(weapon));

	int serverTick = GetGameTickCount();
	int demoTick = guard_recording_tick();
	int hitCount;
	char hitgroups[L4D2_GUARD_HITS_LENGTH];
	if (GetFeatureStatus(FeatureType_Native, "L4D2Guard_GetAuditHits") == FeatureStatus_Available)
		hitCount = L4D2Guard_GetAuditHits(client, hitgroups, sizeof(hitgroups));
	char infectedClass[L4D2_GUARD_CLASS_LENGTH], firstInfectedClass[L4D2_GUARD_CLASS_LENGTH];
	if (GetFeatureStatus(FeatureType_Native, "L4D2Guard_GetAuditInfectedClass") == FeatureStatus_Available) {
		L4D2Guard_GetAuditInfectedClass(client, infectedClass, sizeof(infectedClass));
		L4D2Guard_GetAuditInfectedClass(client, firstInfectedClass, sizeof(firstInfectedClass), true);
	}
	char sql_buffer[3072];

	guard_db.Format(sql_buffer, sizeof(sql_buffer), "INSERT INTO guard_detections("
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
		... "guard_version, server_tick, demo_tick, hit_count, hitgroups, infected_class, first_infected_class) "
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
		... "'%s', %d, NULLIF(%d, -1), NULLIF(%d, 0), NULLIF('%s', ''), NULLIF('%s', ''), NULLIF('%s', ''))",
		name,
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
		GetClientTeam(client),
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
		version, serverTick, demoTick, hitCount, hitgroups, infectedClass, firstInfectedClass);
	guard_db.Query(OnDetectionInserted, sql_buffer);
}

public void OnDetectionInserted(Database db, DBResultSet results, const char[] error, any data)
{
	if (error[0])
		LogError("Detection insertion query failed (%s)", error);
}
