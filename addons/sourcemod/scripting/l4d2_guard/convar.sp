/* Basic query list. */
static char query_list[][] = {
	"sv_cheats",
	"r_drawothermodels",
	"mat_wireframe",
	"snd_show",
	"snd_visualize",
	"mat_proxy",
	"r_drawmodelstatsoverlay",
	"r_shadowwireframe",
	"r_showenvcubemap",
	"r_drawrenderboxes",
	"r_modelwireframedecal"
};

static int query_index[MAXPLAYERS + 1];
static int query_failed[MAXPLAYERS + 1];

void l4d2_guard_convar_reset_client(int client)
{
	query_index[client] = 0;
	query_failed[client] = 0;
}

public Action timer_query(Handle timer)
{
	if (!g_cvEnabled.BoolValue || !g_cvDetectConVar.IntValue)
		return Plugin_Continue;

	/* sv_cheats recently changed or is set to 1, abort. */
	if (GetTime() < time_sv_cheats || g_cvSvCheats == null || g_cvSvCheats.BoolValue)
		return Plugin_Continue;

	for (int i = 1; i <= MaxClients; i++) {
		if (!is_player_valid(i) || IsFakeClient(i))
			continue;

		/* Player recently joined, wait before querying. */
		if (GetClientTime(i) < 60.0)
			continue;

		/* Don't query already banned players. */
		if (playerinfo_banned_flags[i][CHEAT_CONVAR])
			continue;

		/* Only increments query index if the player
		 * has responded to the last one. */
		if (!query_failed[i]) {
			if (++query_index[i] >= 11)
				query_index[i] = 0;
		}

		QueryClientConVar(i, query_list[query_index[i]], query_reply, GetClientUserId(i));

		if (++query_failed[i] > QUERY_MAX_FAILURES) {
			LogDebug(Debug_ConVar, "convar", "event=query_timeout client=%d failures=%d", i, query_failed[i]);
			if (g_cvLogMisc.BoolValue) {
				KeyValues record = l4d2_guard_log_setup_client(i, "query_timeout");
				if (record != null) {
					record.SetNum("query_limit", QUERY_MAX_FAILURES);
					record.SetFloat("timeout_seconds", QUERY_TIMER * QUERY_MAX_FAILURES);
				}
				Format(line_buffer, sizeof(line_buffer),
					"%s was kicked for failing to respond to %d queries in %.0f seconds.",
					line_buffer, QUERY_MAX_FAILURES,
					QUERY_TIMER * QUERY_MAX_FAILURES);

				l4d2_guard_log(true, record);

				if (g_cvLogExtra.IntValue == 2)
					l4d2_guard_log_extra(i);
			}
			L4D2Guard_EmitAudit(i, "cvar_query_failure", AUDIT_KICK, float(QUERY_MAX_FAILURES), QUERY_TIMER * QUERY_MAX_FAILURES);

			KickClient(i, "[L4D2 Guard] %T", "kick_query_failure", i);
		}
	}

	return Plugin_Continue;
}

public void query_reply(QueryCookie cookie, int client, ConVarQueryResult result,
			const char[] cvarName, const char[] cvarValue, any value)
{
	int userid = value;
	client = GetClientOfUserId(userid);

	if (!is_player_valid(client) || IsFakeClient(client))
		return;

	/* Player NEEDS to answer the query. */
	if (result != ConVarQuery_Okay)
		return;

	/* Client did respond to the query request, move on to the next convar. */
	query_failed[client] = 0;

	/* Any response the server may recieve may also be faulty, ignore. */
	if (GetTime() < time_sv_cheats || g_cvSvCheats == null || g_cvSvCheats.BoolValue)
		return;

	/* Already banned. */
	if (playerinfo_banned_flags[client][CHEAT_CONVAR])
		return;

	int val = StringToInt(cvarValue);

	/* Check for invalid convar responses.
	 * Other than drawothermodels, a value of non-zero is invalid. */
	if (StrEqual("r_drawothermodels", cvarName, false) && val == 1)
		return;
	else if (val == 0)
		return;


	LogDebug(Debug_ConVar, "convar", "event=invalid_response client=%d", client);

	char sDetails[512];
	Format(sDetails, sizeof(sDetails), "%s %s", cvarName, cvarValue);


	if (g_cvLog.BoolValue) {
		KeyValues record = l4d2_guard_log_setup_client(client, "invalid_convar");
		if (record != null) {
			record.SetString("convar", cvarName);
			record.SetString("value", cvarValue);
		}
		Format(line_buffer, sizeof(line_buffer),
			"%s was detected using an invalid ConVar (%s).",
			line_buffer, sDetails);

		l4d2_guard_log(true, record);

		if (g_cvLogExtra.IntValue)
			l4d2_guard_log_extra(client);
	}
	playerinfo_banned_flags[client][CHEAT_CONVAR] = true;
	l4d2_guard_ban_and_audit(client, CHEAT_CONVAR, "cvar_invalid");
}
