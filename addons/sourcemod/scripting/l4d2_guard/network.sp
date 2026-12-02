static int ping_high[MAXPLAYERS + 1];
static int ping_warn[MAXPLAYERS + 1];

void l4d2_guard_ping_reset_client(int client)
{
	ping_high[client] = 0;
	ping_warn[client] = 0;
}

public Action timer_check_ping(Handle timer)
{
	static bool toggle = true;
	char reason[128];
	float ping;

	int maxPing = g_cvMaxPing.IntValue;
	if (!g_cvEnabled.BoolValue || maxPing < 100)
		return Plugin_Continue;

	int spectatorDelay = g_cvMaxPingSpectator.IntValue;
	for (int i = 1; i <= MaxClients; i++) {
		if (!is_player_valid(i) || IsFakeClient(i))
			continue;

		/* Player recently joined, don't check ping yet. */
		if (GetClientTime(i) < 120.0)
			continue;

		ping = GetClientAvgLatency(i, NetFlow_Outgoing) * 1000.0;

		if (ping < float(maxPing)) {
			if (toggle && ping_high[i] > 0)
				ping_high[i]--;

			if (ping_high[i] < ping_warn[i] - 2 && ping_warn[i] > 0) {

				ping_warn[i] = 0;
				CPrintToChat(i, "%t %t", "Prefix", "chat_ping_recovered");
			}

			continue;
		}

		if (++ping_high[i] >= spectatorDelay / 5 && spectatorDelay >= 30) {
			L4D_ChangeClientTeam(i, L4DTeam_Spectator);

			ping_warn[i] = ping_high[i];

			CPrintToChat(i, "%t %t", "Prefix", "chat_ping_warning",
				100 - (ping_high[i] * 5),
				ping, maxPing);
		}

		/* Player has a higher ping than maximum for 100 seconds. */
		if (ping_high[i] < 20)
			continue;

		if (g_cvLogMisc.BoolValue) {
			l4d2_guard_log_setup_client(i);
			Format(line_buffer, sizeof(line_buffer),
				"%s was kicked for having too high ping (%.3fms / %dms max).",
				line_buffer, ping, maxPing);

			l4d2_guard_log(true);

			if (g_cvLogExtra.IntValue == 2)
				l4d2_guard_log_extra(i);
		}
		database_log(i, "high_ping", DATABASE_KICK);

		Format(reason, sizeof(reason), "[L4D2 Guard] %T", "tban_ping_high", i,
			ping, maxPing);

		/* Ban the client for three minutes to avoid instant reconnects. */
		bool issued = BanClient(i, 3, BANFLAG_AUTHID, reason, reason, "l4d2_guard", 0);
		LogDebug(Debug_Network, "network", "event=high_ping_ban client=%d ping_ms=%.2f limit_ms=%d issued=%d",
			i, ping, maxPing, issued);
	}

	toggle = !toggle;

	return Plugin_Continue;
}

public Action timer_check_lerp(Handle timer)
{
	int maxLerp = g_cvMaxLerp.IntValue;
	if (!g_cvEnabled.BoolValue || maxLerp < 105)
		return Plugin_Continue;

	for (int i = 1; i <= MaxClients; i++) {
		if (!is_player_valid(i) || IsFakeClient(i))
			continue;

		float lerp = GetEntPropFloat(i, Prop_Data, "m_fLerpTime");
		if (lerp * 1000.0 > float(maxLerp))
			detected_lerp_exploit(i, lerp, maxLerp);
	}

	return Plugin_Continue;
}

static void detected_lerp_exploit(int client, float lerp, int maxLerp)
{
	LogDebug(Debug_Network, "network", "event=interp_kick client=%d interp_ms=%.2f limit_ms=%d",
		client, lerp * 1000.0, maxLerp);

	if (g_cvLogMisc.BoolValue) {
		l4d2_guard_log_setup_client(client);
		Format(line_buffer, sizeof(line_buffer),
			"%s was kicked for exploiting interpolation (%.3fms / %dms max).",
			line_buffer, lerp * 1000.0, maxLerp);

		l4d2_guard_log(true);
		if (g_cvLogExtra.IntValue == 2)
			l4d2_guard_log_extra(client);
	}
	database_log(client, "lerp_exploit", DATABASE_KICK, lerp * 1000.0, float(maxLerp));

	KickClient(client, "[L4D2 Guard] %T", "kick_interp_exploit", client,
		lerp * 1000.0, maxLerp, float(maxLerp) / 999.9);
}
