static int jump_ticks[MAXPLAYERS + 1];
static int perfect_bhops[MAXPLAYERS + 1];
static int next_bhop[MAXPLAYERS + 1];
static int detections[MAXPLAYERS + 1];


static void bhop_reset(int client)
{
	/* -1 because the initial jump doesn't count. */
	jump_ticks[client] = -1;
	perfect_bhops[client] = -1;
	next_bhop[client] = GetGameTickCount();
}

void l4d2_guard_bhop_reset_client(int client)
{
	bhop_reset(client);
	detections[client] = 0;
}

void l4d2_guard_bhop_check(int client, const int buttons, int last_buttons)
{
	/* Player already banned / logged enough, no need to test anything. */
	if (playerinfo_banned_flags[client][CHEAT_BHOP])
		return;

	if ((buttons & IN_JUMP))
		jump_ticks[client]++;

	int flags = GetEntityFlags(client);
	if ((buttons & IN_JUMP) && !(last_buttons & IN_JUMP)) {
		if ((flags & FL_ONGROUND)) {
			if (GetGameTickCount() > next_bhop[client]) {
				next_bhop[client] = GetGameTickCount() + bhop_settings[BHOP_INDEX_AIR];
				perfect_bhops[client]++;
				check_bhop_max(client);
			}
			else {
				bhop_reset(client);
			}
		}
	}
	else if ((flags & FL_ONGROUND)) {
		check_bhop_min(client);
		bhop_reset(client);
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
	char sDetails[512];
	Format(sDetails, sizeof(sDetails), "Detection: %d | Bhops: %d | JumpTicks: %d", detections[client], perfect_bhops[client], jump_ticks[client]);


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

	if (g_cvLog.BoolValue) {
		KeyValues record = l4d2_guard_log_setup_client(client, "bhop");
		Format(line_buffer, sizeof(line_buffer),
			"%s is suspected of using Bhop (%s).",
			line_buffer, sDetails);
		l4d2_guard_log(true, record);

		if (g_cvLogExtra.IntValue == 2)
			l4d2_guard_log_extra(client);
	}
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

	if (g_cvLog.BoolValue) {
		KeyValues record = l4d2_guard_log_setup_client(client, "bhop_threshold");
		Format(line_buffer, sizeof(line_buffer),
			"%s reached the Bhop ban threshold.",
			line_buffer);
		l4d2_guard_log(true, record);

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
