#define L4D2_GUARD_DETECTION_HISTORY 256

GlobalForward g_AuditForward;
Handle g_L4D2GuardDetectionForward;
Handle g_L4D2GuardTrackingForward;
Handle g_L4D2GuardBanForward;
int g_L4D2GuardNextNotificationId;
static int g_DetectionIds[L4D2_GUARD_DETECTION_HISTORY];
static L4D2GuardDetectionDetails g_DetectionDetails[L4D2_GUARD_DETECTION_HISTORY];

static char g_DetectionEvidence[L4D2_GUARD_DETECTION_HISTORY][L4D2_GUARD_EVIDENCE_LENGTH];
static L4D2GuardDetectionContext g_DetectionContexts[L4D2_GUARD_DETECTION_HISTORY];

void L4D2Guard_CreateForwards()
{
	g_AuditForward = new GlobalForward("L4D2Guard_OnAudit", ET_Ignore, Param_Cell, Param_String, Param_Cell,
		Param_Float, Param_Float, Param_Array, Param_String);
	g_L4D2GuardDetectionForward = CreateGlobalForward("L4D2Guard_OnDetection", ET_Ignore,
		Param_Cell, Param_Cell, Param_Cell, Param_Cell);
	g_L4D2GuardTrackingForward = CreateGlobalForward("L4D2Guard_OnTrackingChanged", ET_Ignore,
		Param_Cell, Param_Cell, Param_Cell, Param_Cell, Param_Cell);
	g_L4D2GuardBanForward = CreateGlobalForward("L4D2Guard_OnBanRequested", ET_Ignore,
		Param_Cell, Param_Cell, Param_Cell, Param_Cell, Param_Cell, Param_Cell, Param_String);
}

static L4D2GuardDetection L4D2Guard_AimDetection(int cheat)
{
	return cheat == CHEAT_AIMBOT ? Detection_Aimbot : Detection_Aimlock;
}

int L4D2Guard_FindTrackingId(int accountId, int cheat, bool includeOpening)
{
	int index = l4d2_guard_aim_suspicion_find_record(accountId, cheat);
	if (index == -1)
		return 0;

	AimSuspicionRecord record;
	aim_suspicion_records.GetArray(index, record, sizeof(record));
	if (record.tracking || (includeOpening && record.detections >= 2))
		return record.generation;

	return 0;
}

void L4D2Guard_EmitDetection(int client, int cheat, const char[] details, const L4D2GuardDetectionContext context, int serverTick,
		L4D2ZombieClassType infectedClass, L4D2ZombieClassType firstClass = L4D2ZombieClass_None,
		const int counts[GUARD_HIT_GROUPS] = {0, ...})
{
	if (g_L4D2GuardDetectionForward == null || !is_player_valid(client) || IsFakeClient(client))
		return;
	int accountId = GetSteamAccountID(client);
	if (accountId == 0)
		return;

	int detectionId = ++g_L4D2GuardNextNotificationId;
	int slot = detectionId & (L4D2_GUARD_DETECTION_HISTORY - 1);
	g_DetectionIds[slot] = detectionId;
	g_DetectionContexts[slot] = context;
	g_DetectionContexts[slot].accountId = accountId;
	g_DetectionContexts[slot].detection = L4D2Guard_AimDetection(cheat);
	GetClientAuthId(client, AuthId_SteamID64, g_DetectionContexts[slot].steamId64, sizeof(g_DetectionContexts[].steamId64));
	g_DetectionDetails[slot].trackingId = L4D2Guard_FindTrackingId(accountId, cheat, true);
	g_DetectionDetails[slot].serverTick = serverTick;
	strcopy(g_DetectionDetails[slot].details, sizeof(g_DetectionDetails[].details), details);

	// Only constants, normalized class names and bounded integers cross this API.
	char name[L4D2_GUARD_CLASS_LENGTH];
	int offset = FormatEx(g_DetectionEvidence[slot], L4D2_GUARD_EVIDENCE_LENGTH,
		"{\"target\":\"%s\"", aim_target_names[context.target]);
	aim_class_name(infectedClass, name, sizeof(name));
	if (name[0])
		offset += FormatEx(g_DetectionEvidence[slot][offset], L4D2_GUARD_EVIDENCE_LENGTH - offset,
			",\"infected_class\":\"%s\"", name);
	if (cheat == CHEAT_AIMBOT) {
		char hits[L4D2_GUARD_HITS_LENGTH];
		int total = hit_format(counts, hits, sizeof(hits));
		offset += FormatEx(g_DetectionEvidence[slot][offset], L4D2_GUARD_EVIDENCE_LENGTH - offset,
			",\"headshot\":%s", context.headshot ? "true" : "false");
		if (total)
			offset += FormatEx(g_DetectionEvidence[slot][offset], L4D2_GUARD_EVIDENCE_LENGTH - offset,
				",\"hit_count\":%d,\"hitgroups\":%s", total, hits);
	} else {
		offset += FormatEx(g_DetectionEvidence[slot][offset], L4D2_GUARD_EVIDENCE_LENGTH - offset,
			",\"first_target\":\"%s\"", aim_target_names[context.firstTarget]);
		aim_class_name(firstClass, name, sizeof(name));
		if (name[0])
			offset += FormatEx(g_DetectionEvidence[slot][offset], L4D2_GUARD_EVIDENCE_LENGTH - offset,
				",\"first_infected_class\":\"%s\"", name);
	}
	strcopy(g_DetectionEvidence[slot][offset], L4D2_GUARD_EVIDENCE_LENGTH - offset, "}");

	Call_StartForward(g_L4D2GuardDetectionForward);
	Call_PushCell(client);
	Call_PushCell(accountId);
	Call_PushCell(L4D2Guard_AimDetection(cheat));
	Call_PushCell(detectionId);
	Call_Finish();
}

