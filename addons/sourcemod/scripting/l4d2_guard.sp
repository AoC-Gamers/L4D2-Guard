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
#include <sdkhooks>
#include <colors>
#include <left4dhooks>

#undef REQUIRE_PLUGIN
#include <sourcebans>
#include <sourcebanspp>
#include <materialadmin>
#include <sourceirc>
#include <bansystem_access>
#define REQUIRE_PLUGIN

#define L4D2_GUARD_PROVIDER
#include <l4d2_guard>

#pragma semicolon 1
#pragma newdecls required

#include "l4d2_guard/globals.sp" /* Must be at top, contains defines. */
#include "l4d2_guard/recording.sp"
#include "l4d2_guard/logging.sp"

#include "l4d2_guard/hitgroups.sp"
#include "l4d2_guard/infected_class.sp"
#include "l4d2_guard/common_aim.sp"
#include "l4d2_guard/aimbot.sp"
#include "l4d2_guard/aimlock.sp"
#include "l4d2_guard/angles.sp"
#include "l4d2_guard/backtrack.sp"
#include "l4d2_guard/bhop.sp"
#include "l4d2_guard/config.sp"
#include "l4d2_guard/convar.sp"
#include "l4d2_guard/macro.sp"
#include "l4d2_guard/network.sp"
#include "l4d2_guard/stock.sp"
#include "l4d2_guard/api.sp"
#include "l4d2_guard/string.sp" /* String takes care of chat and names. */


public Plugin myinfo = {
	name = PLUGIN_NAME,
	author = PLUGIN_AUTHOR,
	description = PLUGIN_DESC,
	version = PLUGIN_VERSION,
	url = PLUGIN_URL
};


public void OnPluginStart()
{
	LoadTranslations("l4d2_guard.phrases.txt");
	aim_suspicion_records = new ArrayList(sizeof(AimSuspicionRecord));
	aim_transition_carry_accounts = new ArrayList();
	aim_legacy_detections = new ArrayList(sizeof(AimLegacyDetection));

	HookEvent("map_transition", event_map_transition, EventHookMode_PostNoCopy);
	L4D2_InitWeaponNameTrie();
	HookEvent("weapon_fire", event_aimbot_weapon_fire, EventHookMode_Pre);
	HookEvent("player_death", event_player_death, EventHookMode_Pre);
	HookEvent("player_spawn", event_player_spawn, EventHookMode_Post);
	HookEvent("player_changename", event_player_changename, EventHookMode_Post);

	HookEntityOutput("trigger_teleport", "OnEndTouch", map_teleport);

	/* Default ban lengths are -1. (Global ConVar). */
	for (int i = 0; i < CHEAT_MAX; i++)
		ban_length_overwrite[i] = -1;

	/* Bans for Bhop last 1 month by default. */
	ban_length_overwrite[CHEAT_BHOP] = 24 * 30 * 60;

	/* Bans for Macros are 15 minutes by default. */
	ban_length_overwrite[CHEAT_MACRO] = 15;

	if (g_Runtime.lateLoad) {
		for (int i = 1; i <= MaxClients; i++) {
			if (IsClientInGame(i)) {
				l4d2_guard_reset_client(i);
				hit_hook_victim(i);
			}
		}
		int entity = -1;
		while ((entity = FindEntityByClassname(entity, "infected")) != -1)
			hit_hook_victim(entity);
	}

	L4D2Guard_CreateForwards();

	CreateTimer(QUERY_TIMER, timer_query, _, TIMER_REPEAT);
	CreateTimer(5.0, timer_check_lerp, _, TIMER_REPEAT);
	CreateTimer(0.5, timer_check_aimlock, _, TIMER_REPEAT);
	CreateTimer(60.0 * 5.0, timer_decrement_macro, _, TIMER_REPEAT);

	tick_rate = GetCommandLineParamInt("-tickrate", 30);
	if (tick_rate <= 0)
		tick_rate = 30;

	/* Ignore low tickrates. */
	macro_max = (tick_rate >= 60 && tick_rate <= MACRO_LOG_LENGTH) ? 20 : 0;

	if (tick_rate > 50) {
		bhop_settings_min[BHOP_INDEX_MIN] = 5;
		bhop_settings_min[BHOP_INDEX_MAX] = 10;
		bhop_settings_min[BHOP_INDEX_TOTAL] = 1;
	}
	else {
		bhop_settings_min[BHOP_INDEX_MIN] = 10;
		bhop_settings_min[BHOP_INDEX_MAX] = 20;
		bhop_settings_min[BHOP_INDEX_TOTAL] = 3;
	}
	bhop_settings_min[BHOP_INDEX_JUMP] = -1;
	bhop_settings_min[BHOP_INDEX_AIR] = 0;

	/* This sets up convars and such. */
	l4d2_guard_config_setup();

}

