void l4d2_guard_warn_admins(int client, int cheat, int detections)
{
	char name[MAX_NAME_LENGTH];
	char type[16];
	int admins[MAXPLAYERS + 1];
	int n = 0;
	
	/* We'll assume the player is valid, as this function
	 * should never be called on invalid clients in the first place. */
	/* if (!is_player_valid(client))
		return; */
	
	/* Setup a list of admins. */
	for (int i = 1; i <= MaxClients; i++) {
		if (!is_player_valid(i))
			continue;
		
		if (IsFakeClient(i))
			continue;
		
		if (is_player_admin(i))
			admins[n++] = i;
	}
	
	/* No admins are on. */
	if (!n)
		return;
	
	switch (cheat) {
	case CHEAT_BHOP: { strcopy(type, sizeof(type), "Bhop"); }
	case CHEAT_AIMBOT: { strcopy(type, sizeof(type), "Aimbot"); }
	case CHEAT_AIMLOCK: { strcopy(type, sizeof(type), "Aimlock"); }
	/* Macros have their own warning system. */
	default: { return; }
	}
	
	if (!GetClientName(client, name, sizeof(name)))
		strcopy(name, sizeof(name), "[NAME_ERROR]");
	
	int threshold;
	if (g_cvBan.BoolValue) {
		if (cheat == CHEAT_AIMBOT && g_cvAimbot.IntValue > 1)
			threshold = g_cvAimbot.IntValue < AIMBOT_BAN_MIN ? AIMBOT_BAN_MIN : g_cvAimbot.IntValue;
		else if (cheat == CHEAT_AIMLOCK && g_cvAimlock.IntValue > 1)
			threshold = g_cvAimlock.IntValue < AIMLOCK_BAN_MIN ? AIMLOCK_BAN_MIN : g_cvAimlock.IntValue;
	}

	char progress[24];
	if (threshold > 0)
		FormatEx(progress, sizeof(progress), "%d/%d", detections, threshold);
	else
		IntToString(detections, progress, sizeof(progress));

	for (int i = 0; i < n; i++)
		CPrintToChat(admins[i], "%t %t",
			"Prefix", "admin_chat_warning_generic", name, type, progress);
}

/* Useless Todo: I should update this soon... But I won't :P */
void l4d2_guard_reset_client(int client)
{
	l4d2_guard_backtrack_reset_client(client);
	l4d2_guard_bhop_reset_client(client);
	l4d2_guard_macro_reset_client(client);
	l4d2_guard_aimbot_reset_client(client);
	l4d2_guard_convar_reset_client(client);

	playerinfo_index[client] = 0;
	playerinfo_aimlock_sus[client] = 0;
	playerinfo_aimlock[client] = 0;
	playerinfo_time_teleported[client] = 0.0;
	playerinfo_time_aimlock[client] = 0.0;
	playerinfo_time_process_aimlock[client] = 0.0;

	for (int i = 0; i < CHEAT_MAX; i++) {
		playerinfo_time_forward[client][i] = 0.0;
		playerinfo_banned_flags[client][i] = false;
	}

	for (int i = 0; i < CMD_LENGTH; i++) {
		playerinfo_buttons[client][i] = 0;
		playerinfo_time_usercmd[client][i] = 0.0;

		set_player_log_angles(client, view_as<float>({0.0, 0.0, 0.0}), i);
	}

}

void l4d2_guard_aim_tracking_start(int client, int cheat)
{
	if (client < 1 || client > MaxClients
		|| (cheat != CHEAT_AIMBOT && cheat != CHEAT_AIMLOCK))
		return;

	if (!is_player_valid(client) || IsFakeClient(client))
		return;

	int accountId = GetSteamAccountID(client);
	if (accountId == 0)
		return;

	int recordIndex = l4d2_guard_aim_suspicion_find_record(accountId, cheat);
	if (recordIndex == -1)
		return;
	AimSuspicionRecord record;
	aim_suspicion_records.GetArray(recordIndex, record, sizeof(record));
	if (record.tracking || record.detections < 2)
		return;

	record.tracking = true;
	aim_suspicion_accountid[client] = accountId;
	aim_suspicion_records.SetArray(recordIndex, record, sizeof(record));

	L4D2Guard_EmitTracking(client, record, Tracking_Started);
}

