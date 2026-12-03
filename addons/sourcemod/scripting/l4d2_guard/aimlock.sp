static bool aimlock_skip_player(int client)
{
	if (!is_player_valid(client)
		|| IsFakeClient(client)
		|| !IsPlayerAlive(client)
		|| L4D_GetClientTeam(client) < L4DTeam_Survivor
		|| GetGameTime() - playerinfo_time_teleported[client] < 2.0 /* Player recently teleported. */
		|| skip_due_to_loss(client)
		|| playerinfo_banned_flags[client][CHEAT_AIMLOCK]) /* Already banned/logged. */
		return true;

	return false;
}

static bool aimlock_skip_target(int client, int target, L4DTeam clientTeam)
{
	if (client == target || !is_player_valid(target) || !IsPlayerAlive(target))
		return true;

	L4DTeam targetTeam = L4D_GetClientTeam(target);
	return targetTeam == clientTeam || targetTeam < L4DTeam_Survivor
		|| GetGameTime() - playerinfo_time_teleported[target] < 2.0;
}

/* Only the common currently in the survivor's sights is a candidate. */
static int aimlock_common_target(int client)
{
	if (!(g_cvCommonInfectedFlags.IntValue & Common_Aimlock) || L4D_GetClientTeam(client) != L4DTeam_Survivor)
		return -1;

	int target = GetClientAimTarget(client, false);
	if (!is_common_infected(target) || GetEntProp(target, Prop_Data, "m_iHealth") <= 0)
		return -1;

	return target;
}

static bool aimlock_check_common(int client, int target, float eyes[3], float point[3])
{
	get_common_aim_point(target, point);

	if (GetVectorDistance(eyes, point) < 300.0)
		return false;

	static float nextLog[MAXPLAYERS + 1];
	if (g_Log.bEnabled(Debug_Aimlock) && GetEngineTime() >= nextLog[client]) {
		LogDebug(Debug_Aimlock, "aimlock", "event=target_checked userid=%d target=common", GetClientUserId(client));
		nextLog[client] = GetEngineTime() + 10.0;
	}
	aimlock_evaluated[GuardTarget_Common]++;
	return is_aimlocking(client, eyes, point);
}

public Action timer_check_aimlock(Handle timer)
{
	float pos[3], pos2[3];
	int players_processed = 0;
	bool detected_aimlock[MAXPLAYERS + 1];
	L4D2GuardTarget lockTarget[MAXPLAYERS + 1];
	float playerPos[MAXPLAYERS + 1][3], targetPos[MAXPLAYERS + 1][3];

	if (!g_cvEnabled.BoolValue || !g_cvAimlock.IntValue)
		return Plugin_Continue;

	for (int client = 1; client <= MaxClients; client++) {
		detected_aimlock[client] = false;

		/* Don't process more than 5 players.
		 * Note: Don't use a "break" statement here!
		 * We need to set detected_aimlock[...] to false
		 * on every single player!
		 * This will then also serve as a "is_player_valid()"
		 * for players who need to be detected for Aimlock. */
		if (g_cvAimlockLight.BoolValue && players_processed >= 5)
			continue;

		if (aimlock_skip_player(client))
			continue;

		int common = aimlock_common_target(client);
		if (g_cvAimlockLight.BoolValue && !l4d2_guard_is_player_in_aimlock_que(client)) {
			if (common == -1)
				continue;
			l4d2_guard_aimlock_light_test(client);
			if (!l4d2_guard_is_player_in_aimlock_que(client))
				continue;
		}

		GetClientEyePosition(client, pos);
		L4DTeam clientTeam = L4D_GetClientTeam(client);

		players_processed++;

		bool process = true;
		for (int target = 1; process && target <= MaxClients; target++) {
			if (aimlock_skip_target(client, target, clientTeam))
				continue;

			GetClientEyePosition(target, pos2);

			/* Too close to an enemy, don't report aimlock
			 * detections and stop processing this player. */
			if (GetVectorDistance(pos, pos2) < 300.0) {
				detected_aimlock[client] = false;
				process = false;
				continue;
			}

			/* Player has already been detected of using aimlock,
			 * don't check for aimlock again, only check
			 * if the player is too close to other enemies. */
			if (detected_aimlock[client])
				continue;

			L4D2GuardTarget category = clientTeam == L4DTeam_Survivor ? GuardTarget_Special : GuardTarget_Survivor;
			aimlock_evaluated[category]++;
			if (is_aimlocking(client, pos, pos2)) {
				detected_aimlock[client] = true;
				lockTarget[client] = category;
				targetPos[client] = pos2;
			}
		}
		if (process && !detected_aimlock[client] && common != -1) {
			detected_aimlock[client] = aimlock_check_common(client, common, pos, targetPos[client]);
			lockTarget[client] = GuardTarget_Common;
		}
		if (detected_aimlock[client])
			playerPos[client] = pos;
	}

	for (int i = 1; i <= MaxClients; i++) {
		if (detected_aimlock[i]) {
			aimlock_flagged[lockTarget[i]]++;
			l4d2_guard_detected_aimlock(i, lockTarget[i], playerPos[i], targetPos[i]);
		}
	}

	return Plugin_Continue;
}

