static int aimbot_detection[MAXPLAYERS + 1];
static int aimbot_autoshoot[MAXPLAYERS + 1];
static int aimbot_command_tick[MAXPLAYERS + 1];
static L4D2WeaponId aimbot_fired_weapon[MAXPLAYERS + 1];

void aimbot_begin_command(int client, int tick)
{
	aimbot_command_tick[client] = tick;
	aimbot_fired_weapon[client] = L4D2WeaponId_None;
}

public void event_aimbot_weapon_fire(Event event, const char[] name, bool dontBroadcast)
{
	int client = GetClientOfUserId(event.GetInt("userid"));
	if (is_player_valid(client) && !IsFakeClient(client) && aimbot_command_tick[client] == GetGameTickCount()) {
		hit_begin_shot(client);
		aimbot_fired_weapon[client] = view_as<L4D2WeaponId>(event.GetInt("weaponid"));
	}
}

bool aim_has_current_shot(int client)
{
	return aimbot_fired_weapon[client] != L4D2WeaponId_None && aimbot_command_tick[client] == GetGameTickCount();
}

/* Claim at death time so later commands cannot replace the shot. */
static int aim_claim_shot(int client, int tick, L4D2WeaponId weapon)
{
	if (weapon == L4D2WeaponId_None || aimbot_command_tick[client] != tick || aimbot_fired_weapon[client] != weapon)
		return -1;

	aimbot_fired_weapon[client] = L4D2WeaponId_None;
	return playerinfo_index[client];
}

void l4d2_guard_aimbot_reset_client(int client)
{
	common_aim_reset(client);
	aimbot_detection[client] = 0;
	aimbot_autoshoot[client] = 0;
	aimbot_command_tick[client] = -1;
	aimbot_fired_weapon[client] = L4D2WeaponId_None;
}

int l4d2_guard_aimbot_get_client_detections(int client)
{
	return aimbot_detection[client];
}

void l4d2_guard_aimbot_set_client_detections(int client, int detections)
{
	aimbot_detection[client] = detections;
}

public Action event_player_death(Event event, const char[] name, bool dontBroadcast)
{
	int attackerid;
	int attacker;
	int victimid;
	int client;
	
	if (!g_cvEnabled.BoolValue)
		return Plugin_Continue;
	
	attackerid = GetEventInt(event, "attacker", -1);
	attacker = GetClientOfUserId(attackerid);
	victimid = GetEventInt(event, "userid", -1);
	client = GetClientOfUserId(victimid);
	
	bool common = victimid <= 0;
	if (common) {
		if (!common_aim_enabled()
			|| !is_player_valid(attacker) || L4D_GetClientTeam(attacker) != L4DTeam_Survivor)
			return Plugin_Continue;
		client = event.GetInt("entityid");
		if (!is_common_infected(client))
			return Plugin_Continue;
	}
	else if (!is_player_valid(client))
		return Plugin_Continue;

	event_death_shared(attackerid, attacker, client, common, event);

	return Plugin_Continue;
}