void L4D2Guard_EmitTracking(int client, const AimSuspicionRecord record, L4D2GuardTrackingChange change)
{
	if (g_L4D2GuardTrackingForward == null)
		return;

	L4D2GuardDetection detection = L4D2Guard_AimDetection(record.cheat);
	LogDebug(Debug_Tracking, "tracking", "event=tracking_changed client=%d tracking_id=%d detector=%d change=%d",
		client, record.generation, detection, change);

	Call_StartForward(g_L4D2GuardTrackingForward);
	Call_PushCell(client);
	Call_PushCell(record.accountId);
	Call_PushCell(detection);
	Call_PushCell(record.generation);
	Call_PushCell(change);
	Call_Finish();
}

void L4D2Guard_EmitBanRequested(int client, int cheat, int minutes, const char[] reason)
{
	if (g_L4D2GuardBanForward == null || !is_player_valid(client) || IsFakeClient(client))
		return;
	int accountId = GetSteamAccountID(client);
	if (accountId == 0)
		return;

	Call_StartForward(g_L4D2GuardBanForward);
	Call_PushCell(client);
	Call_PushCell(accountId);
	Call_PushCell(L4D2Guard_AimDetection(cheat));
	Call_PushCell(++g_L4D2GuardNextNotificationId);
	Call_PushCell(L4D2Guard_FindTrackingId(accountId, cheat, false));
	Call_PushCell(minutes);
	Call_PushString(reason);
	Call_Finish();
}

static int detection_history_slot(int detectionId)
{
	if (detectionId <= 0 || detectionId > g_L4D2GuardNextNotificationId
		|| g_L4D2GuardNextNotificationId - detectionId >= L4D2_GUARD_DETECTION_HISTORY)
		return -1;

	int slot = detectionId & (L4D2_GUARD_DETECTION_HISTORY - 1);
	if (g_DetectionIds[slot] != detectionId)
		return -1;

	return slot;
}

public int Native_L4D2GuardGetDetectionEvidence(Handle plugin, int numParams)
{
	int slot = detection_history_slot(GetNativeCell(1));
	if (slot == -1 || GetNativeCell(3) <= strlen(g_DetectionEvidence[slot]))
		return false;
	SetNativeString(2, g_DetectionEvidence[slot], GetNativeCell(3));
	return true;
}