void l4d2_guard_aim_tracking_end_record(int recordIndex, L4D2GuardTrackingChange reason, int eventClient)
{
	AimSuspicionRecord record;
	aim_suspicion_records.GetArray(recordIndex, record, sizeof(record));
	if (!record.tracking)
		return;

	if (eventClient < 1 || eventClient > MaxClients || !is_player_valid(eventClient)
		|| GetSteamAccountID(eventClient) != record.accountId)
		eventClient = 0;
	record.tracking = false;
	aim_suspicion_records.SetArray(recordIndex, record, sizeof(record));

	L4D2Guard_EmitTracking(reason == Tracking_Disconnected ? 0 : eventClient, record, reason);
}

int l4d2_guard_aim_suspicion_find_record(int accountId, int cheat)
{
	if (accountId == 0 || aim_suspicion_records == null)
		return -1;

	AimSuspicionRecord record;
	for (int i = 0; i < aim_suspicion_records.Length; i++) {
		aim_suspicion_records.GetArray(i, record, sizeof(record));
		if (record.accountId == accountId && record.cheat == cheat)
			return i;
	}

	return -1;
}

int l4d2_guard_aim_suspicion_add_detection(int client, int cheat)
{
	int accountId = GetSteamAccountID(client);
	if (accountId == 0) {
		int count = (cheat == CHEAT_AIMBOT)
			? l4d2_guard_aimbot_get_client_detections(client) : playerinfo_aimlock[client];
		int token = ++aim_legacy_detection_token;
		AimLegacyDetection detection;
		detection.token = token;
		detection.userid = GetClientUserId(client);
		detection.cheat = cheat;
		detection.expiresAt = GetTime() + 600;
		aim_legacy_detections.PushArray(detection, sizeof(detection));
		DataPack pack;
		CreateDataTimer(600.0, cheat == CHEAT_AIMBOT ? timer_decrement_aimbot : timer_decrement_aimlock, pack);
		pack.WriteCell(token);
		return count + 1;
	}

	int recordIndex = l4d2_guard_aim_suspicion_find_record(accountId, cheat);
	AimSuspicionRecord record;
	if (recordIndex == -1) {
		record.accountId = accountId;
		record.cheat = cheat;
		record.detections = 0;
		record.generation = ++aim_suspicion_next_generation;
		record.nextDetectionId = 0;
		record.tracking = false;
		recordIndex = aim_suspicion_records.PushArray(record, sizeof(record));
	}
	else {
		aim_suspicion_records.GetArray(recordIndex, record, sizeof(record));
	}

	record.detections++;
	aim_suspicion_records.SetArray(recordIndex, record, sizeof(record));
	aim_suspicion_accountid[client] = accountId;

	l4d2_guard_aim_suspicion_schedule_expiry(recordIndex, 600.0);

	return record.detections;
}

void l4d2_guard_aim_suspicion_schedule_expiry(int recordIndex, float delay)
{
	AimSuspicionRecord record;
	aim_suspicion_records.GetArray(recordIndex, record, sizeof(record));
	record.nextDetectionId++;
	int detectionId = record.nextDetectionId;
	aim_suspicion_records.SetArray(recordIndex, record, sizeof(record));

	DataPack pack;
	CreateDataTimer(delay, timer_aim_suspicion_expired, pack);
	pack.WriteCell(record.accountId);
	pack.WriteCell(record.cheat);
	pack.WriteCell(record.generation);
	pack.WriteCell(detectionId);
}

int l4d2_guard_aim_suspicion_find_client(int accountId)
{
	for (int client = 1; client <= MaxClients; client++) {
		if (is_player_valid(client) && GetSteamAccountID(client) == accountId)
			return client;
	}
	return 0;
}

void l4d2_guard_aim_suspicion_remove_record(int recordIndex, L4D2GuardTrackingChange reason)
{
	AimSuspicionRecord record;
	aim_suspicion_records.GetArray(recordIndex, record, sizeof(record));
	int client = l4d2_guard_aim_suspicion_find_client(record.accountId);
	if (record.tracking)
		l4d2_guard_aim_tracking_end_record(recordIndex, reason, client);
	if (client > 0 && client <= MaxClients && GetSteamAccountID(client) == record.accountId) {
		if (record.cheat == CHEAT_AIMBOT)
			l4d2_guard_aimbot_set_client_detections(client, 0);
		else
			playerinfo_aimlock[client] = 0;
	}
	aim_suspicion_records.Erase(recordIndex);
}

