// Observations live for one weapon_fire. A trace can hit a different victim
// from the one whose death Guard evaluates (penetration or pellet spread).
#define GUARD_MAX_TRACES 64
#define GUARD_HIT_GROUPS 10
static const char hitNames[][] = {
	"generic", "head", "chest", "stomach", "left_arm", "right_arm",
	"left_leg", "right_leg", "gear", "other"
};

static int traceCount[MAXPLAYERS + 1];
static int traceVictims[MAXPLAYERS + 1][GUARD_MAX_TRACES];
static int traceGroups[MAXPLAYERS + 1][GUARD_MAX_TRACES];

void hit_begin_shot(int attacker)
{
	traceCount[attacker] = 0;
}

static void hit_add_trace(int attacker, int victimRef, int group)
{
	int index = traceCount[attacker];
	if (index >= GUARD_MAX_TRACES) {
		// Discard the entire sample rather than reporting a truncated distribution.
		traceCount[attacker] = GUARD_MAX_TRACES + 1;
		return;
	}

	traceVictims[attacker][index] = victimRef;
	if (group == 10)
		group = 8; // gear
	else if (group < 0 || group > 7)
		group = 9; // other
	traceGroups[attacker][index] = group;
	traceCount[attacker]++;
}

void hit_snapshot(int attacker, int victimRef, int counts[GUARD_HIT_GROUPS])
{
	for (int group = 0; group < GUARD_HIT_GROUPS; group++)
		counts[group] = 0;

	if (traceCount[attacker] > GUARD_MAX_TRACES)
		return;
	for (int i = 0; i < traceCount[attacker]; i++) {
		if (traceVictims[attacker][i] == victimRef)
			counts[traceGroups[attacker][i]]++;
	}
}

void hit_hook_victim(int victim)
{
	SDKHook(victim, SDKHook_TraceAttackPost, hit_trace_post);
}

public void OnEntityCreated(int entity, const char[] classname)
{
	if (StrEqual(classname, "infected"))
		hit_hook_victim(entity);
}

public void hit_trace_post(int victim, int attacker, int inflictor, float damage, int damageType,
		int ammoType, int hitbox, int hitgroup)
{
	if (attacker < 1 || attacker > MaxClients || !(damageType & (DMG_BULLET | DMG_BUCKSHOT))
		|| !aim_has_current_shot(attacker) || !g_cvEnabled.BoolValue)
		return;

	hit_add_trace(attacker, EntIndexToEntRef(victim), hitgroup);
}

// Only fixed keys and integer counts enter the JSON stored by the SQL satellite.
int hit_format(const int counts[GUARD_HIT_GROUPS], char[] json, int length)
{
	int total = 0;
	int offset = strcopy(json, length, "{");
	for (int i = 0; i < GUARD_HIT_GROUPS; i++) {
		if (!counts[i])
			continue;
		offset += FormatEx(json[offset], length - offset, "%s\"%s\":%d",
			total ? "," : "", hitNames[i], counts[i]);
		total += counts[i];
	}
	strcopy(json[offset], length - offset, "}");
	return total;
}

void hit_append_log(KeyValues record, const int counts[GUARD_HIT_GROUPS])
{
	char json[L4D2_GUARD_HITS_LENGTH];
	int total = hit_format(counts, json, sizeof(json));
	if (!total)
		return;

	if (record != null) {
		record.SetNum("hit_count", total);
		record.JumpToKey("hitgroups", true);
		for (int i = 0; i < GUARD_HIT_GROUPS; i++) {
			if (counts[i])
				record.SetNum(hitNames[i], counts[i]);
		}
		record.GoBack();
	}
	Format(line_buffer, sizeof(line_buffer), "%s HitCount=%d Hitgroups=%s", line_buffer, total, json);
}
