"""Execute production callbacks with modeled SourceMod boundaries."""
from pathlib import Path
import re
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[1]


def function(source, name, return_type="void"):
    m = re.search(r'(?:public )?' + return_type + r' ' + name + r'\([^)]*\)\s*\{', source)
    end,depth=m.end(),1
    while depth:
        depth+=(source[end]=='{')-(source[end]=='}');end+=1
    return source[m.start():end].replace('public ','')


def run_harness(code, *argument_sets):
    with tempfile.TemporaryDirectory(prefix="l4d2-guard-startup-") as directory:
        cpp = Path(directory) / "test.cpp"
        binary = Path(directory) / "test"
        cpp.write_text(code)
        subprocess.run(
            ["g++", "-std=c++17", "-Wall", "-Wextra", "-Werror", "-fsanitize=address,undefined",
             "-fno-pie", "-no-pie", str(cpp), "-o", str(binary)],
            check=True,
        )
        for arguments in argument_sets:
            subprocess.run([str(binary), *arguments], check=True)


class StartupPrintTests(unittest.TestCase):
    def test_default_silence_enabled_print_and_once_per_load(self):
        entry=(ROOT/'addons/sourcemod/scripting/l4d2_guard.sp').read_text()
        config=(ROOT/'addons/sourcemod/scripting/l4d2_guard/config.sp').read_text()
        self.assertNotIn('PrintToServer',function(entry,'OnAllPluginsLoaded'))
        self.assertRegex(config,r'CreateConVar\("l4d2_guard_startup_print", "0",[^;]+true, 0\.0, true, 1\.0\)')
        callback=function(config,'OnConfigsExecuted')
        self.assertNotIn('print_current_bhop_settings', function(config, 'l4d2_guard_bhop_set_preset'))
        code=r'''
#include <cassert>
#include <cstdlib>
struct Cvar {bool BoolValue=false;}g_cvStartupPrint, g_cvLog;
void l4d2_guard_log_first_time_setup(){}
constexpr const char* PLUGIN_VERSION="test";
int banners=0,reports=0,presets=0,tables=0;
void PrintToServer(const char*,const char*){banners++;}
void l4d2_guard_print_status(){reports++;}
void l4d2_guard_bhop_set_preset(){presets++;}
void print_current_bhop_settings(){assert(presets==1);tables++;}
'''+callback+r'''
int main(int argc,char**){g_cvStartupPrint.BoolValue=argc>1;OnConfigsExecuted();
 assert(banners==(argc>1?1:0)&&reports==banners&&tables==banners&&presets==1);
 g_cvStartupPrint.BoolValue=!g_cvStartupPrint.BoolValue;OnConfigsExecuted();
 assert(banners==(argc>1?1:0)&&reports==banners&&tables==banners&&presets==2);
 l4d2_guard_print_status();assert(reports==banners+1);}
'''
        run_harness(code, (), ("configured-print",))

    def test_only_l4d2_registers_guard_library(self):
        scripting = ROOT / "addons/sourcemod/scripting"
        entry = (scripting / "l4d2_guard.sp").read_text()
        globals_source = (scripting / "l4d2_guard/globals.sp").read_text()
        plugin_name = re.search(r'^#define PLUGIN_NAME +".*"$', globals_source, re.MULTILINE).group()
        callback = function(entry, "AskPluginLoad2", "APLRes")
        callback = callback.replace("Handle hMyself, bool bLate, char[] sError", "Handle, bool bLate, char* sError")
        code = r'''
#include <cassert>
#include <cstdio>
#include <string>
#include <vector>
using Handle = int;
enum APLRes {APLRes_Success, APLRes_Failure};
enum EngineVersion {Engine_Left4Dead, Engine_Left4Dead2};
EngineVersion engine = Engine_Left4Dead;
EngineVersion GetEngineVersion() { return engine; }
struct { bool lateLoad; } g_Runtime;
std::vector<std::string> libraries;
int natives = 0;
char log_file[64];
constexpr int Path_SM = 0;
constexpr int Native_L4D2GuardGetTrackingSnapshot = 6;
constexpr int Native_L4D2GuardGetDetectionEvidence = 11;
constexpr int Native_L4D2GuardGetDetectionContext = 8;
constexpr int Native_L4D2GuardGetAuditHits = 9;
constexpr int Native_L4D2GuardGetAuditInfectedClass = 10;
constexpr int Native_L4D2GuardGetDetectionDetails = 7;
void FormatEx(char* buffer, int length, const char* format, const char* value) {
    std::snprintf(buffer, length, format, value);
}
void RegPluginLibrary(const char* name) { libraries.emplace_back(name); }
void CreateNative(const char*, int) { ++natives; }
void BuildPath(int, char* buffer, int length, const char* path) {
    std::snprintf(buffer, length, "%s", path);
}
''' + plugin_name + "\n" + callback + r'''
int main() {
    char error[64] = {};
    assert(AskPluginLoad2(0, false, error, sizeof(error)) == APLRes_Failure);
    assert(std::string(error) == "L4D2 Guard requires Left 4 Dead 2.");
    assert(libraries.empty() && natives == 0 && log_file[0] == 0 && !g_Runtime.lateLoad);

    engine = Engine_Left4Dead2;
    assert(AskPluginLoad2(0, true, error, sizeof(error)) == APLRes_Success);
    assert((libraries == std::vector<std::string>{"l4d2_guard"}));
    assert(natives == 6);
    assert(std::string(log_file) == "logs/l4d2_guard.log");
    assert(g_Runtime.lateLoad);
}
'''
        run_harness(code, ())

    def test_angle_patch_preserves_yaw_and_clamps_pitch(self):
        angles = (ROOT / "addons/sourcemod/scripting/l4d2_guard/angles.sp").read_text()
        callback = function(angles, "l4d2_guard_angles_patch")
        code = "#include <cassert>\n" + callback + r'''
int main() {
    float looking_down[3] = {110.0f, 45.0f, 5.0f};
    float looking_up[3] = {-110.0f, -90.0f, -5.0f};
    float normal_pitch[3] = {20.0f, 180.0f, 5.0f};
    l4d2_guard_angles_patch(looking_down);
    l4d2_guard_angles_patch(looking_up);
    l4d2_guard_angles_patch(normal_pitch);
    assert(looking_down[0] == 89.01f && looking_down[1] == 45.0f && looking_down[2] == 0.0f);
    assert(looking_up[0] == -89.01f && looking_up[1] == -90.0f && looking_up[2] == 0.0f);
    assert(normal_pitch[0] == 20.0f && normal_pitch[1] == 180.0f && normal_pitch[2] == 0.0f);
}
'''
        run_harness(code, ())
