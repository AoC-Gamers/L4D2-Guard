static int jump_ticks[MAXPLAYERS + 1];
static int perfect_bhops[MAXPLAYERS + 1];
static int next_bhop[MAXPLAYERS + 1];
static int detections[MAXPLAYERS + 1];


// Assign an ID only to streaks that reach the regular log.
static int next_streak_id;
static int streak_id[MAXPLAYERS + 1];
static bool threshold_logged[MAXPLAYERS + 1];
static int air_presses[MAXPLAYERS + 1];
static AutoJumpResult streak_auto_jump[MAXPLAYERS + 1];
static const char auto_jump_labels[][] = {"not_evaluated", "evaluated_no_alert", "detected"};

static void log_bhop_streak(int client, const char[] reason, bool threshold = false)
{
	int extra = jump_ticks[client] - perfect_bhops[client];
	KeyValues record = l4d2_guard_log_setup_client(client, threshold ? "bhop_threshold" : "bhop");
	if (record != null) {
		record.SetNum("streak_id", streak_id[client]);
		record.SetString("reason", reason);
		record.SetNum("detections", detections[client]);
		record.SetNum("bhops", perfect_bhops[client]);
		record.SetNum("jump_commands", jump_ticks[client]);
		record.SetNum("extra_commands", extra);
		record.SetNum("air_presses", air_presses[client]);
		record.SetString("macro_auto_jump", auto_jump_labels[streak_auto_jump[client]]);
	}
	Format(line_buffer, sizeof(line_buffer),
		"%s %s (Streak: %d | Reason: %s | Detections: %d | Chained hops: %d | Jump commands: %d | Extra commands: %d | New jump presses in air: %d | Macro Auto-Jump: %s).",
		line_buffer, threshold ? "reached the Bhop ban threshold" : "Bhop streak summary",
		streak_id[client], reason, detections[client], perfect_bhops[client], jump_ticks[client],
		extra, air_presses[client], auto_jump_labels[streak_auto_jump[client]]);
	l4d2_guard_log(true, record);
}

static void bhop_reset(int client)
{
	streak_id[client] = 0;
	threshold_logged[client] = false;
	air_presses[client] = 0;
	streak_auto_jump[client] = AutoJump_Checked;
	/* -1 because the initial jump doesn't count. */
	jump_ticks[client] = -1;
	perfect_bhops[client] = -1;
	next_bhop[client] = GetGameTickCount();
}

void bhop_finish_streak(int client, const char[] reason)
{
	if (streak_id[client] && g_cvLog.BoolValue) {
		log_bhop_streak(client, reason);
		if (g_cvLogExtra.IntValue == 2 && IsClientInGame(client))
			l4d2_guard_log_extra(client);
	}
	bhop_reset(client);
}

void bhop_finish_all_streaks(const char[] reason)
{
	for (int client = 1; client <= MaxClients; client++) {
		if (IsClientInGame(client))
			bhop_finish_streak(client, reason);
	}
}

void l4d2_guard_bhop_reset_client(int client)
{
	bhop_reset(client);
	detections[client] = 0;
}

void l4d2_guard_bhop_check(int client, const int buttons, int last_buttons, AutoJumpResult autoJump)
{
	/* Player already banned / logged enough, no need to test anything. */
	if (playerinfo_banned_flags[client][CHEAT_BHOP])
		return;

	// A positive window wins. A negative result requires coverage of the whole streak.
	if (autoJump == AutoJump_Detected || (autoJump == AutoJump_Unchecked && streak_auto_jump[client] != AutoJump_Detected))
		streak_auto_jump[client] = autoJump;

	if ((buttons & IN_JUMP))
		jump_ticks[client]++;

	int flags = GetEntityFlags(client);
	if ((buttons & IN_JUMP) && !(last_buttons & IN_JUMP)) {
		if ((flags & FL_ONGROUND)) {
			if (GetGameTickCount() > next_bhop[client]) {
				next_bhop[client] = GetGameTickCount() + bhop_settings[BHOP_INDEX_AIR];
				perfect_bhops[client]++;
				check_bhop_max(client);
				if (playerinfo_banned_flags[client][CHEAT_BHOP])
					bhop_finish_streak(client, "tracking_stopped");
			}
			else {
				bhop_finish_streak(client, "short_interval");
			}
		}
		else {
			air_presses[client]++;
		}
	}
	else if ((flags & FL_ONGROUND)) {
		check_bhop_min(client);
		bhop_finish_streak(client, "landed");
	}
}

