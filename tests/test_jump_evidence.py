"""Replay jump commands through the production detectors with modeled server inputs."""
from pathlib import Path
import unittest

from test_startup_print import function, run_harness


MODULE = Path(__file__).resolve().parents[1] / "addons/sourcemod/scripting/l4d2_guard"


class JumpEvidenceTests(unittest.TestCase):
    def test_threshold_and_summary_share_id_and_distinguish_air_presses(self):
        source = (MODULE / "bhop.sp").read_text()
        state = source[:source.index("static const char auto_jump_labels")]
        code = r"""
#include <cassert>
#include <string>
#include <vector>
constexpr int MAXPLAYERS = 2, IN_JUMP = 2, FL_ONGROUND = 1, CHEAT_BHOP = 0;
enum AutoJumpResult {AutoJump_Unchecked, AutoJump_Checked, AutoJump_Detected};
enum {BHOP_INDEX_MIN, BHOP_INDEX_JUMP, BHOP_INDEX_AIR, BHOP_INDEX_MAX, BHOP_INDEX_TOTAL};
int bhop_settings[] = {7, -1, 0, 20, 3}, bhop_settings_min[] = {5,-1,0,10,1};
bool playerinfo_banned_flags[3][1];
struct {bool BoolValue;} g_cvLog{true}, g_cvCheatWarning{false};
struct {int IntValue;} g_cvLogExtra{0};
int tick, flags, audits;
int GetGameTickCount() { return tick; }
int GetEntityFlags(int) { return flags; }
int GetClientUserId(int client) {return client;}
bool IsClientInGame(int) {return true;}
void l4d2_guard_warn_admins(int,int,int) {}
void l4d2_guard_log_extra(int) {}
void L4D2Guard_EmitAudit(int,const char*,int,float,float) {audits++;}
void l4d2_guard_ban_and_audit(int client,int,const char*) {
    playerinfo_banned_flags[client][0] = false; // Provider unavailable.
}
void CreateTimer(double,int,int) {}
constexpr int timer_decrement_bhop=0;
#define LogDebug(...) ((void)0)
""" + state + r"""
struct Sample {int id, hops, commands, air; AutoJumpResult macro; std::string reason;};
std::vector<Sample> output;
void log_bhop_streak(int client, const char* reason, bool = false) {
    output.push_back({streak_id[client], perfect_bhops[client], jump_ticks[client],
                      air_presses[client], streak_auto_jump[client], reason});
}
"""
        for name in ("bhop_reset", "bhop_finish_streak", "l4d2_guard_ban_bhop",
                     "l4d2_guard_detected_bhop", "check_bhop_min", "check_bhop_max",
                     "l4d2_guard_bhop_check"):
            code += function(source, name).replace("const char[] reason", "const char* reason") + "\n"
        code += r"""
int previous;
void command(bool ground, bool jump, AutoJumpResult result) {
    ++tick;
    flags = ground ? FL_ONGROUND : 0;
    int buttons = jump ? IN_JUMP : 0;
    l4d2_guard_bhop_check(1, buttons, previous, result);
    previous = buttons;
}
int main() {
    bhop_reset(1);
    for (int i=0; i<=24; ++i) {
        command(true,true,AutoJump_Unchecked);
        command(false,false,AutoJump_Unchecked);
    }
    command(true,false,AutoJump_Unchecked);
    assert(output.size() == 2 && audits == 6);
    assert(output[0].reason == "ban_threshold" && output[0].hops == 20);
    assert(output[0].id > 0 && output[0].id == output[1].id);
    assert(output[1].reason == "landed" && output[1].hops == 24 && output[1].commands == 24);
    assert(output[1].air == 0 && output[1].macro == AutoJump_Unchecked);
    bhop_finish_streak(1,"disconnect");
    assert(output.size() == 2);

    for (int i=0; i<=13; ++i) {
        command(true,true,AutoJump_Checked);
        command(false,false,AutoJump_Checked);
        if (i == 3) {
            command(false,true,AutoJump_Detected);
            for (int j=0;j<18;++j) command(false,true,AutoJump_Checked);
            command(false,false,AutoJump_Checked);
        }
    }
    command(true,false,AutoJump_Checked);
    const Sample& last = output.back();
    assert(last.id != output[0].id && last.reason == "landed");
    assert(last.hops == 13 && last.commands == 32 && last.air == 1);
    assert(last.macro == AutoJump_Detected);
    for (int i=0; i<=20; ++i) {
        command(true,true,AutoJump_Checked);
        command(false,false,AutoJump_Checked);
    }
    bhop_finish_streak(1,"disconnect");
    assert(output.back().reason == "disconnect" && output.back().macro == AutoJump_Checked);
}
"""
        run_harness(code, ())

    def test_macro_counts_edges_and_passes_measured_window(self):
        source = (MODULE / "macro.sp").read_text()
        code = r"""
#include <cassert>
enum AutoJumpResult {AutoJump_Unchecked, AutoJump_Checked, AutoJump_Detected};
constexpr int MAXPLAYERS=2, MACRO_ARRAY=2, MACRO_AUTOJUMP=0, MACRO_AUTOSHOOT=1;
constexpr int IN_JUMP=2, IN_ATTACK=1, tick_rate=8, macro_max=3;
bool macro_history[3][2][8];
struct {int IntValue;} g_cvMacroMode;
int reports, observed;
void l4d2_guard_detected_macro(int,int type,int presses) {
    assert(type==MACRO_AUTOJUMP); ++reports; observed=presses;
}
"""
        code += function(source, "process_macro_type", "bool")
        # SourcePawn switch cases have implicit breaks; these cases return directly.
        code += function(source, "get_macro_input", "int")
        code += function(source, "l4d2_guard_macro_check", "AutoJumpResult")
        code += r"""
int main() {
    g_cvMacroMode.IntValue=2;
    assert(l4d2_guard_macro_check(1,IN_JUMP,0)==AutoJump_Unchecked);
    g_cvMacroMode.IntValue=1;
    assert(l4d2_guard_macro_check(1,IN_JUMP,0)==AutoJump_Checked);
    assert(l4d2_guard_macro_check(1,IN_JUMP,IN_JUMP)==AutoJump_Checked);
    assert(l4d2_guard_macro_check(1,0,IN_JUMP)==AutoJump_Checked);
    assert(l4d2_guard_macro_check(1,IN_JUMP,0)==AutoJump_Checked);
    assert(l4d2_guard_macro_check(1,0,IN_JUMP)==AutoJump_Checked);
    assert(l4d2_guard_macro_check(1,IN_JUMP,0)==AutoJump_Detected);
    assert(reports==1 && observed==3);
}
"""
        run_harness(code, ())
