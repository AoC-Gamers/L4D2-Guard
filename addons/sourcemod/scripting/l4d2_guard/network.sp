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
		KeyValues record = l4d2_guard_log_setup_client(client, "interpolation");
		if (record != null) {
			record.SetFloat("interp_ms", lerp * 1000.0);
			record.SetNum("limit_ms", maxLerp);
		}
		Format(line_buffer, sizeof(line_buffer),
			"%s was kicked for exploiting interpolation (%.3fms / %dms max).",
			line_buffer, lerp * 1000.0, maxLerp);

		l4d2_guard_log(true, record);
		if (g_cvLogExtra.IntValue == 2)
			l4d2_guard_log_extra(client);
	}
	L4D2Guard_EmitAudit(client, "lerp_exploit", AUDIT_KICK, lerp * 1000.0, float(maxLerp));

	KickClient(client, "[L4D2 Guard] %T", "kick_interp_exploit", client,
		lerp * 1000.0, maxLerp, float(maxLerp) / 999.9);
}
