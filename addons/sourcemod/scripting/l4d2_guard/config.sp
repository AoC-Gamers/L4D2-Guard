void l4d2_guard_config_setup()
{
	g_cvStartupPrint = CreateConVar("l4d2_guard_startup_print", "0",
		"Print the startup banner, ban provider status and Bhop settings after configuration loads. 0 = silent, 1 = print.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);

	g_cvEnabled = CreateConVar("l4d2_guard_enable", "1",
		"Enable Guard detection and prevention checks. 0 = off, 1 = on.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvWelcome = CreateConVar("l4d2_guard_welcome", "0",
		"Show the Guard welcome message to connecting players. 0 = off, 1 = on.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvSourceIrc = CreateConVar("l4d2_guard_sourceirc", "1",
		"Relay Guard log messages to SourceIRC channels flagged 'l4d2_guard' when SourceIRC is loaded.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvLog = CreateConVar("l4d2_guard_log", "1",
		"Write detection reports to the Guard log. Use l4d2_guard_log_format to select the file format.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvLogFormat = CreateConVar("l4d2_guard_log_format", "0",
		"Select the detection log file. 0 = l4d2_guard.log (plain text), 1 = l4d2_guard.kv.log (Valve KeyValues).",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvLogExtra = CreateConVar("l4d2_guard_log_extra", "1",
		"Include player, map and network details in supported reports. 0 = off, 1 = enforcement and selected reports, 2 = also include suspicion reports.",
		FCVAR_PROTECTED, true, 0.0, true, 2.0);
	g_cvLogMisc = CreateConVar("l4d2_guard_log_misc", "0",
		"Log kicks for failed ConVar queries or excessive interpolation, and invalid-name reports.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvLogDate = CreateConVar("l4d2_guard_log_date", "{year}/{month}/{day} {hour}:{minute}:{second}",
		"Date and time format for player log entries. Run sm_guard datefmt to list the supported tokens.",
		FCVAR_PROTECTED, false, 0.0, false, 0.0);
	g_cvBan = CreateConVar("l4d2_guard_ban", "1",
		"Allow Guard to request bans through the active ban provider. 0 = off, 1 = on.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvBanLength = CreateConVar("l4d2_guard_ban_length", "0",
		"Default ban duration in minutes. 0 = permanent. Detector-specific durations are set with sm_guard banlen.",
		FCVAR_PROTECTED, true, 0.0, false, 0.0);
	g_cvCheatWarning = CreateConVar("l4d2_guard_cheat_warning", "1",
		"Notify admins in chat when a detector reports a suspicion. 0 = off, 1 = on.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvAnglesPatch = CreateConVar("l4d2_guard_angles_patch", "1",
		"Clamp vertical view angles and reset view roll. 0 = off, 1 = on.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvChatClear = CreateConVar("l4d2_guard_chatclear", "1",
		"Detect attempts to clear chat. -1 = log only, 0 = off, 1 = enforce.",
		FCVAR_PROTECTED, true, -1.0, true, 1.0);
	g_cvDetectConVar = CreateConVar("l4d2_guard_convar", "1",
		"Check client ConVar values. -1 = log invalid values, 0 = off, 1 = enforce.",
		FCVAR_PROTECTED, true, -1.0, true, 1.0);
	g_cvBhop = CreateConVar("l4d2_guard_bhop", "5",
		"Select the Bhop preset. 0 = off, 3 = custom (sm_guard bhop), 4 = low, 5 = medium, 6 = high. Use -3 through -6 for log-only mode. Values 1 and 2 are reserved.",
		FCVAR_PROTECTED, true, -6.0, true, 6.0);
	g_cvCommonInfectedFlags = CreateConVar("l4d2_guard_common_infected_flags", "3",
		"Log target switches between common infected. 0 = off, 1 = Aimbot, 2 = Aimlock, 3 = both. Common kills are excluded from Autoshoot and never count toward bans.",
		FCVAR_PROTECTED, true, 0.0, true, 3.0);
	g_cvAimbot = CreateConVar("l4d2_guard_aimbot", "5",
		"Aimbot detection threshold. 0 = off, 1 = log only, 2 or higher = request a ban at the configured count (minimum 5 detections).",
		FCVAR_PROTECTED, true, 0.0, false, 0.0);
	g_cvAimbotAutoshoot = CreateConVar("l4d2_guard_aimbot_autoshoot", "1",
		"Include the Autoshoot signal in Aimbot checks on eligible kills. 0 = off, 1 = on.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvAimlock = CreateConVar("l4d2_guard_aimlock", "10",
		"Aimlock detection threshold. 0 = off, 1 = log only, 2 or higher = request a ban at the configured count (minimum 5 detections).",
		FCVAR_PROTECTED, true, 0.0, false, 0.0);
	g_cvAimlockLight = CreateConVar("l4d2_guard_aimlock_light", "1",
		"Limit each Aimlock scan to five eligible queued players. 0 = scan all eligible players, 1 = use the queue.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvBacktrackPatch = CreateConVar("l4d2_guard_backtrack_patch", "0",
		"Apply the Guard backtrack correction to command ticks. 0 = off, 1 = on.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvBacktrackTolerance = CreateConVar("l4d2_guard_backtrack_tolerance", "0",
		"Number of ticks of variation allowed by the backtrack correction (0 to 3).",
		FCVAR_PROTECTED, true, 0.0, true, 3.0);
	g_cvMaxLerp = CreateConVar("l4d2_guard_max_lerp", "0",
		"Kick players whose interpolation exceeds this limit in milliseconds. Values below 105 disable the check.",
		FCVAR_PROTECTED, true, 0.0, true, 510.0); /* 500 is max possible. */
	g_cvMacro = CreateConVar("l4d2_guard_macro", "0",
		"Detect repeated jump or attack presses at launch tickrates from 60 to 200. -1 = log only, 0 = off, 1 = enforce and log, 2 = enforce without the detection file entry.",
		FCVAR_PROTECTED, true, -1.0, true, 2.0);
	g_cvMacroWarning = CreateConVar("l4d2_guard_macro_warning", "1",
		"Choose who receives macro warnings in enforcement modes. 0 = nobody, 1 = player, 2 = admins, 3 = everyone.",
		FCVAR_PROTECTED, true, 0.0, true, 3.0);
	g_cvMacroMethod = CreateConVar("l4d2_guard_macro_method", "0",
		"Action at the macro enforcement threshold. 0 = kick, 1 = request a ban.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvMacroMode = CreateConVar("l4d2_guard_macro_mode", "0",
		"Choose which inputs the macro detector checks. 0 or 3 = both, 1 = jump, 2 = attack.",
		FCVAR_PROTECTED, true, 0.0, true, 3.0);
	g_cvFilterName = CreateConVar("l4d2_guard_filter_name", "1",
		"Handle invalid player names. -1 = log only, 0 = off, 1 = kick, 2 = request a ban for newlines and kick for other invalid characters.",
		FCVAR_PROTECTED, true, -1.0, true, 2.0);
	g_cvFilterChat = CreateConVar("l4d2_guard_filter_chat", "1",
		"Block chat messages containing invalid characters. 0 = off, 1 = on.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvLossFix = CreateConVar("l4d2_guard_loss_fix", "1",
		"Skip selected aim checks when player packet loss exceeds the detector limit. 0 = off, 1 = on.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);

	g_cvLogDate.AddChangeHook(OnLogDateChanged);
	g_cvBan.AddChangeHook(OnBanChanged);
	g_cvBhop.AddChangeHook(OnBhopChanged);
	g_cvEnabled.AddChangeHook(OnGuardEnableChanged);
	g_cvBacktrackTolerance.AddChangeHook(OnBacktrackToleranceChanged);
	g_cvMacro.AddChangeHook(OnMacroChanged);
	g_cvSvCheats = FindConVar("sv_cheats");
	if (g_cvSvCheats != null)
		g_cvSvCheats.AddChangeHook(OnSvCheatsChanged);

	RegServerCmd("sm_guard", l4d2_guard_command, "Lists L4D2 Guard commands and configures ban lengths and Bhop settings.", 0);

	l4d2_guard_debug_setup();

	if (FileExists("cfg/l4d2_guard.cfg"))
		AutoExecConfig(false, "l4d2_guard", "");
	else
		AutoExecConfig(true, "l4d2_guard");
}

public void OnConfigsExecuted()
{
	static bool firstLoad = true;

	l4d2_guard_bhop_set_preset();

	// Config has now run, so a persisted 0 also silences the first load.
	if (firstLoad && g_cvStartupPrint.BoolValue) {
		PrintToServer("[L4D2 Guard %s] Successfully loaded!", PLUGIN_VERSION);
		l4d2_guard_print_status();
		print_current_bhop_settings();
	}
	firstLoad = false;

	if (g_cvLog.BoolValue)
		l4d2_guard_log_first_time_setup();
}

public Action l4d2_guard_command(int args)
{
	char subcommand[16];
	if (args > 0)
		GetCmdArg(1, subcommand, sizeof(subcommand));

	if (StrEqual(subcommand, "banlen", false))
		return l4d2_guard_set_ban_length(args);
	if (StrEqual(subcommand, "bhop", false))
		return l4d2_guard_bhop_set(args);

	if (args == 1 && StrEqual(subcommand, "status", false))
		l4d2_guard_print_status();
	else if (args == 1 && StrEqual(subcommand, "datefmt", false))
		l4d2_guard_print_date_formats();
	else {
		PrintToServer("L4D2 Guard server commands");
		PrintToServer("  sm_guard status");
		PrintToServer("  sm_guard banlen <cheat> <minutes>");
		PrintToServer("  sm_guard bhop <type> <value>");
		PrintToServer("  sm_guard datefmt");
	}
	return Plugin_Handled;
}

static Action l4d2_guard_bhop_set(int args)
{
	char buffer[16];
	float fl = 0.0;
	int value = 0;
	int index = 0;

	if (intabs(g_cvBhop.IntValue) != BHOP_MODE_CUSTOM) {
		PrintToServer("Error: Must be in custom mode, set 'l4d2_guard_bhop' to %d.",
			BHOP_MODE_CUSTOM);
		return Plugin_Handled;
	}
	else if (args != 3) {
		PrintToServer("Use sm_guard bhop <type> <value>.");
		PrintToServer("Examples:");
		PrintToServer("\tsm_guard bhop min 7");
		PrintToServer("\tsm_guard bhop ticks -1");
		PrintToServer("\tsm_guard bhop max 15");
		PrintToServer("\tsm_guard bhop air 0.3");
		PrintToServer("\tsm_guard bhop total 4");
		PrintToServer("\nType list:");
		PrintToServer("\tmin   - Minimum consecutive perfect bhops to trigger a detection.");
		PrintToServer("\tticks - Jump tick buffer before min is ignored.");
		PrintToServer("\tmax   - Maximum consecutive perfect bhops to trigger an instant ban.");
		PrintToServer("\tair   - Minimum air-time between bhops in seconds.");
		PrintToServer("\ttotal - How many detections before banning.");
		PrintToServer("\n");
		print_current_bhop_settings();

		return Plugin_Handled;
	}

	GetCmdArg(3, buffer, sizeof(buffer));
	if (!buffer[0] || StringToFloatEx(buffer, fl) != strlen(buffer)) {
		PrintToServer("Bhop value must be numeric.");
		return Plugin_Handled;
	}
	GetCmdArg(2, buffer, sizeof(buffer));

	/* Working with strings is always the least fun part ): */
	if (StrEqual(buffer, "min", false)
		|| StrEqual(buffer, "minimal", false)
		|| StrEqual(buffer, "minimum", false)) {
		index = BHOP_INDEX_MIN;
	}
	else if (StrEqual(buffer, "jump", false)
		|| StrEqual(buffer, "jumps", false)
		|| StrEqual(buffer, "tick", false)
		|| StrEqual(buffer, "ticks", false)
		|| StrEqual(buffer, "buf", false)
		|| StrEqual(buffer, "buff", false)
		|| StrEqual(buffer, "buffer", false)
		|| StrEqual(buffer, "jump_tick", false)
		|| StrEqual(buffer, "jump_ticks", false)
		|| StrEqual(buffer, "jumptick", false)
		|| StrEqual(buffer, "jumpticks", false)) {
		index = BHOP_INDEX_JUMP;
	}
	else if (StrEqual(buffer, "max", false)
		|| StrEqual(buffer, "maximal", false)
		|| StrEqual(buffer, "maximum", false)) {
		index = BHOP_INDEX_MAX;
	}
	else if (StrEqual(buffer, "air", false)
		|| StrEqual(buffer, "air-time", false)
		|| StrEqual(buffer, "airtime", false)) {
		index = BHOP_INDEX_AIR;
	}
	else if (StrEqual(buffer, "tot", false)
		|| StrEqual(buffer, "total", false)
		|| StrEqual(buffer, "all", false)
		|| StrEqual(buffer, "detection", false)
		|| StrEqual(buffer, "detections", false)) {
		index = BHOP_INDEX_TOTAL;
	}
	else {
		PrintToServer("Error: Unknown type \"%s\"", buffer);
		return Plugin_Handled;
	}

	if (index == BHOP_INDEX_AIR) {
		if (fl > 1.0)
			fl = 1.0;
		value = RoundToCeil(tick_rate * fl);
	}
	else {
		value = RoundToNearest(fl);
	}

	if (value < bhop_settings_min[index]) {
		/* Total setting CANNOT be set to be
		 * lower than the min, no matter what! */
		if (index == BHOP_INDEX_TOTAL) {
			value = bhop_settings_min[index];
		}
		else if (value != 0) {
			PrintToServer("Warning: Minimum value is %d, use '0' to disable feature.",
				bhop_settings_min[index]);
			value = bhop_settings_min[index];
		}
	}

	if (index == BHOP_INDEX_AIR)
		PrintToServer("[L4D2 Guard] Changed Bhop setting \"%s\" to %d ticks.",
			buffer, value);
	else
		PrintToServer("[L4D2 Guard] Changed Bhop setting \"%s\" to %d.",
			buffer, value);

	bhop_settings[index] = value;
	print_current_bhop_settings();

	/* Both being 0 means we won't detect anything, lol.
	 * So let's warn the admin :) */
	if (!bhop_settings[BHOP_INDEX_MIN] && !bhop_settings[BHOP_INDEX_MAX])
		PrintToServer("Warning: Min and Max are set to 0, bhop detection is now disabled!");

	return Plugin_Handled;
}

static void print_current_bhop_settings()
{
	/* Yeah, a little messy... */
	PrintToServer("Current Bhop values:");
	PrintToServer("    Type  : Min possible : Current");
	PrintToServer("    Min   : %2d           : %d", bhop_settings_min[BHOP_INDEX_MIN], bhop_settings[BHOP_INDEX_MIN]);
	if (bhop_settings[BHOP_INDEX_JUMP] == -1)
		PrintToServer("    Ticks : %2d           : %d", bhop_settings_min[BHOP_INDEX_JUMP], bhop_settings[BHOP_INDEX_JUMP]);
	else
		PrintToServer("    Ticks : %2d           : %d (+%d = %d total)", bhop_settings_min[BHOP_INDEX_JUMP], bhop_settings[BHOP_INDEX_JUMP], bhop_settings[BHOP_INDEX_MIN], bhop_settings[BHOP_INDEX_JUMP] + bhop_settings[BHOP_INDEX_MIN]);
	PrintToServer("    Max   : %2d           : %d", bhop_settings_min[BHOP_INDEX_MAX], bhop_settings[BHOP_INDEX_MAX]);
	PrintToServer("    Air   : %2d           : %d", bhop_settings_min[BHOP_INDEX_AIR], bhop_settings[BHOP_INDEX_AIR]);
	PrintToServer("    Total : %2d           : %d", bhop_settings_min[BHOP_INDEX_TOTAL], bhop_settings[BHOP_INDEX_TOTAL]);
}

static void l4d2_guard_print_status()
{
	PrintToServer("====[L4D2 Guard %s - Ban Status]====", PLUGIN_VERSION);
	PrintToServer("BanSystem: %s", g_Runtime.hasBanSystemAccess ? "Loaded" : "Absent");
	PrintToServer("Material Admin: %s", g_Runtime.hasMaterialAdmin ? "Loaded" : "Absent");
	PrintToServer("SourceBans++: %s", g_Runtime.hasSourceBansPP ? "Loaded" : "Absent");
	PrintToServer("SourceBans: %s", g_Runtime.hasSourceBans ? "Loaded" : "Absent");
	PrintToServer("BaseBans: %s", bBaseBansRunning() ? "Running" : "Inactive");

	PrintToServer("SourceIRC:");
	PrintToServer("\tLoaded: %s", g_Runtime.hasSourceIRC ? "Yes" : "No");
	PrintToServer("\tConVar: l4d2_guard_sourceirc = %d", g_cvSourceIrc.IntValue);
	if (g_cvSourceIrc.BoolValue && g_Runtime.hasSourceIRC)
		IRC_MsgFlaggedChannels("l4d2_guard", "[L4D2 Guard] is active and logging to SourceIRC!");

	if (!g_cvBan.BoolValue)
		PrintToServer("Automatic bans are disabled.");

	switch (eSelectBanProvider()) {
		case Ban_None: PrintToServer("No supported ban provider is loaded.");
		case Ban_Conflict: PrintToServer("Ban provider conflict. Load exactly one provider.");
		case Ban_AccessUnavailable: PrintToServer("BanSystem is loaded but its Guard ban API is unavailable.");
		case Ban_Access: PrintToServer("Ban provider is BanSystem.");
		case Ban_MaterialAdmin: PrintToServer("Ban provider is Material Admin.");
		case Ban_SourceBansPP: PrintToServer("Ban provider is SourceBans++.");
		case Ban_SourceBans: PrintToServer("Ban provider is SourceBans.");
		case Ban_BaseBans: PrintToServer("Ban provider is BaseBans.");
	}
}

static Action l4d2_guard_set_ban_length(int args)
{
	char feature[32], length[32];
	int index = -1;
	int time;

	if (args != 3) {
		PrintToServer("Use sm_guard banlen <cheat> <minutes>.");
		PrintToServer("For example, sm_guard banlen bhop 15.");
		PrintToServer("Supported detections are chatclear, convar, bhop, aimbot, aimlock, macro and name.");
		PrintToServer("Use -1 to inherit l4d2_guard_ban_length. Macro bans are limited to 15 to 60 minutes.");

		return Plugin_Handled;
	}

	GetCmdArg(2, feature, sizeof(feature));

	if (StrEqual(feature, "chat", false) || StrEqual(feature, "chatclear", false)) {
		index = CHEAT_CHATCLEAR;
	}
	else if (StrEqual(feature, "convar", false) || StrEqual(feature, "cvar", false)) {
		index = CHEAT_CONVAR;
	}
	else if (StrEqual(feature, "bhop", false) || StrEqual(feature, "bunnyhop", false)) {
		index = CHEAT_BHOP;
	}
	else if (StrEqual(feature, "aimbot", false) || StrEqual(feature, "aim", false)) {
		index = CHEAT_AIMBOT;
	}
	else if (StrEqual(feature, "aimlock", false) || StrEqual(feature, "lock", false)) {
		index = CHEAT_AIMLOCK;
	}
	else if (StrEqual(feature, "macro", false)) {
		index = CHEAT_MACRO;
	}
	else if (StrEqual(feature, "name", false) || StrEqual(feature, "filter", false)) {
		index = CHEAT_NEWLINE_NAME;
	}
	else {
		PrintToServer("Error: Unknown cheat feature \"%s\"", feature);
		return Plugin_Handled;
	}

	GetCmdArg(3, length, sizeof(length));
	if (!length[0] || StringToIntEx(length, time, 10) != strlen(length)) {
		PrintToServer("Ban length must be an integer.");
		return Plugin_Handled;
	}

	/* Macro exception. */
	if (index == CHEAT_MACRO) {
		if (time > 60)
			time = 60;
		else if (time < 15)
			time = 15;
	}
	else if (time < -1)
		time = -1;

	ban_length_overwrite[index] = time;

	if (time == -1)
		PrintToServer("[L4D2 Guard] %s now inherits l4d2_guard_ban_length.", feature);
	else
		PrintToServer("[L4D2 Guard] Ban length for %s set to %d minutes.", feature, time);

	return Plugin_Handled;
}

static void l4d2_guard_print_date_formats()
{
	PrintToServer("=======[L4D2 Guard Date Formatting]=======");
	PrintToServer("Manual formatting:");
	PrintToServer("\t{raw} = Skips the special formatting listed here");
	PrintToServer("\t        and lets you insert your own formatting");
	PrintToServer("\t        (see: http://www.cplusplus.com/reference/ctime/strftime/).");
	PrintToServer("Example:\n\t{raw}%%Y/%%m/%%d %%H:%%M:%%S");
	PrintToServer("Dates:");
	PrintToServer("\t{year}    = Numerical year  (2020).");
	PrintToServer("\t{month}   = Numerical month   (12).");
	PrintToServer("\t{day}     = Numerical day     (28).");
	PrintToServer("Time:");
	PrintToServer("\t{hour}    = 24 hour format.");
	PrintToServer("\t{hours}   = 24 hour format.");
	PrintToServer("\t{24hour}  = 24 hour format.");
	PrintToServer("\t{24hours} = 24 hour format.");
	PrintToServer("\t{12hour}  = 12 hour format.");
	PrintToServer("\t{12hours} = 12 hour format.");
	PrintToServer("\t{pm}      = Insert AM/PM.");
	PrintToServer("\t{am}      = Insert AM/PM.");
	PrintToServer("\t{minute}  = Minute.");
	PrintToServer("\t{minutes} = Minute.");
	PrintToServer("\t{second}  = Second.");
	PrintToServer("\t{seconds} = Second.");
	PrintToServer("Using flags example: {year}/{month}/{day} {hour}:{minute}:{second}");
}

public void OnLogDateChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	l4d2_guard_setup_date_format(newValue);

	char preview[512];
	FormatTime(preview, sizeof(preview), dateformat, GetTime());
	PrintToServer("Date Format Preview: %s", preview);
}

public void OnBanChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (!convar.BoolValue)
		PrintToServer("[L4D2 Guard %s] WARNING: 'l4d2_guard_ban' has been set to 0, banning of cheaters has been disabled.", PLUGIN_VERSION);
}

public void OnGuardEnableChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (!convar.BoolValue)
		bhop_finish_all_streaks("guard_disabled");
}

