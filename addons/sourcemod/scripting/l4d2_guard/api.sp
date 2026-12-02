#define L4D2_GUARD_DETECTION_HISTORY 256

Handle g_L4D2GuardDetectionForward;
Handle g_L4D2GuardTrackingForward;
Handle g_L4D2GuardBanForward;
int g_L4D2GuardNextNotificationId;
static int g_DetectionIds[L4D2_GUARD_DETECTION_HISTORY];
static L4D2GuardDetectionDetails g_DetectionDetails[L4D2_GUARD_DETECTION_HISTORY];

void L4D2Guard_CreateForwards()
{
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

void L4D2Guard_EmitDetection(int client, int cheat, const char[] details)
{
	if (g_L4D2GuardDetectionForward == null || !is_player_valid(client) || IsFakeClient(client))
		return;
	int accountId = GetSteamAccountID(client);
	if (accountId == 0)
		return;

	int detectionId = ++g_L4D2GuardNextNotificationId;
	int slot = detectionId & (L4D2_GUARD_DETECTION_HISTORY - 1);
	g_DetectionIds[slot] = detectionId;
	g_DetectionDetails[slot].trackingId = L4D2Guard_FindTrackingId(accountId, cheat, true);
	g_DetectionDetails[slot].serverTick = GetGameTickCount();
	strcopy(g_DetectionDetails[slot].details, sizeof(g_DetectionDetails[].details), details);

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

public int Native_L4D2GuardGetDetectionDetails(Handle plugin, int numParams)
{
	int detectionId = GetNativeCell(1);
	if (detectionId <= 0 || detectionId > g_L4D2GuardNextNotificationId
		|| g_L4D2GuardNextNotificationId - detectionId >= L4D2_GUARD_DETECTION_HISTORY)
		return false;

	int slot = detectionId & (L4D2_GUARD_DETECTION_HISTORY - 1);
	if (g_DetectionIds[slot] != detectionId)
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