public Action timer_aim_suspicion_expired(Handle timer, DataPack pack)
{
	pack.Reset();
	int accountId = pack.ReadCell();
	int cheat = pack.ReadCell();
	int generation = pack.ReadCell();
	int detectionId = pack.ReadCell();
	int recordIndex = l4d2_guard_aim_suspicion_find_record(accountId, cheat);
	if (recordIndex == -1)
		return Plugin_Continue;

	AimSuspicionRecord record;
	aim_suspicion_records.GetArray(recordIndex, record, sizeof(record));
	if (record.generation != generation || detectionId <= 0
		|| detectionId > record.nextDetectionId || record.detections <= 0)
		return Plugin_Continue;

	/* Every detection owns one non-repeating timer and a unique ID. The timer is
	 * consumed once by SourceMod, so out-of-order callbacks still decrement once. */
	record.detections--;
	int client = l4d2_guard_aim_suspicion_find_client(accountId);
	if (client > 0) {
		if (cheat == CHEAT_AIMBOT)
			l4d2_guard_aimbot_set_client_detections(client, record.detections);
		else
			playerinfo_aimlock[client] = record.detections;
	}
	aim_suspicion_records.SetArray(recordIndex, record, sizeof(record));
	if (record.detections == 0)
		l4d2_guard_aim_suspicion_remove_record(recordIndex, Tracking_Expired);

	return Plugin_Continue;
}

KeyValues new_guard_log_record(const char[] event)
{
	if (!g_cvLogFormat.BoolValue)
		return null;

	KeyValues record = new KeyValues("l4d2_guard");
	record.SetEscapeSequences(true);
	record.SetString("event", event);
	record.SetString("version", PLUGIN_VERSION);
	record.SetNum("timestamp", GetTime());
	record.SetNum("server_tick", GetGameTickCount());
	return record;
}

KeyValues l4d2_guard_log_setup_client(int client, const char[] event)
{
	char date[512], steamid64[32], accountId[16], ip[64];

	FormatTime(date, sizeof(date), dateformat, GetTime());

	if (GetClientAuthId(client, AuthId_SteamID64, steamid64, sizeof(steamid64), true) && !IsFakeClient(client)) {
		FormatEx(accountId, sizeof(accountId), "%u", GetSteamAccountID(client));
	} else {
		strcopy(accountId, sizeof(accountId), "unknown");
		strcopy(steamid64, sizeof(steamid64), "unknown");
	}
	GetClientIP(client, ip, sizeof(ip), true);

	FormatEx(line_buffer, sizeof(line_buffer),
		"%s [Version %s] {Name: \"%N\" | AccountID: %s | SteamID64: %s | IP: %s}",
		date, PLUGIN_VERSION, client, accountId, steamid64, ip);

	KeyValues record = new_guard_log_record(event);
	if (record != null) {
		char name[MAX_NAME_LENGTH];
		GetClientName(client, name, sizeof(name));
		record.SetString("name", name);
		record.SetString("accountid", accountId);
		record.SetString("steamid64", steamid64);
		record.SetString("ip", ip);
	}
	return record;
}

void l4d2_guard_log_extra(int client)
{
	char map[128], weapon[64];
	float pos[3], ang[3];

	GetClientAbsOrigin(client, pos);
	GetCurrentMap(map, sizeof(map));
	GetClientWeapon(client, weapon, sizeof(weapon));

	get_player_log_angles(client, 0, true, ang);

	int team = view_as<int>(L4D_GetClientTeam(client));
	float latencyIn = GetClientAvgLatency(client, NetFlow_Incoming);
	float latencyOut = GetClientAvgLatency(client, NetFlow_Outgoing);
	float lossIn = GetClientAvgLoss(client, NetFlow_Incoming);
	float lossOut = GetClientAvgLoss(client, NetFlow_Outgoing);
	float chokeIn = GetClientAvgChoke(client, NetFlow_Incoming);
	float chokeOut = GetClientAvgChoke(client, NetFlow_Outgoing);
	float connectionTime = GetClientTime(client);
	float gameTime = GetGameTime();

	FormatEx(line_buffer, sizeof(line_buffer),
		"\tPos={%.0f,%.0f,%.0f}, Angles={%.5f,%.5f,%.5f}, Map=\"%s\", Team={%d}, Weapon=\"%s\", Latency={Inc:%f,Out:%f}, Loss={Inc:%f,Out:%f}, Choke={Inc:%f,Out:%f}, ConnectionTime={%f seconds}, GameTime={%f seconds}",
		pos[0], pos[1], pos[2],
		ang[0], ang[1], ang[2],
		map, team, weapon, latencyIn, latencyOut, lossIn, lossOut,
		chokeIn, chokeOut, connectionTime, gameTime);

	KeyValues record = new_guard_log_record("extra");
	if (record != null) {
		record.SetNum("team", team);
		record.SetFloat("latency_in", latencyIn);
		record.SetFloat("latency_out", latencyOut);
		record.SetFloat("loss_in", lossIn);
		record.SetFloat("loss_out", lossOut);
		record.SetFloat("choke_in", chokeIn);
		record.SetFloat("choke_out", chokeOut);
		record.SetFloat("connection_seconds", connectionTime);
		record.SetFloat("game_seconds", gameTime);
		record.SetNum("userid", GetClientUserId(client));
		record.SetString("map", map);
		record.SetString("weapon", weapon);
		record.SetVector("position", pos);
		record.SetVector("angles", ang);
	}
	l4d2_guard_log(false, record);
}

