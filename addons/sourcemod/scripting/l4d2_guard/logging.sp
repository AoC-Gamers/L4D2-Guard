enum DebugFlag
{
	Debug_Lifecycle = 1 << 0,
	Debug_Aimbot    = 1 << 1,
	Debug_Aimlock   = 1 << 2,
	Debug_Bhop      = 1 << 3,
	Debug_Macro     = 1 << 4,
	Debug_Bans      = 1 << 5,
	Debug_Tracking  = 1 << 6,
	Debug_ConVar    = 1 << 7,
	Debug_Network   = 1 << 8,
	Debug_All      = Debug_Lifecycle | Debug_Aimbot | Debug_Aimlock | Debug_Bhop | Debug_Macro
	                  | Debug_Bans | Debug_Tracking | Debug_ConVar | Debug_Network
}

enum struct RuntimeLog
{
	ConVar mask;
	File file;
	bool errorLogged;

	void Close()
	{
		delete this.file;
	}

	void Fail(const char[] stage)
	{
		this.Close();
		if (!this.errorLogged) {
			this.errorLogged = true;
			LogError("[L4D2 Guard] [debug] event=log_unavailable stage=%s", stage);
		}
	}

	void Open()
	{
		char directory[PLATFORM_MAX_PATH];
		BuildPath(Path_SM, directory, sizeof(directory), "logs/l4d2_guard");
		if (!DirExists(directory) && !CreateDirectory(directory)) {
			this.Fail("directory");
			return;
		}

		char path[PLATFORM_MAX_PATH];
		BuildPath(Path_SM, path, sizeof(path), "logs/l4d2_guard/debug.log");
		this.file = OpenFile(path, "a");
		if (this.file == null)
			this.Fail("open");
	}

	bool bEnabled(DebugFlag flag)
	{
		return this.file != null && (this.mask.IntValue & view_as<int>(flag)) != 0;
	}

	void Write(const char[] category, const char[] message)
	{
		char timestamp[24];
		FormatTime(timestamp, sizeof(timestamp), "%Y-%m-%d %H:%M:%S");
		if (!WriteFileLine(this.file, "%s [%s] %s", timestamp, category, message) || !FlushFile(this.file))
			this.Fail("write");
	}
}

RuntimeLog g_Log;

/**
 * Writes a diagnostic for the selected category.
 *
 * @param flag          Bit that enables the category.
 * @param category      Category label in the log.
 * @param format        Message format.
 * @param ...           Format arguments.
 */
void LogDebug(DebugFlag flag, const char[] category, const char[] format, any...)
{
	if (!g_Log.bEnabled(flag))
		return;

	char message[384];
	VFormat(message, sizeof(message), format, 4);
	g_Log.Write(category, message);
}

void l4d2_guard_debug_setup()
{
	g_Log.mask = CreateConVar("l4d2_guard_debug_flags", "0",
		"Select debug log categories by adding their values. 0 = off, 1 = lifecycle, 2 = Aimbot, 4 = Aimlock, 8 = Bhop, 16 = macros, 32 = bans, 64 = tracking, 128 = ConVars, 256 = network, 511 = all.",
		FCVAR_PROTECTED, true, 0.0, true, float(Debug_All));
	g_Log.mask.AddChangeHook(OnDebugFlagsChanged);

	if (g_Log.mask.IntValue != 0)
		g_Log.Open();
}

public void OnDebugFlagsChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (convar.IntValue == 0) {
		g_Log.Close();
		return;
	}

	if (StringToInt(oldValue) == 0)
		g_Log.Open();

	LogDebug(Debug_Lifecycle, "lifecycle", "event=debug_flags_changed flags=%d", convar.IntValue);
}

char aim_target_names[][] = {"common", "special", "survivor", "other"};
int aimbot_evaluated[sizeof(aim_target_names)];
int aimbot_flagged[sizeof(aim_target_names)];

int aimlock_evaluated[sizeof(aim_target_names)];
int aimlock_flagged[sizeof(aim_target_names)];

void aim_finish_map_stats()
{
	char map[PLATFORM_MAX_PATH], timestamp[32];
	GetCurrentMap(map, sizeof(map));
	FormatTime(timestamp, sizeof(timestamp), "%Y/%m/%d %H:%M:%S");
	for (int i = 0; i < sizeof(aim_target_names); i++) {
		if (aimbot_evaluated[i] && g_cvLog.BoolValue) {
			FormatEx(line_buffer, sizeof(line_buffer),
				"%s [Aimbot] Map=%s Victim=%s Evaluated=%d Flagged=%d",
				timestamp, map, aim_target_names[i], aimbot_evaluated[i], aimbot_flagged[i]);
			KeyValues record = new_guard_log_record("map_summary");
			if (record != null) {
				record.SetString("detector", "aimbot");
				record.SetString("map", map);
				record.SetString("target", aim_target_names[i]);
				record.SetNum("evaluated", aimbot_evaluated[i]);
				record.SetNum("flagged", aimbot_flagged[i]);
			}
			l4d2_guard_log(true, record);
		}
		if (aimlock_evaluated[i] && g_cvLog.BoolValue) {
			FormatEx(line_buffer, sizeof(line_buffer),
				"%s [Aimlock] Map=%s Target=%s Evaluated=%d Flagged=%d",
				timestamp, map, aim_target_names[i], aimlock_evaluated[i], aimlock_flagged[i]);
			KeyValues record = new_guard_log_record("map_summary");
			if (record != null) {
				record.SetString("detector", "aimlock");
				record.SetString("map", map);
				record.SetString("target", aim_target_names[i]);
				record.SetNum("evaluated", aimlock_evaluated[i]);
				record.SetNum("flagged", aimlock_flagged[i]);
			}
			l4d2_guard_log(true, record);
		}
		aimlock_evaluated[i] = 0;
		aimlock_flagged[i] = 0;
		aimbot_evaluated[i] = 0;
		aimbot_flagged[i] = 0;
	}
}
