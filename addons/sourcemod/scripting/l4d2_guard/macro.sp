static int macro_history[MAXPLAYERS + 1][MACRO_ARRAY][MACRO_LOG_LENGTH];
static int macro_detected[MAXPLAYERS + 1][MACRO_ARRAY];

void l4d2_guard_macro_reset_client(int client)
{
	for (int i = 0; i < MACRO_ARRAY; i++) {
		macro_detected[client][i] = 0;
		l4d2_guard_macro_reset_client_history(client, i);
	}
}

static void l4d2_guard_macro_reset_client_history(int client, int type)
{
	if (type < 0 || type >= MACRO_ARRAY)
		return;

	for (int i = 0; i < MACRO_LOG_LENGTH; i++)
		macro_history[client][type][i] = false;
}

AutoJumpResult l4d2_guard_macro_check(int client, const int buttons, int last_buttons)
{
	static int index[MAXPLAYERS + 1];
	AutoJumpResult autoJump = AutoJump_Unchecked;

	if (++index[client] >= tick_rate)
		index[client] = 0;

	for (int i = 0; i < MACRO_ARRAY; i++) {
		/* Skip macros we aren't checking for. */
		if (!process_macro_type(i))
			continue;

		if (i == MACRO_AUTOJUMP)
			autoJump = AutoJump_Checked;

		int input = get_macro_input(i);

		/* Player pressed the key. */
		bool key = (!(last_buttons & input) && (buttons & input)) ? true : false;
		macro_history[client][i][index[client]] = key;

		/* Only check for spam when the key is pressed. */
		if (!key)
			continue;

		int acc = 0;

		for (int k = 0; k < tick_rate; k++) {
			if (macro_history[client][i][k])
				acc++;
		}

		if (acc >= macro_max) {
			if (i == MACRO_AUTOJUMP)
				autoJump = AutoJump_Detected;
			l4d2_guard_detected_macro(client, i, acc);
		}
	}
	return autoJump;
}

static bool process_macro_type(int macro_type)
{
	/* Invalid macro type. */
	if (macro_type >= MACRO_ARRAY || macro_type < 0)
		return false;

	/* 0 == Test for all types. */
	if (!g_cvMacroMode.IntValue)
		return true;

	/* Check bit. */
	return (g_cvMacroMode.IntValue & (1 << macro_type)) ? true : false;
}

static int get_macro_input(int macro_type)
{
	switch (macro_type) {
	case MACRO_AUTOJUMP: return IN_JUMP;
	case MACRO_AUTOSHOOT: return IN_ATTACK;
	default: return 0;
	}
}

static void l4d2_guard_detected_macro(int client, int type, int presses)
{
	char string[20];
	char macro_name[sizeof(string)];

	/* Clear history, prevents overlap. */
	l4d2_guard_macro_reset_client_history(client, type);

	/* Already been logged once, ignore. */
	if (playerinfo_banned_flags[client][CHEAT_MACRO])
		return;

	/* Spam prevention. */
	if (playerinfo_time_forward[client][CHEAT_MACRO] > GetGameTime())
		return;


	switch (type) {
	case MACRO_AUTOJUMP: { strcopy(string, sizeof(string), "Auto-Jump"); }
	case MACRO_AUTOSHOOT: { strcopy(string, sizeof(string), "Auto-Shoot"); }
	default: { return; } /* Invalid type. */
	}
	strcopy(macro_name, sizeof(macro_name), string);

	int serverTick = GetGameTickCount();
	char sDetails[512];
	Format(sDetails, sizeof(sDetails), "Macro %s (Detection: %d | Presses: %d in %d commands | Threshold: %d | ServerTick: %d)",
		string, macro_detected[client][type] + 1, presses, tick_rate, macro_max, serverTick);


	macro_detected[client][type]++;
	LogDebug(Debug_Macro, "macro", "event=suspicion client=%d input=%s count=%d presses=%d window_commands=%d max_presses=%d server_tick=%d",
		client, macro_name, macro_detected[client][type], presses, tick_rate, macro_max, serverTick);

	/* Require a second detection before warning or enforcing. */
	if (macro_detected[client][type] < 2)
		return;

	/* Log (2 == detect, but no logging). */
	if (g_cvLog.BoolValue && g_cvMacro.IntValue < 2) {
		KeyValues record = l4d2_guard_log_setup_client(client, "macro");
		if (record != null) {
			record.SetNum("server_tick", serverTick);
			record.SetString("input", macro_name);
			record.SetNum("presses", presses);
			record.SetNum("window_commands", tick_rate);
			record.SetNum("threshold", macro_max);
		}
		Format(line_buffer, sizeof(line_buffer),
			"%s was detected of using %s.",
			line_buffer, sDetails);

		l4d2_guard_log(true, record);

		if (g_cvLogExtra.IntValue)
			l4d2_guard_log_extra(client);
	}

	int char_index;
	while (string[char_index]) {
		string[char_index] = CharToLower(string[char_index]); /* lower each character */
		char_index++;
	}
	Format(string, sizeof(string), "macro_%s", string);
	L4D2Guard_EmitAudit(client, string, macro_detected[client][type], float(macro_max));

	/* If we are using log-only, then don't warn, there's no point. */
	if (g_cvMacro.IntValue > -1) {
		/* Warnings. */
		switch (g_cvMacroWarning.IntValue) {
		case 1: {
			PrintCenterText(client, "[L4D2 Guard] Warning: Macro usage isn't allowed!");
			CPrintToChat(client, "%t %t", "Prefix", "chat_macro_warning");
		}
		case 2: {
			for (int i = 1; macro_detected[client][type] == 2 && i <= MaxClients; i++) {
				if (!is_player_valid(i) || IsFakeClient(i))
					continue;

				if (!is_player_admin(i))
					continue;

				CPrintToChat(i, "%t %t", "Prefix", "chat_macro_detected", client, macro_name);
			}
		}
		case 3: {
			/* Warn everyone once... */
			if (macro_detected[client][type] == 2) {
				/* The original broadcast targets every in-game client. */
				for (int i = 1; i <= MaxClients; i++) {
					if (IsClientInGame(i))
						CPrintToChat(i, "%t %t", "Prefix", "chat_macro_detected", client, macro_name);
				}
			}
		}
		}
	}

	if (macro_detected[client][type] < 5)
		return;

	playerinfo_banned_flags[client][CHEAT_MACRO] = true;

	if (g_cvMacro.IntValue == -1)
		return;

	if (g_cvMacroMethod.IntValue == 0)
		KickClient(client, "[L4D2 Guard] %T", "kick_macro", client, string);
	else
		l4d2_guard_ban_client(client, CHEAT_MACRO);
}

/* Macro detections decrement every 5 minutes.
 * Todo: Might wanna make it more frequent? */
public Action timer_decrement_macro(Handle timer)
{
	for (int i = 1; i <= MaxClients; i++) {
		for (int k = 0; k < MACRO_ARRAY; k++) {
			if (macro_detected[i][k] > 0)
				macro_detected[i][k]--;
		}
	}

	return Plugin_Continue;
}
