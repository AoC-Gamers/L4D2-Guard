"""Exercise the production shot claim and angle calculation."""
from test_startup_print import ROOT, function, run_harness
import unittest


MODULE = ROOT / "addons/sourcemod/scripting/l4d2_guard"


class AimTests(unittest.TestCase):
    def test_death_claim_precedes_next_shot(self):
        source = (MODULE / "aimbot.sp").read_text()
        begin = function(source, "aimbot_begin_command")
        claim = function(source, "aim_claim_shot", "int")
        run_harness("""
#include <cassert>
enum L4D2WeaponId { L4D2WeaponId_None, Rifle, Pistol };
int aimbot_command_tick[2], playerinfo_index[2];
L4D2WeaponId aimbot_fired_weapon[2];
""" + begin + claim + """
int main() {
    aimbot_begin_command(1, 100);
    playerinfo_index[1] = 329;
    assert(aim_claim_shot(1, 100, Rifle) == -1);
    aimbot_fired_weapon[1] = Rifle;
    assert(aim_claim_shot(1, 101, Rifle) == -1);
    assert(aim_claim_shot(1, 100, Pistol) == -1);
    int deathShot = aim_claim_shot(1, 100, Rifle);
    assert(aim_claim_shot(1, 100, Rifle) == -1);
    aimbot_begin_command(1, 101);
    playerinfo_index[1] = 0;
    aimbot_fired_weapon[1] = Rifle;
    assert(deathShot == 329);
    assert(aim_claim_shot(1, 101, Rifle) == 0);
    aimbot_fired_weapon[1] = Rifle;
    aimbot_begin_command(1, 101);
    assert(aim_claim_shot(1, 101, Rifle) == -1);
}
""", ())

    def test_pitch_and_wrapped_yaw(self):
        delta = function((MODULE / "stock.sp").read_text(), "angle_delta", "float")
        delta = delta.replace("float []", "float *")
        run_harness("""
#include <cassert>
#include <cmath>
#define SquareRoot std::sqrt
#define RoundToNearest std::nearbyint
""" + delta + """
int main() {
    float a[] = {0, 179, 90}, b[] = {60, -179, 0};
    assert(std::abs(angle_delta(a, b) - std::hypot(60, 2)) < 0.001);
    assert(angle_delta(a, b) == angle_delta(b, a));
    b[0] = 0;
    assert(angle_delta(a, b) == 2);
    b[1] = 179 + 720;
    assert(angle_delta(a, b) == 0);
}
""", ())