void guard_log_path(bool structured, char[] path, int length)
{
	if (structured)
		BuildPath(Path_SM, path, length, "logs/l4d2_guard.kv.log");
	else
		strcopy(path, length, log_file);
}

// Takes ownership of record. A null record selects the plain-text writer.
void l4d2_guard_log(bool cleanup, KeyValues record)
{
	char path[PLATFORM_MAX_PATH];
	guard_log_path(record != null, path, sizeof(path));
	File file = OpenFile(path, "a");

	if (file == null) {
		delete record;
		LogError("Cannot open log file %s", path);
		return;
	}

	/* Remove invalid characters.
	 * This doesn't care about invalid utf-8 formatting,
	 * only ASCII control characters. */
	if (cleanup) {
		for (int i = 0; line_buffer[i]; i++) {
			if (line_buffer[i] == '\n' || line_buffer[i] == 0x0d)
				line_buffer[i] = '*';
			else if (line_buffer[i] < 32)
				line_buffer[i] = '#';
		}
	}

	int demoTick = guard_recording_tick();

	if (record != null) {
		if (demoTick >= 0)
			record.SetNum("demo_tick", demoTick);
		int length = record.ExportLength + 1;
		char[] block = new char[length];
		if (!record.ExportToString(block, length) || !file.WriteString(block, false))
			LogError("Cannot write KeyValues record to %s", path);
		delete record;
	} else if (demoTick >= 0) {
		WriteFileLine(file, "%s [DemoTick: %d]", line_buffer, demoTick);
	} else {
		WriteFileLine(file, "%s", line_buffer);
	}
	/* Just echo log lines to SourceIRC */
	if (g_cvSourceIrc.BoolValue && g_Runtime.hasSourceIRC) {
		/* Note- SourceIRC Expects messages to be clean with no \r or \n, so clean it if not already done. */
		if (!cleanup) {
			for (int i = 0; line_buffer[i]; i++) {
				if (line_buffer[i] == '\n' || line_buffer[i] == 0x0d)
					line_buffer[i] = '*';
				else if (line_buffer[i] < 32)
					line_buffer[i] = '#';
			}
		}
		IRC_MsgFlaggedChannels("l4d2_guard", "[L4D2 Guard] %s", line_buffer);
	}
	CloseHandle(file);
}

void l4d2_guard_log_first_time_setup()
{
	/* Some admins may not understand how to interpret cheat logs
	 * correctly, thus, we should warn them so they don't panic
	 * over trivial stuff. */
	char path[PLATFORM_MAX_PATH];
	guard_log_path(g_cvLogFormat.BoolValue, path, sizeof(path));
	if (!FileExists(path, false, NULL_STRING)) {
		FormatEx(line_buffer, sizeof(line_buffer),
"=========[Notice]=========\n\
Thank you for installing L4D2 Guard %s!\n\
Just a few notes about this Anti-Cheat:\n\n\
If a player is logged as \"suspected\" of using cheats, they are not necessarily cheating.\n\
If the suspicions logged are few and rare, they are likely false positives.\n\
An automatic ban is triggered by 5 or more \"suspicions\" or by one \"detection\".\n\
If you think a ban may be incorrect, please do not hesitate to let me know.\n\n\
That is all, have a wonderful day~\n\n\n", PLUGIN_VERSION);
		l4d2_guard_log(false, new_guard_log_record("notice"));
	}
}

// Stock BaseBans has no library forward. Check its current status at selection time.
bool bBaseBansRunning()
{
	Handle plugins = GetPluginIterator();
	char path[PLATFORM_MAX_PATH];
	bool found = false;
	while (MorePlugins(plugins)) {
		Handle plugin = ReadPlugin(plugins);
		GetPluginFilename(plugin, path, sizeof(path));
		ReplaceString(path, sizeof(path), "\\", "/");
		int basename = FindCharInString(path, '/', true) + 1;
		if (StrEqual(path[basename], "basebans.smx", false) && GetPluginStatus(plugin) == Plugin_Running) {
			found = true;
			break;
		}
	}
	delete plugins;
	return found;
}