public void OnBhopChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (!convar.IntValue)
		bhop_finish_all_streaks("bhop_disabled");
	l4d2_guard_bhop_set_preset();
}

public void OnBacktrackToleranceChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (convar.IntValue > 2)
		PrintToServer("[L4D2 Guard %s] WARNING: It is not recommended to set backtrack tolerance above 2, only do this if you understand what this means.", PLUGIN_VERSION);
}

public void OnMacroChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (convar.IntValue > 0)
		PrintToServer("[L4D2 Guard %s] WARNING: It's recommended to use log-only method for now.", PLUGIN_VERSION);

	for (int client = 1; client <= MaxClients; client++)
		l4d2_guard_macro_reset_client(client);
}


public void OnSvCheatsChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	/* Delay convar checks after sv_cheats changes. */
	time_sv_cheats = GetTime() + QUERY_TIMEOUT;
}

static int bclamp(int n, int idx)
{
	return ((n < bhop_settings_min[idx]) ? bhop_settings_min[idx] : n);
}

static void l4d2_guard_bhop_set_preset()
{
	int mode = intabs(g_cvBhop.IntValue);

	switch (mode) {
	/* Backwards compatibility, mode 1 & 2 don't exist anymore.
	 * If a config is already set to use these, change mode to medium. */
	case BHOP_MODE_RESERVED_1, BHOP_MODE_RESERVED_2: {
		PrintToServer("[L4D2 Guard] Warning: Bhop mode 1 & 2 has been disabled, setting Bhop mode to %d (Medium).",
			BHOP_MODE_MEDIUM);
		g_cvBhop.SetInt(BHOP_MODE_MEDIUM, false, false);
	}
	case BHOP_MODE_LOW, BHOP_MODE_CUSTOM: {
		/* Can't do switch fall-through in SourcePawn.
		 * Makes me miss C :( */
		if (mode == BHOP_MODE_CUSTOM) {
			PrintToServer("[L4D2 Guard] WARNING: DO NOT USE CUSTOM BHOP MODE UNLESS YOU KNOW WHAT YOU ARE DOING!");
			PrintToServer("[L4D2 Guard] ВНИМАНИЕ: НЕ ИСПОЛЬЗУЙТЕ ПОЛЬЗОВАТЕЛЬСКИЙ РЕЖИМ BHOP, ЕСЛИ ВЫ НЕ ЗНАЕТЕ, ЧТО ВЫ ДЕЛАЕТЕ!");
		}

		/* Most of these clamps aren't necessary,
		 * but in-case I change the presets in the future,
		 * these are nice :) */
		bhop_settings[BHOP_INDEX_MIN] = bclamp(10, BHOP_INDEX_MIN);
		bhop_settings[BHOP_INDEX_JUMP] = 5;
		bhop_settings[BHOP_INDEX_MAX] = bclamp(25, BHOP_INDEX_MAX);
		bhop_settings[BHOP_INDEX_AIR] = RoundToCeil(tick_rate * 0.3);
		bhop_settings[BHOP_INDEX_TOTAL] = bclamp(5, BHOP_INDEX_TOTAL);
	}
	case BHOP_MODE_MEDIUM: {
		bhop_settings[BHOP_INDEX_MIN] = bclamp(7, BHOP_INDEX_MIN);
		bhop_settings[BHOP_INDEX_JUMP] = -1;
		bhop_settings[BHOP_INDEX_MAX] = bclamp(20, BHOP_INDEX_MAX);
		bhop_settings[BHOP_INDEX_AIR] = RoundToCeil(tick_rate * 0.3);
		bhop_settings[BHOP_INDEX_TOTAL] = bclamp(3, BHOP_INDEX_TOTAL);
	}
	case BHOP_MODE_HIGH: {
		bhop_settings[BHOP_INDEX_MIN] = bclamp(5, BHOP_INDEX_MIN);
		bhop_settings[BHOP_INDEX_JUMP] = 8; /* 5 for SMAC bypass, and 3 as buffer. */
		bhop_settings[BHOP_INDEX_MAX] = bclamp(20, BHOP_INDEX_MAX);
		bhop_settings[BHOP_INDEX_AIR] = RoundToCeil(tick_rate * 0.3);
		bhop_settings[BHOP_INDEX_TOTAL] = bclamp(1, BHOP_INDEX_TOTAL);
	}
	}
}

