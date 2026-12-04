"""Run the production switch classifier against synthetic user-command histories."""
import unittest

from test_startup_print import ROOT, function, run_harness

MODULE = ROOT / "addons/sourcemod/scripting/l4d2_guard"


class CommonAimTests(unittest.TestCase):
    def test_independent_target_switches(self):
        switch = function((MODULE / "common_aim.sp").read_text(), "common_aim_switch", "int")
        delta = function((MODULE / "stock.sp").read_text(), "angle_delta", "float")
        run_harness(r"""
#include <cassert>
#include <cmath>
#define SquareRoot std::sqrt
#define RoundToNearest std::nearbyint
constexpr int CMD_LENGTH = 16, INVALID_ENT_REFERENCE = -1, Common_Aimbot = 1, Common_Aimlock = 2;
float playerinfo_time_usercmd[2][CMD_LENGTH], playerinfo_angles[2][CMD_LENGTH][3];
struct CommonAimShot { int targetRef, commandIndex, tick; float time, direction[3]; };
""" + delta.replace("float []", "const float *") + switch + r"""
int main() {
    // Cross the ring boundary. Two different dead entities, two independent shots.
    CommonAimShot first = {21, 14, 30, 1.0, {0, 0, 0}};
    CommonAimShot next = {22, 4, 36, 1.2, {0, 30, 0}};
    for (int i = 0; i <= 6; ++i) {
        int n = (14 + i) % CMD_LENGTH;
        playerinfo_time_usercmd[1][n] = 1.0f + i / 30.0f;
        playerinfo_angles[1][n][1] = i >= 2 ? 30 : 0;
    }
    float turn, hold;
    auto signals = [&]{return common_aim_switch(1, first, next, turn, hold);};
    assert(signals() == (Common_Aimbot | Common_Aimlock));
    assert(turn == 30 && hold > 0.1f);
    next.targetRef = first.targetRef; assert(signals() == 0);
    next.targetRef = 22; next.tick = first.tick; assert(signals() == 0);
    next.tick = 36; next.direction[1] = 0; assert(signals() == 0); // aligned targets
    next.direction[1] = 30; first.targetRef = INVALID_ENT_REFERENCE; assert(signals() == 0);
    first.targetRef = 21; first.time -= 2; assert(signals() == 0);
    first.time = 1; playerinfo_time_usercmd[1][14] = 2; assert(signals() == 0);
    playerinfo_time_usercmd[1][14] = 1;
    for (int i = 0; i <= 6; ++i) playerinfo_angles[1][(14+i)%CMD_LENGTH][1] = 5*i;
    assert(signals() == 0); // smooth sweep
    for (int i = 0; i <= 6; ++i) playerinfo_angles[1][(14+i)%CMD_LENGTH][1] = i < 6 ? 0 : 30;
    assert(signals() == Common_Aimbot); // snap immediately before the shot
    first = next;
    next = {23, 5, 37, 1.233f, {0, 60, 0}};
    playerinfo_time_usercmd[1][5] = next.time;
    playerinfo_angles[1][5][1] = 30;
    assert(signals() == 0); // cannot reuse the previous turn
    playerinfo_angles[1][5][1] = 60;
    assert(signals() == Common_Aimbot); // fresh turn from second to third target
}
""", ())

    def test_common_evidence_stays_outside_sanctions(self):
        aimbot = (MODULE / "aimbot.sp").read_text()
        death = function(aimbot, "event_death_shared")
        self.assertRegex(death, r'if \(common\) \{\s*common_aim_observe_kill\([^;]+;\s*return;')
        self.assertLess(death.index("aim_claim_shot("), death.index("common_aim_observe_kill("))
        self.assertLess(death.index("common_aim_observe_kill("), death.index("CreateDataTimer("))
        common = (MODULE / "common_aim.sp").read_text()
        for forbidden in ("aimbot_autoshoot", "aim_suspicion", "EmitDetection", "EmitAudit", "ban_and_audit"):
            self.assertNotIn(forbidden, common)
        aimlock = (MODULE / "aimlock.sp").read_text()
        self.assertNotIn("GuardTarget_Common", aimlock)