BanProvider eSelectBanProvider()
{
	bool baseBans = bBaseBansRunning();
	int count = view_as<int>(g_Runtime.hasBanSystemAccess) + view_as<int>(g_Runtime.hasMaterialAdmin)
		+ view_as<int>(g_Runtime.hasSourceBansPP) + view_as<int>(g_Runtime.hasSourceBans) + view_as<int>(baseBans);
	if (count > 1)
		return Ban_Conflict;
	if (g_Runtime.hasBanSystemAccess)
		return bCanRequestBanWithAccess() ? Ban_Access : Ban_AccessUnavailable;
	if (g_Runtime.hasMaterialAdmin)
		return Ban_MaterialAdmin;
	if (g_Runtime.hasSourceBansPP)
		return Ban_SourceBansPP;
	if (g_Runtime.hasSourceBans)
		return Ban_SourceBans;
	return baseBans ? Ban_BaseBans : Ban_None;
}

static BanProvider eCheckBanProvider(int client, int cheat, const char[] reason)
{
	BanProvider provider = eSelectBanProvider();
	if (provider == Ban_None || provider == Ban_Conflict || provider == Ban_AccessUnavailable)
		playerinfo_banned_flags[client][cheat] = false; // A later detection can use a restored provider.
	switch (provider) {
		case Ban_None: {
			char name[MAX_NAME_LENGTH];
			GetClientName(client, name, sizeof(name));
			ReplaceString(name, sizeof(name), "\r", " ");
			ReplaceString(name, sizeof(name), "\n", " ");
			PrintToServer("[L4D2 Guard] Ban skipped: no supported ban provider is loaded. Player=%s | UserID=%d | AccountID=%u | Minutes=%d | Reason=%s",
				name, GetClientUserId(client), GetSteamAccountID(client), get_ban_length(cheat), reason);
			LogDebug(Debug_Bans, "bans", "event=ban_skipped client=%d check=%d cause=no_provider", client, cheat);
		}
		case Ban_Conflict: {
			LogDebug(Debug_Bans, "bans", "event=ban_skipped client=%d check=%d cause=provider_conflict", client, cheat);
		}
		case Ban_AccessUnavailable: {
			LogDebug(Debug_Bans, "bans", "event=ban_skipped client=%d check=%d provider=bansystem cause=unavailable", client, cheat);
		}
	}
	return provider;
}