void event_death_shared(int userid, int client, int victim, bool common, Event event)
{
	DataPack pack;
	float killpos[3], deathpos[3];
	int skip_snap = 0;

	if (client == victim
		|| !is_player_valid(client)
		/* || !is_player_valid(victim) Already checked. */
		|| IsFakeClient(client)
		|| !IsPlayerAlive(client)
		|| (!common && playerinfo_banned_flags[client][CHEAT_AIMBOT])
		|| GetClientTime(client) < 10.1)
		return;

	if (!common && g_cvAimlockLight.BoolValue)
		l4d2_guard_aimlock_light_test(client);

	if (!common && !g_cvAimbot.IntValue)
		return;

	if (!(event.GetInt("type") & (DMG_BULLET | DMG_BUCKSHOT)))
		return;

	char name[64], weaponName[72];
	event.GetString("weapon", name, sizeof(name));
	if (StrContains(name, "weapon_") == 0)
		strcopy(weaponName, sizeof(weaponName), name);
	else
		FormatEx(weaponName, sizeof(weaponName), "weapon_%s", name);
	int shot = aim_claim_shot(client, GetGameTickCount(), L4D2_GetWeaponIdByWeaponName(weaponName));
	if (shot == -1)
		return;

	GetClientEyePosition(client, killpos);
	if (common) {
		common_aim_observe_kill(client, victim, shot, killpos, weaponName);
		return;
	}
	common_aim_reset(client);
	GetClientEyePosition(victim, deathpos);

	/* Killer and victim are too close to each other, skip some detections. */
	if (GetVectorDistance(killpos, deathpos) < 350.0)
		skip_snap = 1;

	CreateDataTimer(0.5, timer_check_aimbot, pack, TIMER_FLAG_NO_MAPCHANGE);
	pack.WriteCell(userid);
	L4D2GuardTarget target;
	switch (L4D_GetClientTeam(victim)) {
		case L4DTeam_Infected: target = GuardTarget_Special;
		case L4DTeam_Survivor: target = GuardTarget_Survivor;
		default: target = GuardTarget_Other;
	}
	pack.WriteCell(target);
	pack.WriteCell(skip_snap);
	pack.WriteCell(shot);
	pack.WriteFloat(playerinfo_time_usercmd[client][shot]);
	pack.WriteFloat(killpos[0]);
	pack.WriteFloat(killpos[1]);
	pack.WriteFloat(killpos[2]);
	pack.WriteFloat(deathpos[0]);
	pack.WriteFloat(deathpos[1]);
	pack.WriteFloat(deathpos[2]);
	pack.WriteString(weaponName);
	pack.WriteCell(event.GetBool("headshot"));
	int counts[GUARD_HIT_GROUPS];
	hit_snapshot(client, EntIndexToEntRef(victim), counts);
	pack.WriteCellArray(counts, sizeof(counts));
	pack.WriteCell(aim_infected_class(victim));
}

