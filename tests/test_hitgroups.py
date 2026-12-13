"""Exercise Guard's production trace collector with isolated entity references."""
import unittest

from test_startup_print import ROOT, function, run_harness


class HitgroupTests(unittest.TestCase):
    def test_shot_victim_and_overflow_boundaries(self):
        source = (ROOT / "addons/sourcemod/scripting/l4d2_guard/hitgroups.sp").read_text()
        limits = source[source.index("#define"):source.index("static const char")]
        storage = source[source.index("static int traceCount"):source.index("void hit_begin_shot")]
        collector = "".join(function(source, name) for name in
                            ("hit_begin_shot", "hit_add_trace", "hit_snapshot"))
        run_harness("""
#include <cassert>
#define MAXPLAYERS 2
""" + limits + storage + collector + """
int main() {
    int counts[GUARD_HIT_GROUPS], next[GUARD_HIT_GROUPS];
    hit_begin_shot(1);
    hit_add_trace(1, 100, 1);
    hit_add_trace(1, 101, 6);
    hit_add_trace(2, 100, 7);
    hit_add_trace(1, 100, 1);
    for (int i = 0; i < 5; ++i) hit_add_trace(1, 100, 2);
    hit_add_trace(1, 100, 4);
    hit_snapshot(1, 100, counts);
    assert(counts[1] == 2 && counts[2] == 5 && counts[4] == 1);
    assert(counts[6] == 0 && counts[7] == 0);
    hit_snapshot(1, 101, next);
    assert(next[6] == 1 && next[1] == 0);
    hit_snapshot(2, 100, next);
    assert(next[7] == 1 && next[1] == 0);
    hit_begin_shot(1);
    hit_snapshot(1, 100, next);
    for (int n : next) assert(n == 0);
    assert(counts[1] == 2 && counts[2] == 5);
    for (int group = 0; group <= 10; ++group) hit_add_trace(1, 100, group);
    hit_add_trace(1, 100, -1);
    hit_snapshot(1, 100, next);
    for (int i = 0; i < 9; ++i) assert(next[i] == 1);
    assert(next[9] == 3);
    hit_begin_shot(1);
    for (int i = 0; i < GUARD_MAX_TRACES; ++i) hit_add_trace(1, 100, 2);
    hit_snapshot(1, 100, next);
    assert(next[2] == GUARD_MAX_TRACES);
    hit_add_trace(1, 101, 3);
    hit_snapshot(1, 100, next);
    for (int n : next) assert(n == 0);
    hit_begin_shot(1);
    hit_add_trace(1, 100, 5);
    hit_snapshot(1, 100, next);
    assert(next[5] == 1 && next[2] == 0);
}
""", ())