bool l4d2_guard_ban_client(int client, int cheat)
{
	char reason[128];
	bool log_only = false;

	/* Banning has been disabled, don't forward the ban and don't ban. */
	if (!g_cvBan.BoolValue) {
		LogDebug(Debug_Bans, "bans", "event=ban_skipped client=%d check=%d cause=disabled", client, cheat);
		return false;
	}

	/* Check if log only mode has been enabled, in which case, don't ban. */
	switch (cheat) {
	case CHEAT_CHATCLEAR: { log_only = g_cvChatClear.IntValue < 0; }
	case CHEAT_CONVAR: { log_only = g_cvDetectConVar.IntValue < 0; }
	case CHEAT_BHOP: { log_only = g_cvBhop.IntValue < 0; }
	/* Aimbot and Aimlock have their own dedicated log-only mode. */
	case CHEAT_MACRO: { log_only = g_cvMacro.IntValue < 0; }
	case CHEAT_NEWLINE_NAME: { log_only = g_cvFilterName.IntValue < 0; }
	}

	if (log_only) {
		LogDebug(Debug_Bans, "bans", "event=ban_skipped client=%d check=%d cause=log_only", client, cheat);
		return false;
	}

	switch (cheat) {
	case CHEAT_CHATCLEAR: { Format(reason, sizeof(reason),
		"[L4D2 Guard %s] %T", PLUGIN_VERSION, "ban_chat_clear", client); }
	case CHEAT_CONVAR: { Format(reason, sizeof(reason),
		"[L4D2 Guard %s] %T", PLUGIN_VERSION, "ban_convar", client); }
	case CHEAT_BHOP: { Format(reason, sizeof(reason),
		"[L4D2 Guard %s] %T", PLUGIN_VERSION, "ban_bhop", client); }
	case CHEAT_AIMBOT: { Format(reason, sizeof(reason),
		"[L4D2 Guard %s] %T", PLUGIN_VERSION, "ban_aimbot", client); }
	case CHEAT_AIMLOCK: { Format(reason, sizeof(reason),
		"[L4D2 Guard %s] %T", PLUGIN_VERSION, "ban_aimlock", client); }
	case CHEAT_MACRO: { Format(reason, sizeof(reason),
		"[L4D2 Guard %s] %T", PLUGIN_VERSION, "ban_macro", client); }
	case CHEAT_NEWLINE_NAME: { Format(reason, sizeof(reason),
		"[L4D2 Guard %s] %T", PLUGIN_VERSION, "ban_name_newline", client); }
	default: return false;
	}

	BanProvider provider = eCheckBanProvider(client, cheat, reason);
	if (provider == Ban_None || provider == Ban_Conflict || provider == Ban_AccessUnavailable)
		return false;

	int userid = GetClientUserId(client);
	bool aimDetection = cheat == CHEAT_AIMBOT || cheat == CHEAT_AIMLOCK;
	int accountId = 0;
	if (aimDetection) {
		accountId = GetSteamAccountID(client);
		L4D2Guard_EmitBanRequested(client, cheat, get_ban_length(cheat), reason);
	}

	// BanSystem reads its own active incident before the tracking closes.
	bool requested = false;
	if (provider == Ban_Access && GetClientOfUserId(userid) == client && eCheckBanProvider(client, cheat, reason) == provider)
		requested = L4D2Guard_RequestBanWithAccess(client, cheat, reason);

	if (aimDetection) {
		int recordIndex = l4d2_guard_aim_suspicion_find_record(accountId, cheat);
		if (recordIndex != -1)
			l4d2_guard_aim_suspicion_remove_record(recordIndex, Tracking_BanRequested);
	}
	if (provider == Ban_Access)
		return requested;

	// Observers of the forwards may have changed the client or provider.
	if (GetClientOfUserId(userid) != client || eCheckBanProvider(client, cheat, reason) != provider)
		return false;
	switch (provider) {
		case Ban_BaseBans: {
			requested = BanClient(client, get_ban_length(cheat), BANFLAG_AUTHID, reason, reason, "l4d2_guard", 0);
			LogDebug(Debug_Bans, "bans", "event=ban_request_result provider=basebans userid=%d check=%d accepted=%d",
				userid, cheat, requested);
			if (!requested && GetClientOfUserId(userid) == client)
				playerinfo_banned_flags[client][cheat] = false;
			return requested;
		}
		case Ban_MaterialAdmin: {
			LogDebug(Debug_Bans, "bans", "event=ban_requested provider=materialadmin client=%d check=%d", client, cheat);
			if (!MABanPlayer(0, client, MA_BAN_STEAM, get_ban_length(cheat), reason))
				return false;
		}
		case Ban_SourceBansPP: {
			LogDebug(Debug_Bans, "bans", "event=ban_requested provider=sourcebanspp client=%d check=%d", client, cheat);
			SBPP_BanPlayer(0, client, get_ban_length(cheat), reason);
		}
		case Ban_SourceBans: {
			LogDebug(Debug_Bans, "bans", "event=ban_requested provider=sourcebans client=%d check=%d", client, cheat);
			SBBanPlayer(0, client, get_ban_length(cheat), reason);
		}
		default: return false;
	}

	CreateTimer(5.0, timer_kick, userid);
	return true;
}

void l4d2_guard_ban_and_audit(int client, int cheat, const char[] detector)
{
	int userid = GetClientUserId(client);
	bool requested = l4d2_guard_ban_client(client, cheat);
	if (GetClientOfUserId(userid) == client)
		L4D2Guard_EmitAudit(client, detector, requested ? AUDIT_BAN : AUDIT_LOG_ONLY);
}

public Action timer_kick(Handle timer, int userid)
{
	int client = GetClientOfUserId(userid);

	if (is_player_valid(client))
		KickClient(client, "%T", "kick_ban_generic", client);

	return Plugin_Continue;
}

int get_ban_length(int cheat)
{
	return ((ban_length_overwrite[cheat] <= -1) ? g_cvBanLength.IntValue : ban_length_overwrite[cheat]);
}

void get_player_log_angles(int client, int tick, bool latest, float writeto[3])
{
	int i = tick;

	if (latest) {
		i = playerinfo_index[client];
	}
	else {
		while (i < 0)
			i += CMD_LENGTH;
		while (i >= CMD_LENGTH)
			i -= CMD_LENGTH;
	}

	writeto[0] = playerinfo_angles[client][i][0];
	writeto[1] = playerinfo_angles[client][i][1];
	writeto[2] = playerinfo_angles[client][i][2];
}

void set_player_log_angles(int client, float ang[3], int tick)
{
	int i = tick;

	/* Normalize tick. */
	while (i < 0)
		i += CMD_LENGTH;
	while (i >= CMD_LENGTH)
		i -= CMD_LENGTH;

	playerinfo_angles[client][i][0] = ang[0];
	playerinfo_angles[client][i][1] = ang[1];
	playerinfo_angles[client][i][2] = ang[2];
}

