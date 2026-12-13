"""Check Guard's target metadata against the shipped Left 4 DHooks enum."""
import re
import unittest

from test_startup_print import ROOT, function, run_harness


SCRIPTING = ROOT / "addons/sourcemod/scripting"


class InfectedClassTests(unittest.TestCase):
    def test_mapping_and_non_infected_targets(self):
        stocks = (SCRIPTING / "include/left4dhooks_stocks.inc").read_text()
        enum = re.search(r"enum L4D2ZombieClassType\s*\{[^}]+}", stocks).group()
        source = (SCRIPTING / "l4d2_guard/infected_class.sp").read_text()
        sample = function(source, "aim_infected_class", "L4D2ZombieClassType")
        names = function(source, "aim_class_name").replace("char[] name", "char *name")
        # SourcePawn switch cases do not fall through.
        names = names.replace('");', '"); break;')
        run_harness("""
#include <cassert>
#include <cstdio>
#include <cstring>
""" + enum + """;
constexpr int L4DTeam_Infected = 3;
int team = L4DTeam_Infected;
L4D2ZombieClassType current = L4D2ZombieClass_None;
int L4D_GetClientTeam(int) { return team; }
L4D2ZombieClassType L4D2_GetPlayerZombieClass(int) {
    assert(team == L4DTeam_Infected);
    return current;
}
void strcopy(char *out, int len, const char *value) { std::snprintf(out, len, "%s", value); }
""" + sample + names + """
int main() {
    const char *values[] = {"", "smoker", "boomer", "hunter", "spitter", "jockey",
                            "charger", "", "tank", ""};
    char name[16] = "previous";
    for (int i = 0; i < 10; ++i) {
        current = static_cast<L4D2ZombieClassType>(i);
        aim_class_name(aim_infected_class(1), name, sizeof(name));
        assert(std::strcmp(name, values[i]) == 0);
    }
    current = L4D2ZombieClass_Hunter;
    auto saved = aim_infected_class(1);
    current = L4D2ZombieClass_Jockey;
    team = 2;
    assert(aim_infected_class(1) == L4D2ZombieClass_None);
    assert(saved == L4D2ZombieClass_Hunter);
}
""", ())

    def test_aimlock_pairing_and_expiry(self):
        source = (SCRIPTING / "l4d2_guard/aimlock.sp").read_text()
        callback = function(source, "l4d2_guard_detected_aimlock")
        # Model positions as scalars and retain the production pairing branch.
        window = callback[callback.index("if (GetGameTime()"):callback.index("if (g_Log")]
        pair = callback[callback.index("static L4D2GuardTarget"):callback.index("l4d2_guard_aim_suspicion_note_detection")]
        run_harness("""
#include <cassert>
constexpr int MAXPLAYERS = 2;
using L4D2GuardTarget = int;
using L4D2ZombieClassType = int;
float now, playerinfo_time_aimlock[3];
int playerinfo_aimlock_sus[3], first[3], last[3], detections;
float GetGameTime() { return now; }
void sample(int client, int infectedClass) {
    int target = 1;
    float playerPos = 1, targetPos = 2;
""" + window + pair.replace("[3]", "") + """
    assert(firstTarget[client] == target && firstPlayerPos[client] == 1 && firstTargetPos[client] == 2);
    first[client] = firstClass[client];
    last[client] = infectedClass;
    detections++;
}
int main() {
    now = 10; sample(1, 3); sample(2, 1);
    assert(detections == 0);
    now = 11; sample(1, 6);
    assert(detections == 1 && first[1] == 3 && last[1] == 6);
    now = 12; sample(1, 0); sample(1, 8);
    assert(detections == 2 && first[1] == 0 && last[1] == 8);
    now = 190; sample(2, 5);
    assert(detections == 2);
    now = 191; sample(2, 0);
    assert(detections == 3 && first[2] == 5 && last[2] == 0);
}
""", ())