public void OnAllPluginsLoaded()
{
	g_Runtime.hasSourceBansPP = LibraryExists("sourcebans++");
	g_Runtime.hasSourceBans = LibraryExists("sourcebans");
	g_Runtime.hasMaterialAdmin = LibraryExists("materialadmin");
	g_Runtime.hasSourceIRC = LibraryExists("sourceirc");
	g_Runtime.hasSourceTVManager = LibraryExists("sourcetvmanager");
	g_Runtime.hasBanSystemAccess = LibraryExists("bansystem_access");
}

public APLRes AskPluginLoad2(Handle hMyself, bool bLate, char[] sError, int err_max)
{
	if (GetEngineVersion() != Engine_Left4Dead2) {
		FormatEx(sError, err_max, "%s requires Left 4 Dead 2.", PLUGIN_NAME);
		return APLRes_Failure;
	}

	g_Runtime.lateLoad = bLate;
	CreateNative("L4D2Guard_GetTrackingSnapshot", Native_L4D2GuardGetTrackingSnapshot);
	CreateNative("L4D2Guard_GetDetectionEvidence", Native_L4D2GuardGetDetectionEvidence);
	CreateNative("L4D2Guard_GetDetectionDetails", Native_L4D2GuardGetDetectionDetails);
	CreateNative("L4D2Guard_GetDetectionContext", Native_L4D2GuardGetDetectionContext);
	CreateNative("L4D2Guard_GetAuditHits", Native_L4D2GuardGetAuditHits);
	CreateNative("L4D2Guard_GetAuditInfectedClass", Native_L4D2GuardGetAuditInfectedClass);
	RegPluginLibrary("l4d2_guard");

	/* Build the log path for the file in case the user has overridden sm_basepath. */
	BuildPath(Path_SM, log_file, sizeof(log_file), "logs/l4d2_guard.log");
	return APLRes_Success;
}

static void l4d2_guard_set_library(const char[] name, bool available)
{
	if (StrEqual(name, "sourcebans++"))
		g_Runtime.hasSourceBansPP = available;
	else if (StrEqual(name, "sourcebans"))
		g_Runtime.hasSourceBans = available;
	else if (StrEqual(name, "materialadmin"))
		g_Runtime.hasMaterialAdmin = available;
	else if (StrEqual(name, "sourcetvmanager"))
		g_Runtime.hasSourceTVManager = available;
	else if (StrEqual(name, "sourceirc"))
		g_Runtime.hasSourceIRC = available;
	else if (StrEqual(name, "bansystem_access"))
		g_Runtime.hasBanSystemAccess = available;
	else
		return;

	LogDebug(Debug_Lifecycle, "lifecycle", "event=library_changed library=%s available=%d", name, available);
}

public void OnLibraryAdded(const char[] name)
{
	l4d2_guard_set_library(name, true);
}

public void OnLibraryRemoved(const char[] name)
{
	l4d2_guard_set_library(name, false);
}

public void OnClientPutInServer(int client)
{
	hit_hook_victim(client);
	l4d2_guard_reset_client(client);
	int accountId = GetSteamAccountID(client);
	if (accountId != 0) {
		l4d2_guard_aim_suspicion_promote_legacy(client, accountId);
		l4d2_guard_aim_suspicion_restore_client(client, accountId);
	}
	l4d2_guard_string_check_name(client);

	CreateTimer(30.0, timer_welcome, GetClientUserId(client));
}

