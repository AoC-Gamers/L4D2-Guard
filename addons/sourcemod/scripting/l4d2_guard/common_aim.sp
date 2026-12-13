// Common kills are observations only. Keep their history outside the sanction counters.
enum struct CommonAimShot
{
	int targetRef;
	int commandIndex;
	int tick;
	float time;
	float direction[3];
}

static CommonAimShot previousCommonShot[MAXPLAYERS + 1];

void common_aim_reset(int client)
{
	previousCommonShot[client].targetRef = INVALID_ENT_REFERENCE;
}

int common_aim_enabled()
{
	int flags = g_cvCommonInfectedFlags.IntValue;
	if (!g_cvAimbot.IntValue)
		flags &= ~Common_Aimbot;
	if (!g_cvAimlock.IntValue)
		flags &= ~Common_Aimlock;
	return flags;
}

// Walk backwards only through the final, uninterrupted alignment with the new target.
// The transition may start at the previous shot, but may never reuse an earlier turn.
static int common_aim_switch(int client, const CommonAimShot previous, const CommonAimShot current,
		float &turn, float &hold)
{
	float elapsed = current.time - previous.time;
	if (previous.targetRef == INVALID_ENT_REFERENCE || previous.targetRef == current.targetRef
		|| elapsed <= 0.0 || elapsed > 1.0 || previous.tick >= current.tick
		|| playerinfo_time_usercmd[client][previous.commandIndex] != previous.time
		|| angle_delta(previous.direction, current.direction) <= 10.0)
		return 0;

	int after = current.commandIndex;
	for (int i = 0; i < CMD_LENGTH - 1 && after != previous.commandIndex; i++) {
		int before = (after + CMD_LENGTH - 1) % CMD_LENGTH;
		float afterError = angle_delta(playerinfo_angles[client][after], current.direction);
		hold = current.time - playerinfo_time_usercmd[client][after];
		if (afterError > 5.0 || hold > 0.5 || playerinfo_time_usercmd[client][before] < previous.time)
			break;

		float beforeError = angle_delta(playerinfo_angles[client][before], current.direction);
		if (beforeError > 5.0) {
			turn = angle_delta(playerinfo_angles[client][before], playerinfo_angles[client][after]);
			if (angle_delta(playerinfo_angles[client][before], previous.direction) > 5.0
				|| turn <= 10.0 || afterError >= beforeError * 0.2)
				break;

			int signals = Common_Aimbot;
			if (turn > 20.0 && afterError < beforeError * 0.1 && hold > 0.1)
				signals |= Common_Aimlock;
			return signals;
		}
		after = before;
	}
	return 0;
}

void common_aim_observe_kill(int client, int victim, int shot, const float eyes[3], const char[] weapon)
{
	int flags = common_aim_enabled();
	float point[3];
	get_common_aim_point(victim, point);
	CommonAimShot current;
	current.commandIndex = shot;
	current.tick = GetGameTickCount();
	current.time = playerinfo_time_usercmd[client][shot];
	current.targetRef = EntIndexToEntRef(victim);
	aim_at_point(eyes, point, current.direction);
	if (current.time - playerinfo_time_teleported[client] < 2.0 || skip_due_to_loss(client)
		|| angle_delta(playerinfo_angles[client][shot], current.direction) > 5.0) {
		common_aim_reset(client);
		return;
	}

	CommonAimShot previous;
	previous = previousCommonShot[client];
	previousCommonShot[client] = current;
	if (flags & Common_Aimbot)
		aimbot_evaluated[GuardTarget_Common]++;
	if (flags & Common_Aimlock)
		aimlock_evaluated[GuardTarget_Common]++;

	float turn, hold;
	int signals = flags & common_aim_switch(client, previous, current, turn, hold);
	if (!signals)
		return;
	if (signals & Common_Aimbot)
		aimbot_flagged[GuardTarget_Common]++;
	if (signals & Common_Aimlock)
		aimlock_flagged[GuardTarget_Common]++;
	if (!g_cvLog.BoolValue)
		return;

	char map[PLATFORM_MAX_PATH];
	GetCurrentMap(map, sizeof(map));
	float elapsed = current.time - previous.time;
	KeyValues record = l4d2_guard_log_setup_client(client, "common_aim_observation");
	if (record != null) {
		record.SetString("map", map);
		record.SetString("weapon", weapon);
		record.SetNum("aimbot_snap", (signals & Common_Aimbot) != 0);
		record.SetNum("aimlock", (signals & Common_Aimlock) != 0);
		record.SetNum("previous_target_ref", previous.targetRef);
		record.SetNum("target_ref", current.targetRef);
		record.SetNum("previous_shot_tick", previous.tick);
		record.SetNum("shot_tick", current.tick);
		record.SetFloat("turn_degrees", turn);
		record.SetFloat("shot_interval", elapsed);
		record.SetFloat("hold_seconds", hold);
	}
	Format(line_buffer, sizeof(line_buffer), "%s [Common aim observation] Map=%s Weapon=%s AimbotSnap=%d Aimlock=%d Targets=%d->%d ShotTicks=%d->%d Turn=%.1f Interval=%.3f Hold=%.3f",
		line_buffer, map, weapon, (signals & Common_Aimbot) != 0, (signals & Common_Aimlock) != 0,
		previous.targetRef, current.targetRef, previous.tick, current.tick, turn, elapsed, hold);
	int counts[GUARD_HIT_GROUPS];
	hit_snapshot(client, current.targetRef, counts);
	hit_append_log(record, counts);
	l4d2_guard_log(true, record);
}