void aim_at_point(const float p1[3], const float p2[3], float writeto[3])
{
	SubtractVectors(p2, p1, writeto);
	GetVectorAngles(writeto, writeto);

	while (writeto[0] > 90.0)
		writeto[0] -= 360.0;
	while (writeto[0] < -90.0)
		writeto[0] += 360.0;
	while (writeto[1] > 180.0)
		writeto[1] -= 360.0;
	while (writeto[1] < -180.0)
		writeto[1] += 360.0;

	writeto[2] = 0.0;
}

float angle_delta(float []a1, float []a2)
{
	float pitch = a1[0] - a2[0];
	float yaw = a1[1] - a2[1];
	yaw -= 360.0 * RoundToNearest(yaw / 360.0);
	return SquareRoot(pitch * pitch + yaw * yaw);
}

bool skip_due_to_loss(int client)
{
	/* Debate: What percentage should this be at?
	 * Skip detection if the loss is more than 50% */
	if (g_cvLossFix.BoolValue)
		return GetClientAvgLoss(client, NetFlow_Both) > 0.5;

	return false;
}

int time_to_ticks(float time)
{
	if (time > 0.0)
		return RoundToNearest(time / GetTickInterval());

	return 0;
}

int intabs(int num)
{
	return ((num < 0) ? num * -1 : num);
}

bool is_player_admin(int client)
{
	/* Todo: I don't know if this is correct. */
	return CheckCommandAccess(client, "", ADMFLAG_GENERIC | ADMFLAG_KICK | ADMFLAG_SLAY, true);
}

bool is_player_valid(int client)
{
	return (client >= 1 && client <= MaxClients
		&& IsClientConnected(client) && IsClientInGame(client)
		&& !IsClientSourceTV(client));
}

void l4d2_guard_aim_suspicion_note_detection(int client)
{
	if (aim_suspicion_accountid[client] == 0)
		aim_suspicion_accountid[client] = GetSteamAccountID(client);
}

void l4d2_guard_aim_suspicion_restore_client(int client, int accountId)
{
	aim_suspicion_accountid[client] = accountId;
	for (int cheat = CHEAT_AIMBOT; cheat <= CHEAT_AIMLOCK; cheat++) {
		int recordIndex = l4d2_guard_aim_suspicion_find_record(accountId, cheat);
		if (recordIndex != -1) {
			AimSuspicionRecord record;
			aim_suspicion_records.GetArray(recordIndex, record, sizeof(record));
			if (cheat == CHEAT_AIMBOT)
				l4d2_guard_aimbot_set_client_detections(client, record.detections);
			else
				playerinfo_aimlock[client] = record.detections;
		}
	}
}

int l4d2_guard_aim_suspicion_find_legacy_token(int token)
{
	for (int i = 0; i < aim_legacy_detections.Length; i++) {
		AimLegacyDetection detection;
		aim_legacy_detections.GetArray(i, detection, sizeof(detection));
		if (detection.token == token)
			return i;
	}
	return -1;
}

void l4d2_guard_aim_suspicion_legacy_timer_expired(DataPack pack, int cheat)
{
	pack.Reset();
	int token = pack.ReadCell();
	int index = l4d2_guard_aim_suspicion_find_legacy_token(token);
	if (index == -1)
		return;
	AimLegacyDetection detection;
	aim_legacy_detections.GetArray(index, detection, sizeof(detection));
	aim_legacy_detections.Erase(index);
	int client = GetClientOfUserId(detection.userid);
	if (!is_player_valid(client))
		return;
	if (cheat == CHEAT_AIMBOT) {
		if (l4d2_guard_aimbot_get_client_detections(client) > 0)
			l4d2_guard_aimbot_set_client_detections(client, l4d2_guard_aimbot_get_client_detections(client) - 1);
	}
	else if (playerinfo_aimlock[client] > 0) {
		playerinfo_aimlock[client]--;
	}
}

void l4d2_guard_aim_suspicion_clear_legacy_user(int userid)
{
	for (int i = aim_legacy_detections.Length - 1; i >= 0; i--) {
		AimLegacyDetection detection;
		aim_legacy_detections.GetArray(i, detection, sizeof(detection));
		if (detection.userid == userid)
			aim_legacy_detections.Erase(i);
	}
}

