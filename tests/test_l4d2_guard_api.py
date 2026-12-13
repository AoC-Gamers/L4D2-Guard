"""Run dispatch, detail lookup and snapshot against modeled SourceMod state."""
from pathlib import Path
import re
import unittest

from test_startup_print import function, run_harness


SCRIPTING = Path(__file__).resolve().parents[1] / "addons/sourcemod/scripting"


class L4D2GuardApiTests(unittest.TestCase):
    def test_detection_and_ban_order_at_tracking_boundary(self):
        for name in ("aimbot", "aimlock"):
            with self.subTest(detector=name):
                source = (SCRIPTING / f"l4d2_guard/{name}.sp").read_text()
                callback = function(source, f"l4d2_guard_detected_{name}")
                offsets = [
                    callback.index(call) for call in (
                        "l4d2_guard_aim_suspicion_add_detection(",
                        "L4D2Guard_EmitDetection(",
                        "l4d2_guard_aim_tracking_start(",
                    )
                ]
                self.assertEqual(offsets, sorted(offsets))
        stock = (SCRIPTING / "l4d2_guard/stock.sp").read_text()
        callback = function(stock, "l4d2_guard_ban_client", "bool")
        offsets = [
            callback.index(call) for call in (
                "L4D2Guard_EmitBanRequested(",
                "L4D2Guard_RequestBanWithAccess(",
                "l4d2_guard_aim_suspicion_remove_record(",
            )
        ]
        self.assertEqual(offsets, sorted(offsets))

    def test_identity_and_tracking_id_match_between_events_and_snapshot(self):
        source = (SCRIPTING / "l4d2_guard/api.sp").read_text()
        stock = (SCRIPTING / "l4d2_guard/stock.sp").read_text()
        history = re.search(r"^#define L4D2_GUARD_DETECTION_HISTORY \d+$", source, re.M).group()
        callbacks = [
            function(stock, "l4d2_guard_aim_suspicion_find_record", "int"),
            function(stock, "l4d2_guard_aim_suspicion_find_client", "int"),
            function(source, "L4D2Guard_AimDetection", "L4D2GuardDetection"),
            function(source, "L4D2Guard_FindTrackingId", "int"),
            function(source, "L4D2Guard_EmitDetection"),
            function(source, "L4D2Guard_EmitTracking"),
            function(source, "L4D2Guard_EmitBanRequested"),
            function(source, "detection_history_slot", "int"),
            function(source, "Native_L4D2GuardGetDetectionEvidence", "int"),
            function(source, "Native_L4D2GuardGetDetectionContext", "int"),
            function(source, "Native_L4D2GuardGetDetectionDetails", "int"),
            function(source, "Native_L4D2GuardGetTrackingSnapshot", "int"),
        ]
        code = history + "\n" + r'''
#include <cassert>
#include <cstddef>
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>

constexpr int CHEAT_AIMBOT = 5;
enum DebugFlag {Debug_Tracking};
void LogDebug(DebugFlag, const char*, const char*, ...) {}
constexpr int CHEAT_AIMLOCK = 6;
constexpr int MaxClients = 3;
enum L4D2GuardDetection {Detection_Aimbot = 1, Detection_Aimlock = 2};
enum L4D2GuardTrackingChange {Tracking_Started, Tracking_Disconnected = 2};
struct AimSuspicionRecord {
    int accountId;
    int cheat;
    int detections;
    int generation;
    bool tracking;
};
struct L4D2GuardTracking {
    int trackingId;
    int accountId;
    int client;
    L4D2GuardDetection detection;
};
struct L4D2GuardDetectionDetails {
    int trackingId;
    int serverTick;
    char details[512];
};
struct L4D2GuardDetectionContext {
    int accountId;
    L4D2GuardDetection detection;
    char steamId64[32];
    float targetPos[3];
    int target, firstTarget;
    bool headshot;
};
L4D2GuardDetectionContext g_DetectionContexts[L4D2_GUARD_DETECTION_HISTORY], captured;
constexpr int AuthId_SteamID64 = 1;
void GetClientAuthId(int, int, char* value, std::size_t size) { std::snprintf(value, size, "1234"); }
void SetNativeArray(int parameter, const L4D2GuardDetectionContext& row, std::size_t size) {
    assert(parameter == 2 && size == sizeof(row));
    captured = row;
}
int Native_L4D2GuardGetDetectionContext(int, int);
struct Records {
    std::vector<AimSuspicionRecord> rows;
    int Length;
    void GetArray(int index, AimSuspicionRecord& record, std::size_t) { record = rows.at(index); }
};
struct Snapshot {
    std::vector<L4D2GuardTracking> rows;
    int Length = 0;
    std::size_t BlockSize = sizeof(L4D2GuardTracking);
    void Clear() { rows.clear(); Length = 0; }
    void PushArray(const L4D2GuardTracking& row, std::size_t size) {
        assert(size == BlockSize);
        rows.push_back(row);
        ++Length;
    }
};
Records records;
Records* aim_suspicion_records = &records;
Snapshot* destination;
using Handle = int;
int detectionForward = 1, trackingForward = 2, banForward = 3;
int* g_L4D2GuardDetectionForward = &detectionForward;
int* g_L4D2GuardTrackingForward = &trackingForward;
int* g_L4D2GuardBanForward = &banForward;
int g_L4D2GuardNextNotificationId = 0;
int g_DetectionIds[L4D2_GUARD_DETECTION_HISTORY];
L4D2GuardDetectionDetails g_DetectionDetails[L4D2_GUARD_DETECTION_HISTORY];
L4D2GuardDetectionDetails detailsDuringForward{};
L4D2GuardDetectionDetails* detailDestination = nullptr;
int queriedDetectionId = 0;
constexpr int L4D2_GUARD_EVIDENCE_LENGTH = 320, L4D2_GUARD_HITS_LENGTH = 192, L4D2_GUARD_CLASS_LENGTH = 16;
char g_DetectionEvidence[L4D2_GUARD_DETECTION_HISTORY][L4D2_GUARD_EVIDENCE_LENGTH];
const char* aim_target_names[] = {"common","special"};
using L4D2ZombieClassType = int;
constexpr int L4D2ZombieClass_None = 0;
#define FormatEx std::snprintf
void aim_class_name(int id, char* name, int size) { std::snprintf(name,size,"%s",id == 2 ? "tank" : id ? "hunter" : ""); }
int hit_format(const int* counts, char* hits, int size) {
    if (!counts) return 0;
    std::snprintf(hits,size,"{\"head\":%d}",counts[1]); return counts[1];
}
int GetNativeCell(int parameter) { return parameter == 3 ? L4D2_GUARD_EVIDENCE_LENGTH : queriedDetectionId; }
std::string evidence;
int Native_L4D2GuardGetDetectionEvidence(int,int);
void SetNativeString(int, const char* value, int) { evidence=value; }
void SetNativeArray(int parameter, const L4D2GuardDetectionDetails& row, std::size_t size) {
    assert(parameter == 2 && size == sizeof(row) && detailDestination);
    *detailDestination = row;
}
void strcopy(char* destination, std::size_t length, const char* source) {
    std::snprintf(destination, length, "%s", source);
}
int Native_L4D2GuardGetDetectionDetails(Handle, int);
bool queryDetection(int detectionId, L4D2GuardDetectionDetails& result) {
    queriedDetectionId = detectionId;
    detailDestination = &result;
    return Native_L4D2GuardGetDetectionDetails(0, 2);
}
int accounts[] = {0, -147, 42, 0};
bool is_player_valid(int client) { return client >= 1 && client <= MaxClients; }
bool IsFakeClient(int client) { return client == 3; }
int GetSteamAccountID(int client) { return accounts[client]; }
struct Notification {
    int kind;
    std::vector<int> cells;
    std::string text;
};
std::vector<Notification> notifications;
void Call_StartForward(const int* kind) { notifications.push_back({*kind, {}, {}}); }
void Call_PushCell(int cell) { notifications.back().cells.push_back(cell); }
void Call_PushString(const char* value) { notifications.back().text = value; }
void Call_Finish() {
    if (notifications.back().kind == detectionForward) {
        assert(notifications.back().cells.size() == 4);
        assert(queryDetection(notifications.back().cells.at(3), detailsDuringForward));
        assert(Native_L4D2GuardGetDetectionContext(0, 2));
        assert(Native_L4D2GuardGetDetectionEvidence(0, 3));
        assert(captured.accountId == notifications.back().cells[1]);
        assert(captured.detection == notifications.back().cells[2]);
    }
}
''' + "\n".join(callbacks) + r'''
int main() {
    L4D2GuardDetectionContext sample{};
    sample.targetPos[0] = 250.5f;
    records = {{{-147, CHEAT_AIMBOT, 1, 41, false},
                {-147, CHEAT_AIMLOCK, 2, 42, true}}, 2};
    L4D2Guard_EmitDetection(3, CHEAT_AIMBOT, "unavailable", sample, 1234);
    assert(notifications.empty());
    sample.target=1;
    int counts[10]={0,2};
    L4D2Guard_EmitDetection(1, CHEAT_AIMBOT, "first signal", sample, 1234, 1, 0, counts);
    assert(evidence==R"({"target":"special","infected_class":"hunter","headshot":false,"hit_count":2,"hitgroups":{"head":2}})");
    assert((notifications.back().cells == std::vector<int>{1, -147, 1, 1}));
    assert(notifications.back().kind == detectionForward && notifications.back().text.empty());
    assert(detailsDuringForward.trackingId == 0 && detailsDuringForward.serverTick == 1234);
    assert(std::string(detailsDuringForward.details) == "first signal");

    assert(captured.targetPos[0] == 250.5f);
    sample.targetPos[0] = 101;
    auto& aimbot = records.rows[0];
    aimbot.detections = 2;
    L4D2Guard_EmitDetection(1, CHEAT_AIMBOT, "opens tracking", sample, 5678);
    assert((notifications.back().cells == std::vector<int>{1, -147, 1, 2}));
    assert(detailsDuringForward.trackingId == 41 && detailsDuringForward.serverTick == 5678);
    assert(std::string(detailsDuringForward.details) == "opens tracking");
    aimbot.tracking = true;
    L4D2Guard_EmitTracking(1, aimbot, Tracking_Started);
    assert((notifications.back().cells == std::vector<int>{1, -147, 1, 41, 0}));

    Snapshot snapshot;
    destination = &snapshot;
    assert(Native_L4D2GuardGetTrackingSnapshot(0, 1) == 2);
    assert(snapshot.rows[0].trackingId == 41 && snapshot.rows[0].client == 1);
    assert(snapshot.rows[1].trackingId == 42 && snapshot.rows[1].detection == Detection_Aimlock);

    accounts[1] = 99;  // A different player occupies the old slot.
    assert(Native_L4D2GuardGetTrackingSnapshot(0, 1) == 2);
    assert(snapshot.rows[0].client == 0 && snapshot.rows[0].accountId == -147);
    accounts[2] = -147;  // The account joins the next chapter in a new slot.
    assert(Native_L4D2GuardGetTrackingSnapshot(0, 1) == 2);
    assert(snapshot.rows[0].client == 2 && snapshot.rows[0].trackingId == 41);

    L4D2Guard_EmitBanRequested(2, CHEAT_AIMBOT, 60, "aimbot");
    assert((notifications.back().cells == std::vector<int>{2, -147, 1, 3, 41, 60}));
    assert(notifications.back().kind == banForward && notifications.back().text == "aimbot");
    aimbot.tracking = false;
    L4D2Guard_EmitTracking(0, aimbot, Tracking_Disconnected);
    assert((notifications.back().cells == std::vector<int>{0, -147, 1, 41, 2}));
    assert(Native_L4D2GuardGetTrackingSnapshot(0, 1) == 1 && snapshot.rows[0].trackingId == 42);

    snapshot.BlockSize = 1;
    assert(Native_L4D2GuardGetTrackingSnapshot(0, 1) == -1 && snapshot.Length == 1);
    destination = nullptr;
    assert(Native_L4D2GuardGetTrackingSnapshot(0, 1) == -1);

    L4D2GuardDetectionDetails result{};
    assert(queryDetection(1, result) && std::string(result.details) == "first signal");
    assert(Native_L4D2GuardGetDetectionContext(0, 2) && captured.targetPos[0] == 250.5f);
    assert(!queryDetection(3, result) && std::string(result.details) == "first signal");
    assert(!Native_L4D2GuardGetDetectionContext(0, 2) && captured.targetPos[0] == 250.5f);
    assert(!queryDetection(0, result) && !queryDetection(-1, result));
    while (g_L4D2GuardNextNotificationId < L4D2_GUARD_DETECTION_HISTORY)
        L4D2Guard_EmitDetection(2, CHEAT_AIMBOT, "later signal", sample, 1234);
    assert(queryDetection(1, result));
    L4D2Guard_EmitDetection(2, CHEAT_AIMBOT, "reused slot", sample, 1234);
    assert(!queryDetection(1, result) && std::string(result.details) == "first signal");
    assert(!Native_L4D2GuardGetDetectionContext(0, 2));
    assert(!Native_L4D2GuardGetDetectionEvidence(0, 3));
    assert(evidence==R"({"target":"special","headshot":false})");
    assert(queryDetection(g_L4D2GuardNextNotificationId, result));
    assert(std::string(result.details) == "reused slot");
    assert(!queryDetection(g_L4D2GuardNextNotificationId + 1, result));
    sample.firstTarget=1;
    L4D2Guard_EmitDetection(2, CHEAT_AIMLOCK, "pair", sample, 1235, 2, 1);
    assert(evidence==R"({"target":"special","infected_class":"tank","first_target":"special","first_infected_class":"hunter"})");
}
'''
        code = code.replace("L4D2ZombieClassType infectedClass,", "L4D2ZombieClassType infectedClass = 0,")
        code = code.replace("const int counts[GUARD_HIT_GROUPS] = {0, ...}", "const int* counts = nullptr")
        code = code.replace("g_DetectionEvidence[slot][offset]", "g_DetectionEvidence[slot] + offset")
        code = code.replace("strlen(g_DetectionEvidence[slot])", "int(strlen(g_DetectionEvidence[slot]))")
        code = code.replace("const char[] details", "const char* details")
        code = code.replace("const char[] reason", "const char* reason")
        code = code.replace("Handle plugin, int numParams", "Handle, int")
        code = code.replace("ArrayList snapshot = view_as<ArrayList>(GetNativeCell(1));",
                            "Snapshot* snapshot = destination;")
        code = code.replace("sizeof(g_DetectionContexts[].steamId64)", "sizeof(g_DetectionContexts[slot].steamId64)")
        code = code.replace("sizeof(g_DetectionDetails[].details)", "sizeof(g_DetectionDetails[slot].details)")
        code = code.replace("snapshot.", "snapshot->", 4)
        code = code.replace("aim_suspicion_records.", "aim_suspicion_records->")
        code = code.replace(" == null", " == nullptr")
        run_harness(code, ())
