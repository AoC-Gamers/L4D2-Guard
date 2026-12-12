"""Run the real console dispatcher and setting handlers with modeled arguments."""
from pathlib import Path
import re
import unittest

from test_startup_print import function, run_harness


class GuardConsoleTests(unittest.TestCase):
    def test_dispatches_exact_arguments_and_reports_the_selected_provider(self):
        scripting = Path(__file__).resolve().parents[1] / "addons/sourcemod/scripting"
        modules = scripting / "l4d2_guard"
        entry = (scripting / "l4d2_guard.sp").read_text()
        source = (modules / "config.sp").read_text()
        stock = (modules / "stock.sp").read_text()
        globals_source = (modules / "globals.sp").read_text()
        providers = re.search(r"enum BanProvider\s*\{[^}]+\}", globals_source).group() + ";\n"
        self.assertIn('RegServerCmd("sm_guard", l4d2_guard_command,', source)
        self.assertEqual(source.count("RegServerCmd("), 1)
        callbacks = [
            function(entry, "OnAllPluginsLoaded"),
            function(entry, "l4d2_guard_set_library"),
            function(entry, "OnLibraryAdded"),
            function(entry, "OnLibraryRemoved"),
            function((modules / "recording.sp").read_text(), "guard_recording_tick", "int"),
            function(stock, "bCanRequestBanWithAccess", "bool"),
            function(stock, "bBaseBansRunning", "bool")
                .replace("delete plugins;", "CloseHandle(plugins);")
                .replace("StrEqual(path[basename]", "StrEqual(path + basename"),
            function(stock, "eSelectBanProvider", "BanProvider"),
            function(stock, "eCheckBanProvider", "BanProvider"),
            function(stock, "l4d2_guard_ban_client", "bool"),
            function(stock, "l4d2_guard_ban_and_audit"),
            function(source, "l4d2_guard_print_status"),
            function(source, "l4d2_guard_print_date_formats"),
            function(source, "l4d2_guard_bhop_set", "Action"),
            function(source, "l4d2_guard_set_ban_length", "Action"),
            function(source, "l4d2_guard_command", "Action"),
        ]
        compiled_callbacks = "\n".join(callbacks)
        compiled_callbacks = re.sub(r"const char\[\] (\w+)", r"const char* \1", compiled_callbacks)
        # SourcePawn switch cases end without an explicit break.
        compiled_callbacks = re.sub(r"(case Ban_\w+: PrintToServer\([^\n]+;)\n", r"\1 break;\n", compiled_callbacks)
        compiled_callbacks = re.sub(r"(case CHEAT_\w+: \{[^}]+\})\n", r"\1 break;\n", compiled_callbacks)
        compiled_callbacks = re.sub(r"(\n\t\t\})(?=\n\t\t(?:case Ban_|default:))", r"\1 break;", compiled_callbacks)
        compiled_callbacks = compiled_callbacks.replace("switch (provider)", "switch (static_cast<int>(provider))")
        code = providers + r'''
#include <cassert>
#include <cmath>
#include <cstdarg>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <set>
#include <strings.h>
#include <string>
#include <vector>

enum Action {Plugin_Handled};
enum DebugFlag {Debug_Lifecycle, Debug_Bans};
void LogDebug(DebugFlag, const char*, const char*, ...) {}
enum {CHEAT_CHATCLEAR, CHEAT_CONVAR, CHEAT_BHOP,
      CHEAT_AIMBOT, CHEAT_AIMLOCK, CHEAT_MACRO, CHEAT_NEWLINE_NAME};
enum {BHOP_INDEX_MIN, BHOP_INDEX_JUMP, BHOP_INDEX_MAX, BHOP_INDEX_AIR, BHOP_INDEX_TOTAL};
constexpr int BHOP_MODE_CUSTOM = 3;
const char* PLUGIN_VERSION = "test";
struct ToggleConVar {
    int IntValue = 0;
    const int& BoolValue = IntValue;
};
ToggleConVar g_cvBan, g_cvSourceIrc, g_cvChatClear, g_cvDetectConVar, g_cvMacro, g_cvFilterName;
struct IntConVar { int IntValue = 0; } g_cvBhop;
int ban_length_overwrite[8], bhop_settings[5], bhop_settings_min[5];
int tick_rate = 100;
struct {
    bool hasSourceBans, hasSourceBansPP, hasMaterialAdmin, hasSourceIRC, hasBanSystemAccess, hasSourceTVManager;
} g_Runtime;
std::set<std::string> libraries = {"materialadmin", "sourcebans++", "sourcebans", "bansystem_access"};
bool recording = false;
int recorderTick = 0;
bool SourceTV_IsRecording() { assert(g_Runtime.hasSourceTVManager); return recording; }
int SourceTV_GetRecordingTick() { assert(recording); return recorderTick; }
bool accessNative = true;
int ircMessages = 0;
std::vector<const char*> commandArgs;
std::string output;

constexpr int MA_BAN_STEAM = 1, Tracking_BanRequested = 3;
constexpr int AUDIT_BAN = 0, AUDIT_LOG_ONLY = -2;
BanProvider invokedProvider = Ban_None;
bool playerinfo_banned_flags[2][7];
int banForwards = 0, kicksScheduled = 0, loggedDisposition = 0;
bool providerAccepts = true;
int banMinutes = 1;
int get_ban_length(int) { return banMinutes; }
int GetClientUserId(int client) { return client + 10; }
int GetClientOfUserId(int userid) { return userid - 10; }
constexpr int MAX_NAME_LENGTH = 64;
void GetClientName(int, char* name, int size) { std::snprintf(name,size,"Alice\r\nBob"); }
int GetSteamAccountID(int) { return 100; }
void Format(char* output, int size, const char*, ...) { std::snprintf(output, size, "test"); }
bool unloadAccessOnForward = false;
void L4D2Guard_EmitBanRequested(int, int, int, const char*) {
    ++banForwards;
    if (unloadAccessOnForward) g_Runtime.hasBanSystemAccess = false;
}
int l4d2_guard_aim_suspicion_find_record(int, int) { return -1; }
void l4d2_guard_aim_suspicion_remove_record(int, int) {}
bool L4D2Guard_RequestBanWithAccess(int, int, const char*) {
    invokedProvider = Ban_Access;
    return providerAccepts;
}
bool MABanPlayer(int, int, int, int, char*) {
    invokedProvider = Ban_MaterialAdmin;
    return providerAccepts;
}
void SBPP_BanPlayer(int, int, int, const char*) { invokedProvider = Ban_SourceBansPP; }
void SBBanPlayer(int, int, int, const char*) { invokedProvider = Ban_SourceBans; }
constexpr int BANFLAG_AUTHID = 4;
bool BanClient(int client, int minutes, int flags, const char* reason, const char* kick,
               const char* command, int source) {
    assert(client == 1 && minutes == banMinutes && flags == BANFLAG_AUTHID);
    assert(!std::strcmp(reason,"test") && !std::strcmp(reason,kick));
    assert(!std::strcmp(command,"l4d2_guard") && source == 0);
    invokedProvider = Ban_BaseBans;
    return providerAccepts;
}
constexpr int timer_kick = 1;
void CreateTimer(float, int, int) { ++kicksScheduled; }
void L4D2Guard_EmitAudit(int, const char*, int disposition) { loggedDisposition = disposition; }

enum FeatureType {FeatureType_Native};
enum FeatureStatus {FeatureStatus_Available, FeatureStatus_Unavailable};

FeatureStatus GetFeatureStatus(FeatureType, const char* name) {
    assert(!std::strcmp(name, "BSAccess_RequestL4D2GuardBan") && g_Runtime.hasBanSystemAccess);
    return accessNative ? FeatureStatus_Available : FeatureStatus_Unavailable;
}
bool LibraryExists(const char* name) { return libraries.count(name) != 0; }
void PrintToServer(const char* format, ...) {
    char buffer[512];
    va_list arguments;
    va_start(arguments, format);
    std::vsnprintf(buffer, sizeof(buffer), format, arguments);
    va_end(arguments);
    output += buffer;
    output += '\n';
}
void IRC_MsgFlaggedChannels(const char*, const char*) {
    assert(g_Runtime.hasSourceIRC);
    ++ircMessages;
}
void GetCmdArg(int index, char* buffer, int size) {
    std::snprintf(buffer, size, "%s", commandArgs.at(index - 1));
}
bool StrEqual(const char* lhs, const char* rhs, bool sensitive = true) {
    return (sensitive ? std::strcmp(lhs, rhs) : strcasecmp(lhs, rhs)) == 0;
}
using Handle = int;
constexpr int PLATFORM_MAX_PATH = 256, Plugin_Running = 0, Plugin_Paused = 1;
std::vector<std::pair<std::string,int>> plugins;
size_t cursor;
bool iteratorOpen;
Handle GetPluginIterator() { assert(!iteratorOpen); iteratorOpen=true; cursor=0; return 1; }
bool MorePlugins(Handle) { return cursor < plugins.size(); }
Handle ReadPlugin(Handle) { return cursor++; }
void CloseHandle(Handle) { assert(iteratorOpen); iteratorOpen=false; }
void GetPluginFilename(Handle plugin, char* path, int size) {
    std::snprintf(path,size,"%s",plugins.at(plugin).first.c_str());
}
int GetPluginStatus(Handle plugin) { return plugins.at(plugin).second; }
void ReplaceString(char* path, int, const char* from, const char* to) {
    for (; *path; ++path) if (*path == *from) *path = *to;
}
int FindCharInString(const char* path, char sep, bool reverse) {
    assert(reverse);
    const char* last = std::strrchr(path, sep);
    return last ? int(last-path) : -1;
}
std::size_t StringToIntEx(const char* input, int& value, int base) {
    char* end;
    value = std::strtol(input, &end, base);
    return end - input;
}
std::size_t StringToFloatEx(const char* input, float& value) {
    char* end;
    value = std::strtof(input, &end);
    return end - input;
}
int RoundToCeil(float value) { return std::ceil(value); }
int RoundToNearest(float value) { return std::lround(value); }
int intabs(int value) { return std::abs(value); }
void print_current_bhop_settings() {}
''' + compiled_callbacks.replace("view_as<int>", "static_cast<int>").replace(
            "char subcommand[16];", "char subcommand[16] = {};"
        ) + r'''
void run(std::initializer_list<const char*> arguments) {
    commandArgs = arguments;
    output.clear();
    assert(l4d2_guard_command(commandArgs.size()) == Plugin_Handled);
}
bool printed(const char* details) { return output.find(details) != std::string::npos; }

void checkBan(BanProvider expected, int disposition) {
    invokedProvider = Ban_None;
    playerinfo_banned_flags[1][CHEAT_AIMBOT] = true;
    l4d2_guard_ban_and_audit(1, CHEAT_AIMBOT, "aimbot");
    assert(invokedProvider == expected && loggedDisposition == disposition);
}

int main() {
    OnAllPluginsLoaded();
    assert(g_Runtime.hasMaterialAdmin && g_Runtime.hasSourceBansPP && g_Runtime.hasSourceBans);
    assert(g_Runtime.hasBanSystemAccess && !g_Runtime.hasSourceIRC);
    assert(guard_recording_tick() == -1);
    OnLibraryAdded("sourcetvmanager");
    assert(guard_recording_tick() == -1);
    recording = true;
    assert(guard_recording_tick() == 0);
    recorderTick = 29484;
    assert(guard_recording_tick() == 29484);
    OnLibraryRemoved("sourcetvmanager");
    assert(guard_recording_tick() == -1);
    libraries.insert("sourcetvmanager");
    OnAllPluginsLoaded();
    assert(guard_recording_tick() == 29484);
    run({});
    assert(printed("sm_guard status") && printed("sm_guard banlen")
        && printed("sm_guard bhop") && printed("sm_guard datefmt"));
    run({"unknown"});
    assert(printed("L4D2 Guard server commands"));
    run({"datefmt"});
    assert(printed("L4D2 Guard Date Formatting"));
    run({"datefmt", "extra"});
    assert(printed("L4D2 Guard server commands") && !printed("L4D2 Guard Date Formatting"));

    g_cvBan.IntValue = 1;
    run({"STATUS"});
    assert(printed("Ban provider conflict.") && printed("BanSystem: Loaded"));
    checkBan(Ban_None, AUDIT_LOG_ONLY);
    assert(banForwards == 0 && kicksScheduled == 0);
    assert(!playerinfo_banned_flags[1][CHEAT_AIMBOT]);

    OnLibraryRemoved("materialadmin");
    OnLibraryRemoved("sourcebans++");
    OnLibraryRemoved("sourcebans");
    run({"status"});
    assert(printed("Ban provider is BanSystem."));
    checkBan(Ban_Access, AUDIT_BAN);
    assert(banForwards == 1 && kicksScheduled == 0);
    accessNative = false;
    run({"status"});
    assert(printed("BanSystem is loaded but its Guard ban API is unavailable."));
    checkBan(Ban_None, AUDIT_LOG_ONLY);
    assert(banForwards == 1 && kicksScheduled == 0);
    accessNative = true;
    providerAccepts = false;
    checkBan(Ban_Access, AUDIT_LOG_ONLY);
    assert(kicksScheduled == 0);
    providerAccepts = true;

    OnLibraryAdded("sourcebans++");
    run({"status"});
    assert(printed("Ban provider conflict."));
    checkBan(Ban_None, AUDIT_LOG_ONLY);
    OnLibraryRemoved("bansystem_access");
    g_cvSourceIrc.IntValue = 1;
    OnLibraryAdded("sourceirc");
    run({"status"});
    assert(printed("Ban provider is SourceBans++.") && ircMessages == 1);
    checkBan(Ban_SourceBansPP, AUDIT_BAN);

    OnLibraryAdded("sourcebans");
    checkBan(Ban_None, AUDIT_LOG_ONLY);
    OnLibraryRemoved("sourcebans++");
    OnLibraryRemoved("sourceirc");
    run({"status"});
    assert(printed("Ban provider is SourceBans.") && ircMessages == 1);
    checkBan(Ban_SourceBans, AUDIT_BAN);
    OnLibraryRemoved("sourcebans");
    run({"status"});
    assert(printed("No supported ban provider is loaded."));
    output.clear();
    checkBan(Ban_None, AUDIT_LOG_ONLY);
    assert(printed("Ban skipped: no supported ban provider is loaded."));
    assert(printed("Player=Alice  Bob | UserID=11 | AccountID=100 | Minutes=1 | Reason=test"));
    output.clear();
    g_cvBhop.IntValue = -5;
    assert(!l4d2_guard_ban_client(1, CHEAT_BHOP) && output.empty());
    g_cvBhop.IntValue = 5;
    g_cvBan.IntValue = 0;
    checkBan(Ban_None, AUDIT_LOG_ONLY);
    assert(output.empty());
    g_cvBan.IntValue = 1;
    OnLibraryAdded("bansystem_access");
    unloadAccessOnForward = true;
    checkBan(Ban_None, AUDIT_LOG_ONLY);
    assert(printed("Ban skipped: no supported ban provider") && !playerinfo_banned_flags[1][CHEAT_AIMBOT]);
    unloadAccessOnForward = false;
    OnLibraryAdded("materialadmin");
    OnLibraryAdded("unrelated");
    OnLibraryRemoved("unrelated");
    run({"status"});
    assert(printed("Ban provider is Material Admin."));
    checkBan(Ban_MaterialAdmin, AUDIT_BAN);
    assert(kicksScheduled == 3);
    providerAccepts = false;
    checkBan(Ban_MaterialAdmin, AUDIT_LOG_ONLY);
    assert(kicksScheduled == 3);

    g_cvBan.IntValue = 0;
    run({"status"});
    assert(printed("Automatic bans are disabled."));
    checkBan(Ban_None, AUDIT_LOG_ONLY);

    OnLibraryRemoved("materialadmin");
    plugins = {{"custom-basebans.smx",Plugin_Running},{"basebans.smx",Plugin_Paused}};
    assert(eSelectBanProvider() == Ban_None);
    plugins.push_back({"admin/basebans.smx",Plugin_Running});
    run({"status"});
    assert(printed("BaseBans: Running") && printed("Ban provider is BaseBans."));
    checkBan(Ban_None, AUDIT_LOG_ONLY); // Global bans still disabled.
    g_cvBan.IntValue = 1;
    providerAccepts = false;
    checkBan(Ban_BaseBans, AUDIT_LOG_ONLY);
    assert(!playerinfo_banned_flags[1][CHEAT_AIMBOT] && kicksScheduled == 3);
    providerAccepts = true;
    for (int minutes : {30, 0}) {
        banMinutes = minutes;
        checkBan(Ban_BaseBans, AUDIT_BAN);
        assert(kicksScheduled == 3);
    }
    OnLibraryAdded("bansystem_access");
    run({"status"});
    assert(printed("Ban provider conflict."));
    checkBan(Ban_None, AUDIT_LOG_ONLY);
    plugins.clear();
    assert(eSelectBanProvider() == Ban_Access);
    OnLibraryRemoved("bansystem_access");
    assert(eSelectBanProvider() == Ban_None && !iteratorOpen);

    run({"banlen", "bhop", "15"});
    assert(ban_length_overwrite[CHEAT_BHOP] == 15);
    run({"banlen", "bhop", "5x"});
    assert(ban_length_overwrite[CHEAT_BHOP] == 15);
    run({"banlen", "bhop", "90", "extra"});
    assert(ban_length_overwrite[CHEAT_BHOP] == 15);
    run({"banlen", "bhop", "-1"});
    assert(ban_length_overwrite[CHEAT_BHOP] == -1 && printed("inherits l4d2_guard_ban_length"));
    run({"banlen", "macro", "100"});
    assert(ban_length_overwrite[CHEAT_MACRO] == 60);

    run({"bhop", "min", "7"});
    assert(bhop_settings[BHOP_INDEX_MIN] == 0);
    g_cvBhop.IntValue = BHOP_MODE_CUSTOM;
    run({"bhop", "min", "7"});
    assert(bhop_settings[BHOP_INDEX_MIN] == 7);
    run({"bhop", "min"});
    run({"bhop", "min", ""});
    assert(bhop_settings[BHOP_INDEX_MIN] == 7);
    run({"bhop", "air", "0.25"});
    assert(bhop_settings[BHOP_INDEX_AIR] == 25);
}
'''
        run_harness(code, ())