void l4d2_guard_aim_suspicion_promote_legacy(int client, int accountId)
{
	int userid = GetClientUserId(client);
	int promoted[2];
	promoted[0] = 0;
	promoted[1] = 0;
	for (int i = aim_legacy_detections.Length - 1; i >= 0; i--) {
		AimLegacyDetection detection;
		aim_legacy_detections.GetArray(i, detection, sizeof(detection));
		if (detection.userid != userid)
			continue;

		float remaining = float(detection.expiresAt - GetTime());
		if (remaining <= 0.0) {
			if (detection.cheat == CHEAT_AIMBOT && l4d2_guard_aimbot_get_client_detections(client) > 0)
				l4d2_guard_aimbot_set_client_detections(client, l4d2_guard_aimbot_get_client_detections(client) - 1);
			else if (detection.cheat == CHEAT_AIMLOCK && playerinfo_aimlock[client] > 0)
				playerinfo_aimlock[client]--;
			aim_legacy_detections.Erase(i);
			continue;
		}

		int cheat = detection.cheat;
		int recordIndex = l4d2_guard_aim_suspicion_find_record(accountId, cheat);
		AimSuspicionRecord record;
		if (recordIndex == -1) {
			record.accountId = accountId;
			record.cheat = cheat;
			record.detections = 0;
			record.generation = ++aim_suspicion_next_generation;
			record.nextDetectionId = 0;
			record.tracking = false;
			recordIndex = aim_suspicion_records.PushArray(record, sizeof(record));
		}
		else
			aim_suspicion_records.GetArray(recordIndex, record, sizeof(record));

		record.detections++;
		aim_suspicion_records.SetArray(recordIndex, record, sizeof(record));
		l4d2_guard_aim_suspicion_schedule_expiry(recordIndex, remaining);
		promoted[cheat == CHEAT_AIMBOT ? 0 : 1]++;
		aim_legacy_detections.Erase(i);
	}

	for (int cheat = CHEAT_AIMBOT; cheat <= CHEAT_AIMLOCK; cheat++) {
		int recordIndex = l4d2_guard_aim_suspicion_find_record(accountId, cheat);
		if (recordIndex == -1)
			continue;
		AimSuspicionRecord record;
		aim_suspicion_records.GetArray(recordIndex, record, sizeof(record));
		if (cheat == CHEAT_AIMBOT)
			l4d2_guard_aimbot_set_client_detections(client, record.detections);
		else
			playerinfo_aimlock[client] = record.detections;
		if (promoted[cheat == CHEAT_AIMBOT ? 0 : 1] > 0 && record.detections >= 2)
			l4d2_guard_aim_tracking_start(client, cheat);
	}
}

void l4d2_guard_aim_suspicion_clear_account(int accountId, L4D2GuardTrackingChange reason)
{
	if (accountId == 0 || aim_suspicion_records == null)
		return;

	for (int i = aim_suspicion_records.Length - 1; i >= 0; i--) {
		AimSuspicionRecord record;
		aim_suspicion_records.GetArray(i, record, sizeof(record));
		if (record.accountId == accountId)
			l4d2_guard_aim_suspicion_remove_record(i, reason);
	}
}

bool bCanRequestBanWithAccess()
{
	// Older Access builds register the same library without the Guard ban native.
	return g_Runtime.hasBanSystemAccess
		&& GetFeatureStatus(FeatureType_Native, "BSAccess_RequestL4D2GuardBan") == FeatureStatus_Available;
}

// Access owns durability and never falls through to another provider.
bool L4D2Guard_RequestBanWithAccess(int client, int cheat, const char[] reason)
{
	if (!bCanRequestBanWithAccess()) {
		LogDebug(Debug_Bans, "bans", "event=ban_skipped client=%d check=%d provider=bansystem cause=unavailable", client, cheat);
		return false;
	}
	int accountId = GetSteamAccountID(client);
	int trackingId = L4D2Guard_FindTrackingId(accountId, cheat, false);
	bool accepted = BSAccess_RequestL4D2GuardBan(client, accountId, trackingId, get_ban_length(cheat), reason);
	LogDebug(Debug_Bans, "bans", "event=ban_request_result provider=bansystem client=%d check=%d tracking_id=%d accepted=%d",
		client, cheat, trackingId, accepted);
	return accepted;
}

bool is_common_infected(int entity)
{
	if (entity <= MaxClients || !IsValidEntity(entity))
		return false;

	char classname[32];
	GetEntityClassname(entity, classname, sizeof(classname));
	return StrEqual(classname, "infected");
}

void get_common_aim_point(int target, float point[3])
{
	float angles[3];
	int attachment = LookupEntityAttachment(target, "eyes");
	if (attachment <= 0 || !GetEntityAttachment(target, attachment, point, angles)) {
		float bounds[3];
		GetEntPropVector(target, Prop_Send, "m_vecMaxs", bounds);
		GetEntPropVector(target, Prop_Send, "m_vecOrigin", point);
		point[2] += bounds[2] * 0.75;
	}
}