public Action timer_check_aimbot(Handle timer, DataPack pack)
{
	int ind;
	int client;
	int shotindex = -1;
	int detected = 0;
	float delta = 0.0;
	float tdelta = 0.0;
	float total_delta = 0.0;
	float aimdist, laimdist;
	float ideal[3], ang[3], lang[3];
	float killpos[3], deathpos[3];
	bool skip_snap = false;
	bool skip_autoshoot = false;
	bool skip_repeat = false;

	pack.Reset();
	client = GetClientOfUserId(pack.ReadCell());
	L4D2GuardTarget target = view_as<L4D2GuardTarget>(pack.ReadCell());
	if (!g_cvEnabled.BoolValue || !g_cvAimbot.IntValue)
		return Plugin_Continue;
	skip_snap = pack.ReadCell();
	shotindex = pack.ReadCell();
	float shotTime = pack.ReadFloat();
	killpos[0] = pack.ReadFloat();
	killpos[1] = pack.ReadFloat();
	killpos[2] = pack.ReadFloat();
	deathpos[0] = pack.ReadFloat();
	deathpos[1] = pack.ReadFloat();
	deathpos[2] = pack.ReadFloat();

	if (!is_player_valid(client) || playerinfo_time_usercmd[client][shotindex] != shotTime)
		return Plugin_Continue;

	if (playerinfo_index[client] == shotindex) {
		skip_autoshoot = true;
		skip_repeat = true;
	}

	/* Skip repeat detections if players are too close to each other. */
	if (skip_snap)
		skip_repeat = true;

	/* Player taunted within 0.5 seconds
	 * of taking a shot leading to a kill.
	 * Ignore snap detections. */
	if (-0.1 < playerinfo_time_usercmd[client][shotindex] - playerinfo_time_teleported[client] < 0.5 + 0.1)
		skip_snap = true;

	/* Aimsnap and total delta test. */
	if (skip_snap == false) {
		aim_at_point(killpos, deathpos, ideal);

		ind = shotindex;
		/* Check angle history 0.5 seconds prior to a shot. */
		for (int i = 0; i < time_to_ticks(0.5); i++) {
			if (ind < 0)
				ind += CMD_LENGTH;

			/* We're looking back further than 0.5 seconds prior to the shot, abort. */
			if (playerinfo_time_usercmd[client][shotindex] - playerinfo_time_usercmd[client][ind] > 0.5)
				break;

			laimdist = angle_delta(playerinfo_angles[client][ind], ideal);
			get_player_log_angles(client, ind, false, ang);

			/* Skip first iteration as we need angle deltas. */
			if (i) {
				tdelta = angle_delta(lang, ang);

				/* Store largest delta. */
				if (tdelta > delta)
					delta = tdelta;

				total_delta += tdelta;

				if (aimdist < laimdist * 0.2 && tdelta > 10.0)
					detected |= AIMBOT_FLAG_SNAP;

				if (aimdist < laimdist * 0.1 && tdelta > 5.0)
					detected |= AIMBOT_FLAG_SNAP2;
			}

			lang = ang;
			aimdist = laimdist;
			ind--;
		}
	}

	/* Packetloss is too high, skip all detections but total_delta. */
	if (skip_due_to_loss(client)) {
		skip_autoshoot = true;
		skip_repeat = true;
		detected = 0;
	}

	/* Angle-repeat test. */
	if (skip_repeat == false) {
		get_player_log_angles(client, shotindex - 1, false, ang);
		get_player_log_angles(client, shotindex + 1, false, lang);
		tdelta = angle_delta(ang, lang);
		get_player_log_angles(client, shotindex, false, lang);

		if (tdelta < 10.0 && angle_delta(ang, lang) > 0.5
			&& angle_delta(ang, lang) > tdelta * 5.0)
			detected |= AIMBOT_FLAG_REPEAT;
	}

	/* Autoshoot test. */
	if (skip_autoshoot == false && g_cvAimbotAutoshoot.BoolValue) {
		int tmp = 0;
		ind = shotindex + 1;
		for (int i = 0; i < 3; i++) {
			if (ind < 0)
				ind += CMD_LENGTH;
			else if (ind >= CMD_LENGTH)
				ind -= CMD_LENGTH;

			if ((playerinfo_buttons[client][ind] & IN_ATTACK))
				tmp++;

			ind--;
		}

		/* Onetick perfect shot.
		 * Players must get two of them in a row leading to a kill
		 * or something else must have been detected to get this flag. */
		if (tmp == 1) {
			if (detected || ++aimbot_autoshoot[client] > 1)
				detected |= AIMBOT_FLAG_AUTOSHOOT;
		}
		else {
			aimbot_autoshoot[client] = 0;
		}
	}

	aimbot_evaluated[target]++;
	if (detected || total_delta > AIMBOT_MAX_TOTAL_DELTA) {
		char weapon[72];
		pack.ReadString(weapon, sizeof(weapon));
		bool headshot = pack.ReadCell() != 0;
		int counts[GUARD_HIT_GROUPS];
		pack.ReadCellArray(counts, sizeof(counts));
		L4D2ZombieClassType infectedClass = view_as<L4D2ZombieClassType>(pack.ReadCell());
		aimbot_flagged[target]++;
		l4d2_guard_detected_aimbot(client, delta, total_delta, detected, target, weapon, headshot, killpos, deathpos, counts, infectedClass);
	}

	return Plugin_Continue;
}