static bool is_aimlocking(int client, float pos[3], float pos2[3])
{
	float ideal[3], lang[3], ang[3];
	float laimdist, aimdist;
	int lock = 0;
	int ind;

	aim_at_point(pos, pos2, ideal);

	ind = playerinfo_index[client];
	for (int i = 0; i < time_to_ticks(0.5 + 0.1); i++) {
		if (ind < 0)
			ind += CMD_LENGTH;

		/* Only process aimlock time. */
		if (GetGameTime() - playerinfo_time_usercmd[client][ind] < 0.5 + 0.1) {
			get_player_log_angles(client, ind, false, ang);
			laimdist = angle_delta(ang, ideal);

			if (i) {
				if (aimdist < 5.0)
					lock++;
				else
					lock = 0;

				if (aimdist < laimdist * 0.1
					&& angle_delta(ang, lang) > 20.0
					&& lock > time_to_ticks(0.1))
					return true;
			}

			lang = ang;
			aimdist = laimdist;
		}

		ind--;
	}

	return false;
}

static void l4d2_guard_detected_aimlock(int client, L4D2GuardTarget target, const float playerPos[3], const float targetPos[3])
{
	if (playerinfo_banned_flags[client][CHEAT_AIMLOCK])
		return;

	/* Suspicions reset after 3 minutes.
	 * This means you need to get two aimlocks within
	 * three minutes of each other to get a single detection. */
	if (GetGameTime() - playerinfo_time_aimlock[client] < 180.0)
		playerinfo_aimlock_sus[client]++;
	else
		playerinfo_aimlock_sus[client] = 1;

	playerinfo_time_aimlock[client] = GetGameTime();

	if (g_Log.bEnabled(Debug_Aimlock))
		LogDebug(Debug_Aimlock, "aimlock", "event=lock_sample userid=%d target=%s samples=%d",
			GetClientUserId(client), aim_target_names[target], playerinfo_aimlock_sus[client]);

	static L4D2GuardTarget firstTarget[MAXPLAYERS + 1];
	static float firstPlayerPos[MAXPLAYERS + 1][3], firstTargetPos[MAXPLAYERS + 1][3];
	if (playerinfo_aimlock_sus[client] < 2) {
		firstTarget[client] = target;
		firstPlayerPos[client] = playerPos;
		firstTargetPos[client] = targetPos;
		return;
	}

	playerinfo_aimlock_sus[client] = 0;

	l4d2_guard_aim_suspicion_note_detection(client);

	int serverTick = GetGameTickCount();
	char sDetails[512];
	char weapon[72], map[PLATFORM_MAX_PATH];
	GetCurrentMap(map, sizeof(map));
	if (!GetClientWeapon(client, weapon, sizeof(weapon)) || !weapon[0])
		strcopy(weapon, sizeof(weapon), "unknown");
	FormatEx(sDetails, sizeof(sDetails), "Detection: %d | ServerTick: %d | FirstTarget: %s | Target: %s | ActiveWeapon: %s | FirstPlayerPos: (%.0f,%.0f,%.0f) | FirstTargetPos: (%.0f,%.0f,%.0f) | PlayerPos: (%.0f,%.0f,%.0f) | TargetPos: (%.0f,%.0f,%.0f) | Map: %s",
		playerinfo_aimlock[client], serverTick, aim_target_names[firstTarget[client]], aim_target_names[target], weapon,
		firstPlayerPos[client][0], firstPlayerPos[client][1], firstPlayerPos[client][2],
		firstTargetPos[client][0], firstTargetPos[client][1], firstTargetPos[client][2],
		playerPos[0], playerPos[1], playerPos[2], targetPos[0], targetPos[1], targetPos[2], map);


	/* Don't log the first detection. */
	int detections = l4d2_guard_aim_suspicion_add_detection(client, CHEAT_AIMLOCK);
	playerinfo_aimlock[client] = detections;
	if (g_Log.bEnabled(Debug_Aimlock))
		LogDebug(Debug_Aimlock, "aimlock", "event=suspicion client=%d count=%d threshold=%d",
			client, detections, g_cvAimlock.IntValue);
	L4D2GuardDetectionContext context;
	strcopy(context.map, sizeof(context.map), map);
	strcopy(context.weapon, sizeof(context.weapon), weapon);
	context.target = target;
	context.playerPos = playerPos;
	context.targetPos = targetPos;
	context.firstTarget = firstTarget[client];
	context.firstPlayerPos = firstPlayerPos[client];
	context.firstTargetPos = firstTargetPos[client];
	L4D2Guard_EmitDetection(client, CHEAT_AIMLOCK, sDetails, context, serverTick);
	if (detections < 2)
		return;
	else
		l4d2_guard_aim_tracking_start(client, CHEAT_AIMLOCK);

	if (g_cvCheatWarning.BoolValue)
		l4d2_guard_warn_admins(client, CHEAT_AIMLOCK, playerinfo_aimlock[client]);

	if (g_cvLog.BoolValue) {
		KeyValues record = l4d2_guard_log_setup_client(client, "aimlock");
		if (record != null) {
			record.SetNum("server_tick", serverTick);
			record.SetString("first_target", aim_target_names[firstTarget[client]]);
			record.SetString("target", aim_target_names[target]);
			record.SetVector("first_player_pos", firstPlayerPos[client]);
			record.SetVector("first_target_pos", firstTargetPos[client]);
			record.SetString("map", map);
			record.SetString("weapon", weapon);
			record.SetVector("player_pos", playerPos);
			record.SetVector("target_pos", targetPos);
		}
		Format(line_buffer, sizeof(line_buffer),
			"%s is suspected of using an aimlock (%s).",
			line_buffer, sDetails);

		l4d2_guard_log(true, record);

		if (g_cvLogExtra.IntValue == 2)
			l4d2_guard_log_extra(client);
	}
	L4D2Guard_EmitAudit(client, "aimlock", playerinfo_aimlock[client]);

	int banThreshold = g_cvAimlock.IntValue;
	if (banThreshold > 1 && playerinfo_aimlock[client] >= banThreshold
		&& playerinfo_aimlock[client] >= AIMLOCK_BAN_MIN) {
		playerinfo_banned_flags[client][CHEAT_AIMLOCK] = true;

		if (g_cvLog.BoolValue) {
			KeyValues record = l4d2_guard_log_setup_client(client, "aimlock_threshold");
			Format(line_buffer, sizeof(line_buffer),
				"%s reached the Aimlock ban threshold.", line_buffer);

			l4d2_guard_log(true, record);

			if (g_cvLogExtra.IntValue)
				l4d2_guard_log_extra(client);
		}
		l4d2_guard_ban_and_audit(client, CHEAT_AIMLOCK, "aimlock");
	}
}