static void check_bhop_max(int client)
{
	/* Invalid max, disable max bhop bans. */
	if (bhop_settings[BHOP_INDEX_MAX] < bhop_settings_min[BHOP_INDEX_MAX])
		return;

	if (perfect_bhops[client] < bhop_settings[BHOP_INDEX_MAX])
		return;


	/* Client just hit the max threshhold, insta ban. */
	l4d2_guard_detected_bhop(client, true, true);
	l4d2_guard_ban_bhop(client);
}

static void check_bhop_min(int client)
{
	/* Invalid min-Bhop settings. */
	if (bhop_settings[BHOP_INDEX_MIN] < bhop_settings_min[BHOP_INDEX_MIN])
		return;

	if (perfect_bhops[client] < bhop_settings[BHOP_INDEX_MIN])
		return;

	/* Jump ticks buffer is set and jump ticks is higher than max, ignore. */
	if (bhop_settings[BHOP_INDEX_JUMP] > -1
		&& jump_ticks[client] > bhop_settings[BHOP_INDEX_JUMP]
		+ bhop_settings[BHOP_INDEX_MIN])
		return;


	l4d2_guard_detected_bhop(client, false, false);
}

static void l4d2_guard_detected_bhop(int client, bool force_log, bool banning)
{
	/* Detection expires in 10 minutes. */
	CreateTimer(600.0, timer_decrement_bhop, GetClientUserId(client));

	detections[client]++;
	LogDebug(Debug_Bhop, "bhop", "event=suspicion client=%d count=%d threshold=%d bhops=%d jump_ticks=%d",
		client, detections[client], bhop_settings[BHOP_INDEX_TOTAL], perfect_bhops[client], jump_ticks[client]);

	/* Don't log the first detection to the regular log. */
	if (detections[client] < 2 && force_log == false)
		return;

	if (g_cvCheatWarning.BoolValue
		&& !banning
		&& detections[client] < bhop_settings[BHOP_INDEX_TOTAL])
		l4d2_guard_warn_admins(client, CHEAT_BHOP, detections[client]);

	if (g_cvLog.BoolValue && !streak_id[client])
		streak_id[client] = ++next_streak_id;
	L4D2Guard_EmitAudit(client, "bhop", detections[client], float(perfect_bhops[client]), float(jump_ticks[client]));

	if (detections[client] >= bhop_settings[BHOP_INDEX_TOTAL])
		l4d2_guard_ban_bhop(client);
}

static void l4d2_guard_ban_bhop(int client)
{
	/* Already been banned, ignore. */
	if (playerinfo_banned_flags[client][CHEAT_BHOP])
		return;

	playerinfo_banned_flags[client][CHEAT_BHOP] = true;

	if (g_cvLog.BoolValue && !threshold_logged[client]) {
		threshold_logged[client] = true;
		log_bhop_streak(client, "ban_threshold", true);
		if (g_cvLogExtra.IntValue)
			l4d2_guard_log_extra(client);
	}
	l4d2_guard_ban_and_audit(client, CHEAT_BHOP, "bhop");
}

public Action timer_decrement_bhop(Handle timer, int userid)
{
	int client;

	client = GetClientOfUserId(userid);

	if (!is_player_valid(client))
		return Plugin_Continue;

	if (detections[client] > 0)
		detections[client]--;

	return Plugin_Continue;
}
