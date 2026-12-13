#define CMD_LENGTH   330

/* Indices into detector-specific settings. Public detection IDs are in l4d2_guard.inc. */
#define CHEAT_CHATCLEAR      1
#define CHEAT_CONVAR         2
#define CHEAT_BHOP           4
#define CHEAT_AIMBOT         5
#define CHEAT_AIMLOCK        6
#define CHEAT_MACRO          9
#define CHEAT_NEWLINE_NAME  10
#define CHEAT_MAX           11

#define BHOP_INDEX_MIN     0
#define BHOP_INDEX_JUMP    1
#define BHOP_INDEX_MAX     2
#define BHOP_INDEX_TOTAL   3
#define BHOP_INDEX_AIR     4
#define BHOP_MAX           5

#define BHOP_MODE_DISABLED     0
#define BHOP_MODE_RESERVED_1   1
#define BHOP_MODE_RESERVED_2   2
#define BHOP_MODE_CUSTOM       3
#define BHOP_MODE_LOW          4
#define BHOP_MODE_MEDIUM       5
#define BHOP_MODE_HIGH         6

#define MACRO_LOG_LENGTH   200

#define MACRO_AUTOJUMP    0
#define MACRO_AUTOSHOOT   1
#define MACRO_ARRAY       2


#define QUERY_MAX_FAILURES   24
#define QUERY_TIMEOUT        30
#define QUERY_TIMER          5.0

#define AIMLOCK_BAN_MIN   5

#define AIMBOT_BAN_MIN           5
#define AIMBOT_MAX_TOTAL_DELTA   (180.0 * 2.5)
#define AIMBOT_FLAG_REPEAT       L4D2_GUARD_SIGNAL_REPEAT
#define AIMBOT_FLAG_AUTOSHOOT    L4D2_GUARD_SIGNAL_AUTOSHOOT
#define AIMBOT_FLAG_SNAP         L4D2_GUARD_SIGNAL_SNAP
#define AIMBOT_FLAG_SNAP2        L4D2_GUARD_SIGNAL_SNAP2

#define STRFLAG_NEWLINE          (1 << 0) /* Carriage return or Newline. */
#define STRFLAG_WIDE_CHAR_SPAM   (1 << 1) /* Lots of wide character spam. */

#define AUDIT_BAN 0
#define AUDIT_KICK -1
#define AUDIT_LOG_ONLY -2

#define PLUGIN_NAME      "L4D2 Guard"
#define PLUGIN_AUTHOR    "J_Tanzanite, lechuga"
#define PLUGIN_DESC      "Anti-cheat detection and prevention for Left 4 Dead 2."
#define PLUGIN_VERSION   "1.8.8"
#define PLUGIN_URL       "https://github.com/AoC-Gamers/L4D2-Guard"

/* ConVars. */
ConVar g_cvStartupPrint;
ConVar g_cvEnabled;
ConVar g_cvWelcome;
ConVar g_cvSourceIrc;
ConVar g_cvLog;
ConVar g_cvLogFormat;
ConVar g_cvLogExtra;
ConVar g_cvLogMisc;
ConVar g_cvLogDate;
ConVar g_cvBan;
ConVar g_cvBanLength;
ConVar g_cvCheatWarning;
ConVar g_cvAnglesPatch;
ConVar g_cvChatClear;
ConVar g_cvDetectConVar;
ConVar g_cvBhop;
enum
{
	Common_Aimbot = 1,
	Common_Aimlock = 2
}

ConVar g_cvCommonInfectedFlags;
ConVar g_cvAimbot;
ConVar g_cvAimbotAutoshoot;
ConVar g_cvAimlock;
ConVar g_cvAimlockLight;
ConVar g_cvBacktrackPatch;
ConVar g_cvBacktrackTolerance;
ConVar g_cvMaxLerp;
ConVar g_cvMacro;
ConVar g_cvMacroWarning;
ConVar g_cvMacroMethod;
ConVar g_cvMacroMode;
ConVar g_cvFilterName;
ConVar g_cvFilterChat;
ConVar g_cvLossFix;
ConVar g_cvSvCheats;
int time_sv_cheats = 0;

/* Banlength overwrite. */
int ban_length_overwrite[CHEAT_MAX];

/* Database. */

/* Misc. */
int tick_rate;
enum AutoJumpResult {
	AutoJump_Unchecked,
	AutoJump_Checked,
	AutoJump_Detected
};

int macro_max;
int bhop_settings[BHOP_MAX];
int bhop_settings_min[BHOP_MAX];

char line_buffer[2048];
char dateformat[512] = "%Y/%m/%d %H:%M:%S";
char log_file[PLATFORM_MAX_PATH];

/* Aimbot/Aimlock demo tracking state. */
int aim_suspicion_accountid[MAXPLAYERS + 1];
bool aim_map_transition_pending;
ArrayList aim_transition_carry_accounts;
Handle aim_map_carry_cleanup_timer = INVALID_HANDLE;
enum struct AimLegacyDetection
{
	int token;
	int userid;
	int cheat;
	int expiresAt;
}
ArrayList aim_legacy_detections;
int aim_legacy_detection_token;

enum struct AimSuspicionRecord
{
	int accountId;
	int cheat;
	int detections;
	int generation;
	int nextDetectionId;
	bool tracking;
}

ArrayList aim_suspicion_records;
int aim_suspicion_next_generation;

enum struct PluginRuntimeState
{
	bool lateLoad;
	bool hasSourceBans;
	bool hasSourceBansPP;
	bool hasMaterialAdmin;
	bool hasSourceIRC;
	bool hasSourceTVManager;
	bool hasBanSystemAccess;
}

PluginRuntimeState g_Runtime;

enum BanProvider
{
	Ban_None,
	Ban_Conflict,
	Ban_AccessUnavailable,
	Ban_Access,
	Ban_MaterialAdmin,
	Ban_SourceBansPP,
	Ban_SourceBans,
	Ban_BaseBans
}

/* Logging.
 * Todo: Might wanna move a lot of this variables to
 * their own files if they are only used there.
 * Just so the code gets a lot cleaner. */
int playerinfo_index[MAXPLAYERS + 1];
int playerinfo_buttons[MAXPLAYERS + 1][CMD_LENGTH];
int playerinfo_aimlock_sus[MAXPLAYERS + 1];
int playerinfo_aimlock[MAXPLAYERS + 1];
float playerinfo_time_teleported[MAXPLAYERS + 1];
float playerinfo_time_aimlock[MAXPLAYERS + 1];
float playerinfo_time_process_aimlock[MAXPLAYERS + 1];
float playerinfo_angles[MAXPLAYERS + 1][CMD_LENGTH][3];
float playerinfo_time_usercmd[MAXPLAYERS + 1][CMD_LENGTH];
float playerinfo_time_forward[MAXPLAYERS + 1][CHEAT_MAX];
bool playerinfo_banned_flags[MAXPLAYERS + 1][CHEAT_MAX];


