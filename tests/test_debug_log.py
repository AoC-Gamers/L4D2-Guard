"""Run the diagnostic logger with modeled SourceMod APIs and a temporary log directory."""
from pathlib import Path
import re
import tempfile
import unittest

from test_startup_print import function, run_harness


class DebugLogTests(unittest.TestCase):
    def test_selected_categories_append_and_file_failures_leave_debug_inactive(self):
        root = Path(__file__).resolve().parents[1]
        source = (root / "addons/sourcemod/scripting/l4d2_guard/logging.sp").read_text()
        logger = source.split("void l4d2_guard_debug_setup", 1)[0]
        logger += function(source, "OnDebugFlagsChanged")
        logger = re.sub(r"const char\[\] (\w+)", r"const char* \1", logger)
        logger = (
            logger.replace("enum struct RuntimeLog", "struct RuntimeLog")
                  .replace("}\n\nstruct RuntimeLog", "};\n\nstruct RuntimeLog")
                  .replace("}\n\nRuntimeLog g_Log;", "};\n\nRuntimeLog g_Log;")
                  .replace("this.", "this->")
                  .replace("delete this->file;", "CloseFile(this->file);")
                  .replace(" null", " nullptr")
                  .replace("view_as<int>", "static_cast<int>")
                  .replace("const char* newValue", "const char*")
                  .replace("any...", "...")
                  .replace(
                      "VFormat(message, sizeof(message), format, 4);",
                      "++formatted; va_list args; va_start(args, format); "
                      "std::vsnprintf(message, sizeof(message), format, args); va_end(args);",
                  )
        )
        code = r'''
#include <cassert>
#include <cstdarg>
#include <cstdio>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <string>

namespace fs = std::filesystem;
using File = std::FILE*;
struct ConVar { int IntValue; };
constexpr int PLATFORM_MAX_PATH = 256, Path_SM = 0;
int errors = 0, formatted = 0;
std::string lastError;
bool denyOpen = false, denyWrite = false;

void BuildPath(int, char* path, int size, const char* relative) {
    std::snprintf(path, size, "%s", relative);
}
bool DirExists(const char* path) { return fs::is_directory(path); }
bool CreateDirectory(const char* path) {
    std::error_code error;
    return fs::create_directory(path, error);
}
File OpenFile(const char* path, const char* mode) {
    return denyOpen ? nullptr : std::fopen(path, mode);
}
void CloseFile(File& file) {
    if (file) std::fclose(file);
    file = nullptr;
}
void LogError(const char* format, const char* stage) {
    char message[256];
    std::snprintf(message, sizeof(message), format, stage);
    lastError = message;
    ++errors;
}
void FormatTime(char* output, int size, const char*) {
    std::snprintf(output, size, "2026-12-01 00:00:00");
}
bool WriteFileLine(File file, const char* format, ...) {
    if (denyWrite) return false;
    va_list args;
    va_start(args, format);
    const int result = std::vfprintf(file, format, args);
    va_end(args);
    return result >= 0 && std::fputc('\n', file) != EOF;
}
bool FlushFile(File file) { return std::fflush(file) == 0; }
int StringToInt(const char* value) { return std::atoi(value); }
''' + logger + r'''
void setMask(int mask) {
    const auto old = std::to_string(g_Log.mask.IntValue);
    g_Log.mask.IntValue = mask;
    OnDebugFlagsChanged(g_Log.mask, old.c_str(), "");
}
const char* logPath = "logs/l4d2_guard/debug.log";
std::string content() {
    std::ifstream file(logPath);
    return {std::istreambuf_iterator<char>(file), std::istreambuf_iterator<char>()};
}

int main(int argc, char** argv) {
    assert(argc == 2);
    fs::current_path(argv[1]);
    fs::create_directory("logs");
    static_assert(Debug_All == 511);

    LogDebug(Debug_Aimbot, "aimbot", "event=disabled");
    assert(formatted == 0 && !fs::exists("logs/l4d2_guard"));

    setMask(Debug_Aimbot | Debug_Tracking);
    LogDebug(Debug_Aimlock, "aimlock", "event=masked");
    LogDebug(Debug_Aimbot, "aimbot", "event=suspicion count=%d", 2);
    LogDebug(Debug_Tracking, "tracking", "event=tracking_changed");
    assert(formatted == 2 && errors == 0);
    const auto initial = content();
    assert(initial == "2026-12-01 00:00:00 [aimbot] event=suspicion count=2\n"
                      "2026-12-01 00:00:00 [tracking] event=tracking_changed\n");

    setMask(Debug_Aimlock);
    LogDebug(Debug_Aimlock, "aimlock", "event=suspicion");
    setMask(0);
    assert(g_Log.file == nullptr);
    LogDebug(Debug_Aimlock, "aimlock", "event=disabled");
    setMask(Debug_Aimbot);
    LogDebug(Debug_Aimbot, "aimbot", "event=next_suspicion");
    setMask(0);
    assert(content() == initial + "2026-12-01 00:00:00 [aimlock] event=suspicion\n"
                                  "2026-12-01 00:00:00 [aimbot] event=next_suspicion\n");
    assert(formatted == 4);

    denyOpen = true;
    setMask(Debug_All);
    assert(g_Log.file == nullptr && errors == 1 && lastError.find("stage=open") != std::string::npos);
    LogDebug(Debug_Aimbot, "aimbot", "event=unavailable");
    assert(formatted == 4);

    setMask(0);
    denyOpen = false;
    setMask(Debug_Aimbot);
    denyWrite = true;
    LogDebug(Debug_Aimbot, "aimbot", "event=write_failed");
    assert(g_Log.file == nullptr && errors == 1);
    LogDebug(Debug_Aimbot, "aimbot", "event=unavailable");
    assert(formatted == 5);
}
'''
        with tempfile.TemporaryDirectory(prefix="l4d2-guard-debug-") as directory:
            run_harness(code, (directory,))