static void l4d2_guard_setup_date_format(const char []format)
{
	strcopy(dateformat, sizeof(dateformat), format);

	if (ReplaceString(dateformat, sizeof(dateformat), "{raw}", "", false))
		return;

	ReplaceString(dateformat, sizeof(dateformat), "%%", "%%%%", false);

	ReplaceString(dateformat, sizeof(dateformat), "{year}", "%Y", false);
	ReplaceString(dateformat, sizeof(dateformat), "{month}", "%m", false);
	ReplaceString(dateformat, sizeof(dateformat), "{day}", "%d", false);

	ReplaceString(dateformat, sizeof(dateformat), "{hour}", "%H", false);
	ReplaceString(dateformat, sizeof(dateformat), "{hours}", "%H", false);
	ReplaceString(dateformat, sizeof(dateformat), "{24hour}", "%H", false);
	ReplaceString(dateformat, sizeof(dateformat), "{24hours}", "%H", false);
	ReplaceString(dateformat, sizeof(dateformat), "{12hour}", "%I", false);
	ReplaceString(dateformat, sizeof(dateformat), "{12hours}", "%I", false);
	ReplaceString(dateformat, sizeof(dateformat), "{pm}", "%p", false);
	ReplaceString(dateformat, sizeof(dateformat), "{am}", "%p", false);

	ReplaceString(dateformat, sizeof(dateformat), "{minute}", "%M", false);
	ReplaceString(dateformat, sizeof(dateformat), "{minutes}", "%M", false);
	ReplaceString(dateformat, sizeof(dateformat), "{second}", "%S", false);
	ReplaceString(dateformat, sizeof(dateformat), "{seconds}", "%S", false);
}
