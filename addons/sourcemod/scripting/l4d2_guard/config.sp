void l4d2_guard_config_setup()
{
	g_cvStartupPrint = CreateConVar("l4d2_guard_startup_print", "0",
		"Print automatic startup banner and ban status. 0 = silent, 1 = print.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);

	g_cvEnabled = CreateConVar("l4d2_guard_enable", "1",
		"Enable L4D2 Guard.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvWelcome = CreateConVar("l4d2_guard_welcome", "0",
		"Welcome connecting players saying that the server is protected.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvSourceIrc = CreateConVar("l4d2_guard_sourceirc", "1",
		"Enable reflecting log messages to SourceIRC channels flagged with 'l4d2_guard', if SourceIRC is available.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvLog = CreateConVar("l4d2_guard_log", "1",
		"Enable cheat logging.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvLogExtra = CreateConVar("l4d2_guard_log_extra", "1",
		"0 = Disabled.\n1 = Log extra information on player banned.\n2 = Log extra information on everything.",
		FCVAR_PROTECTED, true, 0.0, true, 2.0);
	g_cvLogMisc = CreateConVar("l4d2_guard_log_misc", "0",
		"Log when players are kicked for misc features, like interp exploits, too high ping and on convar response failure.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvLogDate = CreateConVar("l4d2_guard_log_date", "{year}/{month}/{day} {hour}:{minute}:{second}",
		"Which date & time format to use when logging. Run \"sm_guard datefmt\" for available options.",
		FCVAR_PROTECTED, false, 0.0, false, 0.0);
	g_cvBan = CreateConVar("l4d2_guard_ban", "1",
		"Enable banning of cheaters, set to 0 if you want to test L4D2 Guard before fully trusting it with bans.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvBanLength = CreateConVar("l4d2_guard_ban_length", "0",
		"How long bans should last in minutes (0 = forever).",
		FCVAR_PROTECTED, true, 0.0, false, 0.0);
	g_cvBanLanguage = CreateConVar("l4d2_guard_ban_language", "1",
		"Ban reason language.\n0 = Use server's language.\n1 = Use the language of the cheater.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvCheatWarning = CreateConVar("l4d2_guard_cheat_warning", "1",
		"Alert admins in chat about potential cheaters.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvAnglesPatch = CreateConVar("l4d2_guard_angles_patch", "1",
		"Clamp vertical look angles and clear view roll.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvChatClear = CreateConVar("l4d2_guard_chatclear", "1",
		"Detect Chat-Clear.\n-1 = Log only.\n0 = Disabled.\n1 = Enabled.",
		FCVAR_PROTECTED, true, -1.0, true, 1.0);
	g_cvDetectConVar = CreateConVar("l4d2_guard_convar", "1",
		"Detect basic invalid ConVars.\n-1 = Log only.\n0 = Disabled.\n1 = Enabled.",
		FCVAR_PROTECTED, true, -1.0, true, 1.0);
	g_cvBhop = CreateConVar("l4d2_guard_bhop", "5",
		"Bhop detection mode (Negative values = log-only).\n0 = Disabled.\n1&2 = Reserved (Invalid).\n3 = Custom (configurable with sm_guard bhop).\n4 = Low.\n5 = Medium.\n6 = High.",
		FCVAR_PROTECTED, true, -6.0, true, 6.0);
	g_cvCommonInfectedFlags = CreateConVar("l4d2_guard_common_infected_flags", "3",
		"Common infected targets: 0 = disabled, 1 = Aimbot, 2 = Aimlock, 3 = both.",
		FCVAR_PROTECTED, true, 0.0, true, 3.0);
	g_cvAimbot = CreateConVar("l4d2_guard_aimbot", "5",
		"Detect basic Aimbots.\n0 = Disabled.\n1 = Log only.\n5 or more = ban on n'th detection (Minimum possible is 5)",
		FCVAR_PROTECTED, true, 0.0, false, 0.0);
	g_cvAimbotAutoshoot = CreateConVar("l4d2_guard_aimbot_autoshoot", "1",
		"Detect Autoshoot.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvAimlock = CreateConVar("l4d2_guard_aimlock", "10",
		"Detect Aimlock.\n0 = Disabled.\n1 = Log only.\n5 or more = ban on n'th detection (Minimum possible is 5).",
		FCVAR_PROTECTED, true, 0.0, false, 0.0);
	g_cvAimlockLight = CreateConVar("l4d2_guard_aimlock_light", "1",
		"Only process at most 5 suspicious players for aimlock.\nDO NOT DISABLE THIS UNLESS YOUR SERVER CAN HANDLE IT!",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvBacktrackPatch = CreateConVar("l4d2_guard_backtrack_patch", "0",
		"Patch Backtrack.\n0 = Disabled (Recommended setting for SMAC compatibility).\n1 = Enabled.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvBacktrackTolerance = CreateConVar("l4d2_guard_backtrack_tolerance", "0",
		"How tolerant the backtrack patch will be of tickcount changes.\n0 = No tolerance (recommended).\n1+ = n ticks tolerant.",
		FCVAR_PROTECTED, true, 0.0, true, 3.0);
	g_cvMaxPing = CreateConVar("l4d2_guard_max_ping", "0",
		"Ban players with too high of a ping for 3 minutes.\nThis is meant to deal with fakelatency, the ban length is just to prevent instant reconnects.\n0 = no ping limit, minimum possible is 100.",
		FCVAR_PROTECTED, true, 0.0, true, 1000.0);
	g_cvMaxPingSpectator = CreateConVar("l4d2_guard_max_ping_spec", "0",
		"Move players with a high ping to spectator and warn them after this many seconds (Minimum possible is 30).",
		FCVAR_PROTECTED, true, 0.0, true, 90.0);
	g_cvMaxLerp = CreateConVar("l4d2_guard_max_lerp", "105",
		"Kicks players attempting to exploit interpolation, any interp higher than this value = kick.\nMinimum value possible = 105 (Default interp in games = 100).\n0 or less than 105 = Disabled.",
		FCVAR_PROTECTED, true, 0.0, true, 510.0); /* 500 is max possible. */
	g_cvMacro = CreateConVar("l4d2_guard_macro", "0",
		"Detect macros.\n-1 = Log only.\n0 = Disabled.\n1 = Enabled.\n2 = Enabled, but no logging.",
		FCVAR_PROTECTED, true, -1.0, true, 2.0);
	g_cvMacroWarning = CreateConVar("l4d2_guard_macro_warning", "1",
		"Warning mode for Macro detection:\n0 = No warning.\n1 = Warn player using macro.\n2 = Warn admins on server.\n3 = Warn everyone.",
		FCVAR_PROTECTED, true, 0.0, true, 3.0);
	g_cvMacroMethod = CreateConVar("l4d2_guard_macro_method", "0",
		"What to do with players detected of using macros:\n0 = Kick.\n1 = Ban.",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvMacroMode = CreateConVar("l4d2_guard_macro_mode", "0",
		"What types of macros to detect:\n0 = All.\n1 = Auto-Jump.\n2 = Auto-Shoot.",
		FCVAR_PROTECTED, true, 0.0, true, 3.0);
	g_cvFilterName = CreateConVar("l4d2_guard_filter_name", "2",
		"Filter invalid names (kicks players with invalid names).\n-1 = Log-Only.\n0 = Disabled.\n1 = Enabled, kick only.\n2 = Ban cheaters with newlines in names.",
		FCVAR_PROTECTED, true, -1.0, true, 2.0);
	g_cvFilterChat = CreateConVar("l4d2_guard_filter_chat", "1",
		"Filter invalid characters in chat (block chat messages).",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvLossFix = CreateConVar("l4d2_guard_loss_fix", "1",
		"Ignore some cheat detections for players who have too much packet loss (bad connection to the server).",
		FCVAR_PROTECTED, true, 0.0, true, 1.0);
	g_cvDatabase = CreateConVar("l4d2_guard_database", "",
		"Database to log detections to.\nempty = don't log to database\ndatabase name = log to this database (MySQL & SQLite supported)\nRequires plugin reload or map change to apply.",
		FCVAR_PROTECTED);

	g_cvLogDate.AddChangeHook(OnLogDateChanged);
	g_cvBan.AddChangeHook(OnBanChanged);
	g_cvBhop.AddChangeHook(OnBhopChanged);
	g_cvBacktrackTolerance.AddChangeHook(OnBacktrackToleranceChanged);
	g_cvMacro.AddChangeHook(OnMacroChanged);
	g_cvDatabase.AddChangeHook(OnDatabaseChanged);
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
	static bool run_status_ban = true;

	// Config has now run, so a persisted 0 also silences the first load.
	if (run_status_ban && g_cvStartupPrint.BoolValue) {
		PrintToServer("[L4D2 Guard %s] Successfully loaded!", PLUGIN_VERSION);
		l4d2_guard_print_status();
	}

	/* We need to call this here, in case of a plugin reload. */
	l4d2_guard_bhop_set_preset();

	run_status_ban = false;

	Database_OnConfigExecuted();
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

public void OnBhopChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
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

public void OnDatabaseChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (strcmp(oldValue, newValue) != 0)
		PrintToServer("[L4D2 Guard %s] NOTICE: Database setting changes require plugin reload or map change to take effect.", PLUGIN_VERSION);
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

	print_current_bhop_settings();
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