public void OnClientDisconnect(int client)
{
	bhop_finish_streak(client, "disconnect");
	if (aim_map_transition_pending) {
		l4d2_guard_aim_suspicion_clear_legacy_user(GetClientUserId(client));
		l4d2_guard_aimbot_reset_client(client);
		playerinfo_aimlock[client] = 0;
		playerinfo_aimlock_sus[client] = 0;
		aim_suspicion_accountid[client] = 0;
		return;
	}

	l4d2_guard_aim_suspicion_clear_account(aim_suspicion_accountid[client], Tracking_Disconnected);
	l4d2_guard_aim_suspicion_clear_legacy_user(GetClientUserId(client));
	l4d2_guard_aimbot_reset_client(client);
	playerinfo_aimlock[client] = 0;
	playerinfo_aimlock_sus[client] = 0;
	aim_suspicion_accountid[client] = 0;
}

public void OnClientAuthorized(int client, const char[] auth)
{
	int accountId = GetSteamAccountID(client);
	if (accountId != 0 && accountId != aim_suspicion_accountid[client]) {
		if (aim_suspicion_accountid[client] != 0)
			l4d2_guard_aim_suspicion_clear_account(aim_suspicion_accountid[client], Tracking_Disconnected);
		l4d2_guard_aim_suspicion_promote_legacy(client, accountId);
		l4d2_guard_aim_suspicion_restore_client(client, accountId);
	}
}

public Action event_map_transition(Event event, const char[] name, bool dontBroadcast)
{
	aim_map_transition_pending = true;
	if (aim_map_carry_cleanup_timer != INVALID_HANDLE) {
		KillTimer(aim_map_carry_cleanup_timer);
		aim_map_carry_cleanup_timer = INVALID_HANDLE;
	}
	aim_transition_carry_accounts.Clear();
	/* Unauthenticated detections have no stable identity to carry across chapters. */
	int legacyUserids[MAXPLAYERS + 1];
	int legacyUseridCount = 0;
	for (int i = 0; i < aim_legacy_detections.Length; i++) {
		AimLegacyDetection detection;
		aim_legacy_detections.GetArray(i, detection, sizeof(detection));
		bool alreadyAdded = false;
		for (int j = 0; j < legacyUseridCount; j++) {
			if (legacyUserids[j] == detection.userid) {
				alreadyAdded = true;
				break;
			}
		}
		if (!alreadyAdded)
			legacyUserids[legacyUseridCount++] = detection.userid;
	}
	for (int i = 0; i < legacyUseridCount; i++) {
		int userid = legacyUserids[i];
		int client = GetClientOfUserId(userid);
		if (client < 1 || client > MaxClients || !is_player_valid(client))
			continue;

		int accountId = GetSteamAccountID(client);
		if (accountId != 0) {
			l4d2_guard_aim_suspicion_promote_legacy(client, accountId);
			continue;
		}

		for (int j = 0; j < aim_legacy_detections.Length; j++) {
			AimLegacyDetection detection;
			aim_legacy_detections.GetArray(j, detection, sizeof(detection));
			if (detection.userid != userid)
				continue;
			if (detection.cheat == CHEAT_AIMBOT)
				l4d2_guard_aimbot_set_client_detections(client, 0);
			else if (detection.cheat == CHEAT_AIMLOCK)
				playerinfo_aimlock[client] = 0;
		}
	}
	aim_legacy_detections.Clear();
	AimSuspicionRecord record;
	for (int i = 0; i < aim_suspicion_records.Length; i++) {
		aim_suspicion_records.GetArray(i, record, sizeof(record));
		if (record.detections <= 0)
			continue;

		bool alreadyAdded = false;
		for (int j = 0; j < aim_transition_carry_accounts.Length; j++) {
			if (aim_transition_carry_accounts.Get(j) == record.accountId) {
				alreadyAdded = true;
				break;
			}
		}
		if (!alreadyAdded)
			aim_transition_carry_accounts.Push(record.accountId);
	}
	return Plugin_Continue;
}