void l4d2_guard_aimlock_light_test(int client)
{
	int ind;
	float lastang[3], ang[3];

	/* Player recently teleported, spawned or taunted. Ignore. */
	if (GetGameTime() - playerinfo_time_teleported[client] < 3.0)
		return;

	ind = playerinfo_index[client];
	for (int i = 0; i < time_to_ticks(0.5); i++) {
		if (ind < 0)
			ind += CMD_LENGTH;

		get_player_log_angles(client, ind, false, ang);

		if (i) {
			/* This player has a somewhat big delta,
			 * test this player for aimlock for 200 seconds.
			 * Even if we end up flagging more than 5 players
			 * for this, that's fine as only 5 players
			 * can be processed in the aimlock check timer. */
			if (angle_delta(lastang, ang) > 20.0) {
				playerinfo_time_process_aimlock[client] = GetGameTime() + 200.0;
				return;
			}
		}

		lastang = ang;
		ind--;
	}
}

static bool l4d2_guard_is_player_in_aimlock_que(int client)
{
	/* Test for aimlock on players who: */
	return (GetGameTime() < playerinfo_time_process_aimlock[client] /* Are in the que. */
		|| playerinfo_aimlock[client] /* Already has a detection. */
		|| l4d2_guard_aimbot_get_client_detections(client) > 1 /* Already have been detected for aimbot twice. */
		|| GetClientTime(client) < 240.0 /* Client just joined the game. */
		|| (GetGameTime() - playerinfo_time_aimlock[client] < 180.0
			&& playerinfo_time_aimlock[client] > 1.0)); /* Had one aimlock the past three minutes. */
}

public Action timer_decrement_aimlock(Handle timer, DataPack pack)
{
	l4d2_guard_aim_suspicion_legacy_timer_expired(pack, CHEAT_AIMLOCK);
	return Plugin_Continue;
}