static void l4d2_guard_detected_aimbot(int client, float delta, float td, int flags, L4D2GuardTarget target, const char[] weapon, bool headshot,
	const float playerPos[3], const float targetPos[3], const int counts[GUARD_HIT_GROUPS],
	L4D2ZombieClassType infectedClass)
{
	if (playerinfo_banned_flags[client][CHEAT_AIMBOT])
		return;

	l4d2_guard_aim_suspicion_note_detection(client);

	int serverTick = GetGameTickCount();
	char sDetails[512], map[PLATFORM_MAX_PATH];
	GetCurrentMap(map, sizeof(map));
	Format(sDetails, sizeof(sDetails),
			"Detection: %d | ServerTick: %d | Delta: %.0f | TotalDelta: %.0f | Detected:%s%s%s%s%s | Victim: %s | Weapon: %s | Headshot: %d | PlayerPos: (%.0f,%.0f,%.0f) | TargetPos: (%.0f,%.0f,%.0f) | Map: %s",
			aimbot_detection[client], serverTick, delta, td,
			((flags & AIMBOT_FLAG_SNAP)      ? " Aim-Snap"     : ""),
			((flags & AIMBOT_FLAG_SNAP2)     ? " Aim-Snap2"    : ""),
			((flags & AIMBOT_FLAG_AUTOSHOOT) ? " Autoshoot"    : ""),
			((flags & AIMBOT_FLAG_REPEAT)    ? " Angle-Repeat" : ""),
			((td > AIMBOT_MAX_TOTAL_DELTA)   ? " Total-Delta"  : ""), aim_target_names[target], weapon, headshot,
			playerPos[0], playerPos[1], playerPos[2], targetPos[0], targetPos[1], targetPos[2], map);


	/* Don't log the first detection. */
	int detections = l4d2_guard_aim_suspicion_add_detection(client, CHEAT_AIMBOT);
	l4d2_guard_aimbot_set_client_detections(client, detections);
	if (g_Log.bEnabled(Debug_Aimbot))
		LogDebug(Debug_Aimbot, "aimbot", "event=suspicion client=%d count=%d threshold=%d signals=%d delta=%.2f total_delta=%.2f",
			client, detections, g_cvAimbot.IntValue, flags, delta, td);
	L4D2GuardDetectionContext context;
	strcopy(context.map, sizeof(context.map), map);
	strcopy(context.weapon, sizeof(context.weapon), weapon);
	context.target = target;
	context.playerPos = playerPos;
	context.targetPos = targetPos;
	context.signals = flags;
	if (td > AIMBOT_MAX_TOTAL_DELTA)
		context.signals |= L4D2_GUARD_SIGNAL_TOTAL_DELTA;
	context.headshot = headshot;
	context.delta = delta;
	context.totalDelta = td;
	L4D2Guard_EmitDetection(client, CHEAT_AIMBOT, sDetails, context, serverTick, infectedClass, .counts = counts);
	if (detections < 2)
		return;
	else
		l4d2_guard_aim_tracking_start(client, CHEAT_AIMBOT);

	if (g_cvCheatWarning.BoolValue)
		l4d2_guard_warn_admins(client, CHEAT_AIMBOT, aimbot_detection[client]);

	if (g_cvLog.BoolValue) {
		KeyValues record = l4d2_guard_log_setup_client(client, "aimbot");
		if (record != null) {
			record.SetNum("server_tick", serverTick);
			record.SetNum("detections", detections);
			record.SetString("target", aim_target_names[target]);
			record.SetNum("headshot", headshot);
			record.SetNum("signals", context.signals);
			record.SetFloat("delta", delta);
			record.SetFloat("total_delta", td);
			record.SetString("map", map);
			record.SetString("weapon", weapon);
			record.SetVector("player_pos", playerPos);
			record.SetVector("target_pos", targetPos);
		}
		Format(line_buffer, sizeof(line_buffer),
			"%s is suspected of using an aimbot (%s).",
			line_buffer, sDetails);

		hit_append_log(record, counts);
		aim_append_classes(record, infectedClass);
		l4d2_guard_log(true, record);

		if (g_cvLogExtra.IntValue == 2)
			l4d2_guard_log_extra(client);
	}
	L4D2Guard_EmitAudit(client, "aimbot", aimbot_detection[client], float(flags), td, counts, infectedClass);

	int banThreshold = g_cvAimbot.IntValue;
	if (banThreshold > 1 && aimbot_detection[client] >= banThreshold
		&& aimbot_detection[client] >= AIMBOT_BAN_MIN) {

		if (g_cvLog.BoolValue) {
			KeyValues record = l4d2_guard_log_setup_client(client, "aimbot_threshold");
			Format(line_buffer, sizeof(line_buffer),
				"%s reached the Aimbot ban threshold.", line_buffer);

			l4d2_guard_log(true, record);

			if (g_cvLogExtra.IntValue)
				l4d2_guard_log_extra(client);
		}
		playerinfo_banned_flags[client][CHEAT_AIMBOT] = true;
		l4d2_guard_ban_and_audit(client, CHEAT_AIMBOT, "aimbot");
	}
}

public Action timer_decrement_aimbot(Handle timer, DataPack pack)
{
	l4d2_guard_aim_suspicion_legacy_timer_expired(pack, CHEAT_AIMBOT);
	return Plugin_Continue;
}
