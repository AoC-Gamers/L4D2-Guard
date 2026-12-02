"""Exercise the production interpolation timer with modeled clients."""
from pathlib import Path
import unittest

from test_startup_print import function, run_harness


class LerpLimitTests(unittest.TestCase):
    def test_zero_lerp_is_ignored_and_exceeding_the_limit_still_kicks(self):
        module = (Path(__file__).resolve().parents[1] /
                  "addons/sourcemod/scripting/l4d2_guard/network.sp").read_text()
        timer = function(module, "timer_check_lerp", "Action").replace("Handle timer", "Handle")
        code = r'''
#include <cassert>
#include <vector>

using Handle = int;
enum Action {Plugin_Continue};
constexpr int MaxClients = 5;
constexpr int Prop_Data = 0;
struct ToggleConVar { bool BoolValue; } g_cvEnabled{true};
struct IntConVar { int IntValue; } g_cvMaxLerp{125};
float lerp[] = {0.0f, 0.0f, 0.125f, 0.15f, 0.15f, 0.15f};
std::vector<int> kicked;

bool is_player_valid(int client) { return client != 5; }
bool IsFakeClient(int client) { return client == 4; }
float GetEntPropFloat(int client, int, const char*) { return lerp[client]; }
void detected_lerp_exploit(int client, float value, int maxLerp) {
    assert(value == lerp[client]);
    assert(maxLerp == g_cvMaxLerp.IntValue);
    kicked.push_back(client);
}
''' + timer + r'''
int main() {
    assert(timer_check_lerp(0) == Plugin_Continue);
    assert((kicked == std::vector<int>{3}));

    kicked.clear();
    g_cvMaxLerp.IntValue = 104;
    timer_check_lerp(0);
    assert(kicked.empty());

    g_cvEnabled.BoolValue = false;
    g_cvMaxLerp.IntValue = 125;
    timer_check_lerp(0);
    assert(kicked.empty());
}
'''
        run_harness(code, ())