public void OnMapStart()
{
	/* LevelEnd disconnects clients before map start. Their account-keyed records and
	 * one-shot expiry timers survive this slot teardown and are restored on auth. */
	aim_map_transition_pending = false;
	if (aim_transition_carry_accounts.Length > 0)
		aim_map_carry_cleanup_timer = CreateTimer(120.0, timer_aim_tracking_map_carry_cleanup);
}

public Action timer_aim_tracking_map_carry_cleanup(Handle timer)
{
	aim_map_carry_cleanup_timer = INVALID_HANDLE;
	for (int i = 0; i < aim_transition_carry_accounts.Length; i++) {
		int accountId = aim_transition_carry_accounts.Get(i);
		if (l4d2_guard_aim_suspicion_find_client(accountId) == 0)
			l4d2_guard_aim_suspicion_clear_account(accountId, Tracking_Disconnected);
	}
	aim_transition_carry_accounts.Clear();
	return Plugin_Continue;
}

public void OnMapEnd()
{
	for (int client = 1; client <= MaxClients; client++)
		common_aim_reset(client);
	bhop_finish_all_streaks("map_end");
	aim_finish_map_stats();
}

public void OnPluginEnd()
{
	bhop_finish_all_streaks("plugin_end");
	aim_finish_map_stats();
	for (int i = aim_suspicion_records.Length - 1; i >= 0; i--)
		l4d2_guard_aim_suspicion_remove_record(i, Tracking_PluginUnload);
	g_Log.Close();
}

public Action event_player_spawn(Event event, const char[] name, bool dontBroadcast)
{
	int client = GetClientOfUserId(GetEventInt(event, "userid", -1));

	if (is_player_valid(client))
		playerinfo_time_teleported[client] = GetGameTime();

	return Plugin_Continue;
}

public void map_teleport(const char[] output, int caller, int activator, float delay)
{
	if (!is_player_valid(activator) || IsFakeClient(activator))
		return;

	playerinfo_time_teleported[activator] = GetGameTime();
}

public Action timer_welcome(Handle timer, int userid)
{
	int client = GetClientOfUserId(userid);

	/* Todo: Considering there are log-only options now...
	 * Perhaps I should check if ANYTHING can ban at all. */
	if (is_player_valid(client) && g_cvWelcome.BoolValue
		&& g_cvEnabled.BoolValue && g_cvBan.BoolValue)
		CPrintToChat(client, "%t %t", "Prefix", "welcome_msg", PLUGIN_VERSION);

	return Plugin_Continue;
}

public Action OnPlayerRunCmd(int client, int& buttons, int& impulse, float vel[3],
				float angles[3], int& weapon, int& subtype, int& cmdnum,
				int& tickcount, int& seed, int mouse[2])
{
	if (!is_player_valid(client) || IsFakeClient(client))
		return Plugin_Continue;

	int lastButtons = playerinfo_buttons[client][playerinfo_index[client]];

	/* Increment the index. */
	if (++playerinfo_index[client] >= CMD_LENGTH)
		playerinfo_index[client] = 0;

	/* Store when the tick was processed. */
	playerinfo_time_usercmd[client][playerinfo_index[client]] = GetGameTime();

	/* Store information. */
	l4d2_guard_backtrack_store_tickcount(client, tickcount);
	set_player_log_angles(client, angles, playerinfo_index[client]);
	playerinfo_buttons[client][playerinfo_index[client]] = buttons;
	aimbot_begin_command(client, GetGameTickCount());

	if (g_cvEnabled.BoolValue) {
		AutoJumpResult autoJump = AutoJump_Unchecked;
		/* Detect Macros. */
		if (macro_max && g_cvMacro.IntValue)
			autoJump = l4d2_guard_macro_check(client, buttons, lastButtons);

		/* Detect bhop. */
		if (g_cvBhop.IntValue)
			l4d2_guard_bhop_check(client, buttons, lastButtons, autoJump);

		/* Patch Angle-Cheats. */
		if (g_cvAnglesPatch.BoolValue)
			l4d2_guard_angles_patch(angles);

		/* Patch Backtracking. */
		if (g_cvBacktrackPatch.BoolValue)
			tickcount = l4d2_guard_backtrack_patch(client, tickcount);
	}

	return Plugin_Continue;
}
