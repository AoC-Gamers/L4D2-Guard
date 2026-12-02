static int prev_tickcount[MAXPLAYERS + 1];
static int diff_tickcount[MAXPLAYERS + 1];
static float time_timeout[MAXPLAYERS + 1];

void l4d2_guard_backtrack_reset_client(int client)
{
	prev_tickcount[client] = 0;
	diff_tickcount[client] = 0;
	time_timeout[client] = 0.0;
}

void l4d2_guard_backtrack_store_tickcount(int client, int tickcount)
{
	static int tmp[MAXPLAYERS + 1];

	prev_tickcount[client] = tmp[client];
	tmp[client] = tickcount;
}

int l4d2_guard_backtrack_patch(int client, int tickcount)
{
	/* Skip players who recently teleported. */
	if (playerinfo_time_teleported[client] + 2.0 > GetGameTime())
		return tickcount;

	if (l4d2_guard_valid_tickcount(client, tickcount) == false
		&& l4d2_guard_is_player_in_backtrack_timeout(client) == false)
		l4d2_guard_set_client_in_backtrack_timeout(client);

	if (l4d2_guard_is_player_in_backtrack_timeout(client)
		&& g_cvBacktrackPatch.BoolValue)
		return l4d2_guard_lock_tickcount(client);

	return tickcount;
}

static int l4d2_guard_lock_tickcount(int client)
{
	int ping, tick;

	ping = RoundToNearest(GetClientAvgLatency(client, NetFlow_Outgoing) / GetTickInterval());
	tick = diff_tickcount[client] + (GetGameTickCount() - ping);

	/* Never return higher than server tickcount.
	 * Other than that, lock the tickcount to the player's
	 * previous value for the durration of the patch.
	 * This patch method shouldn't affect legit laggy players as much. */
	return ((tick > GetGameTickCount()) ? GetGameTickCount() : tick);
}

static bool l4d2_guard_valid_tickcount(int client, int tickcount)
{
	return (intabs((prev_tickcount[client] + 1) - tickcount) <= g_cvBacktrackTolerance.IntValue);
}

static void l4d2_guard_set_client_in_backtrack_timeout(int client)
{
	/* Set the player in backtrack timeout for 1.1 seconds. */
	time_timeout[client] = GetGameTime() + 1.1;

	/* Lock value. */
	diff_tickcount[client] = (prev_tickcount[client] - (GetGameTickCount() - RoundToNearest(GetClientAvgLatency(client, NetFlow_Outgoing) / GetTickInterval()))) + 1;

	/* Clamp the value due to floating point errors and network variability. */
	if (diff_tickcount[client] > time_to_ticks(0.2) - 3)
		diff_tickcount[client] = time_to_ticks(0.2) - 3;
	else if (diff_tickcount[client] < ((time_to_ticks(0.2) * -1) + 3))
		diff_tickcount[client] = (time_to_ticks(0.2) * -1) + 3;
}

static bool l4d2_guard_is_player_in_backtrack_timeout(int client)
{
	return (GetGameTime() < time_timeout[client]);
}
