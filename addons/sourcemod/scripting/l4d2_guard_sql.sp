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
#include <l4d2_guard>

#pragma semicolon 1
#pragma newdecls required

public Plugin myinfo =
{
	name = "L4D2 Guard SQL",
	author = "J_Tanzanite, lechuga",
	description = "Stores Guard audit events in MySQL, PostgreSQL or SQLite",
	version = "1.0.0"
};

ConVar g_cvDatabase;
Database guard_db;
char selectedConfig[64];
int connectionGeneration;
bool connecting;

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
		... "guard_version varchar(20) NOT NULL)", generation);
	delete db;
}

public void OnDatabaseInit(Database db, DBResultSet results, const char[] error, any generation)
{
	if (generation != connectionGeneration)
		return;
	connecting = false;
	if (error[0]) {
		LogError("Cannot initialize '%s': %s", selectedConfig, error);
		return;
	}
	guard_db = view_as<Database>(CloneHandle(db));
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
		... "guard_version) "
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
		version);
	guard_db.Query(OnDetectionInserted, sql_buffer);
}

public void OnDetectionInserted(Database db, DBResultSet results, const char[] error, any data)
{
	if (error[0])
		LogError("Detection insertion query failed (%s)", error);
}