public int Native_L4D2GuardGetDetectionContext(Handle plugin, int numParams)
{
	int slot = detection_history_slot(GetNativeCell(1));
	if (slot == -1)
		return false;
	SetNativeArray(2, g_DetectionContexts[slot], sizeof(L4D2GuardDetectionContext));
	return true;
}

public int Native_L4D2GuardGetDetectionDetails(Handle plugin, int numParams)
{
	int slot = detection_history_slot(GetNativeCell(1));
	if (slot == -1)
		return false;
	SetNativeArray(2, g_DetectionDetails[slot], sizeof(L4D2GuardDetectionDetails));
	return true;
}

public int Native_L4D2GuardGetTrackingSnapshot(Handle plugin, int numParams)
{
	ArrayList snapshot = view_as<ArrayList>(GetNativeCell(1));
	if (aim_suspicion_records == null || snapshot == null || snapshot.BlockSize != sizeof(L4D2GuardTracking))
		return -1;

	snapshot.Clear();
	AimSuspicionRecord record;
	L4D2GuardTracking row;
	for (int index = 0; index < aim_suspicion_records.Length; index++) {
		aim_suspicion_records.GetArray(index, record, sizeof(record));
		if (!record.tracking)
			continue;

		row.trackingId = record.generation;
		row.accountId = record.accountId;
		row.client = l4d2_guard_aim_suspicion_find_client(record.accountId);
		row.detection = L4D2Guard_AimDetection(record.cheat);
		snapshot.PushArray(row, sizeof(row));
	}
	return snapshot.Length;
}

// Scope the optional metadata to the synchronous forward, including nested audits.
static int auditClient;
static int auditHitCounts[GUARD_HIT_GROUPS];
static L4D2ZombieClassType auditClass, auditFirstClass;

public int Native_L4D2GuardGetAuditInfectedClass(Handle plugin, int numParams)
{
	int length = GetNativeCell(3);
	if (length < 1)
		return false;
	char name[L4D2_GUARD_CLASS_LENGTH];
	if (auditClient && GetNativeCell(1) == auditClient)
		aim_class_name(GetNativeCell(4) ? auditFirstClass : auditClass, name, sizeof(name));
	if (strlen(name) >= length)
		name[0] = 0;
	SetNativeString(2, name, length);
	return name[0] != 0;
}

public int Native_L4D2GuardGetAuditHits(Handle plugin, int numParams)
{
	if (!auditClient || GetNativeCell(1) != auditClient)
		return 0;

	char json[L4D2_GUARD_HITS_LENGTH];
	int total = hit_format(auditHitCounts, json, sizeof(json));
	if (!total || GetNativeCell(3) <= strlen(json))
		return 0;
	SetNativeString(2, json, GetNativeCell(3));
	return total;
}

void L4D2Guard_EmitAudit(int client, const char[] detector, int disposition, float data1 = 0.0, float data2 = 0.0,
		const int counts[GUARD_HIT_GROUPS] = {0, ...},
		L4D2ZombieClassType infectedClass = L4D2ZombieClass_None,
		L4D2ZombieClassType firstInfectedClass = L4D2ZombieClass_None)
{
	if (g_AuditForward.FunctionCount == 0)
		return;
	float angles[3];
	get_player_log_angles(client, 0, true, angles);
	int previousClient = auditClient;
	L4D2ZombieClassType previousClass = auditClass, previousFirstClass = auditFirstClass;
	auditClass = infectedClass;
	auditFirstClass = firstInfectedClass;
	int previousCounts[GUARD_HIT_GROUPS];
	previousCounts = auditHitCounts;
	auditClient = client;
	auditHitCounts = counts;
	Call_StartForward(g_AuditForward);
	Call_PushCell(client);
	Call_PushString(detector);
	Call_PushCell(disposition);
	Call_PushFloat(data1);
	Call_PushFloat(data2);
	Call_PushArray(angles, sizeof(angles));
	Call_PushString(PLUGIN_VERSION);
	Call_Finish();
	auditClass = previousClass;
	auditFirstClass = previousFirstClass;
	auditClient = previousClient;
	auditHitCounts = previousCounts;
}
