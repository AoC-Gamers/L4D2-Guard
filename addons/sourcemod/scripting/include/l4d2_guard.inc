#if defined _l4d2_guard_included
 #endinput
#endif
#define _l4d2_guard_included

#define L4D2_GUARD_API_VERSION 2

/**
 * Detection types reported by L4D2 Guard.
 */
enum L4D2GuardDetection
{
	Detection_Aimbot = 1,
	Detection_Aimlock = 2
}

/**
 * Changes reported by L4D2Guard_OnTrackingChanged().
 */
enum L4D2GuardTrackingChange
{
	Tracking_Started = 0,          /**< A tracking window opened. */
	Tracking_Expired = 1,          /**< All detections in the window expired. */
	Tracking_Disconnected = 2,     /**< The window closed after the player disconnected. */
	Tracking_BanRequested = 3,     /**< The window closed after a ban request. */
	Tracking_PluginUnload = 4      /**< The window closed when L4D2 Guard unloaded. */
}

/**
 * A row returned by L4D2Guard_GetTrackingSnapshot().
 */
enum struct L4D2GuardTracking
{
	int trackingId;                /**< Tracking ID for the current plugin load. */
	int accountId;                 /**< Validated Steam account ID. */
	int client;                    /**< Current client index, or 0 while offline. */
	L4D2GuardDetection detection;
}

/**
 * Diagnostic data captured when a detection was reported.
 */
enum struct L4D2GuardDetectionDetails
{
	int trackingId;                /**< Active or opening tracking ID, or 0. */
	int serverTick;                /**< Server tick when the detection was reported. */
	char details[512];             /**< Diagnostic text. */
}

/** Target category observed by the detector. */
enum L4D2GuardTarget
{
	GuardTarget_Common,
	GuardTarget_Special,
	GuardTarget_Survivor,
	GuardTarget_Other
}

#define L4D2_GUARD_SIGNAL_REPEAT      (1 << 0)
#define L4D2_GUARD_SIGNAL_AUTOSHOOT   (1 << 1)
#define L4D2_GUARD_SIGNAL_SNAP        (1 << 2)
#define L4D2_GUARD_SIGNAL_SNAP2       (1 << 3)
#define L4D2_GUARD_SIGNAL_TOTAL_DELTA (1 << 4)

/** Immutable per-detection context. Coordinates are world-space aim points. */
enum struct L4D2GuardDetectionContext
{
	L4D2GuardDetection detection;
	int accountId;
	char steamId64[32];
	char map[PLATFORM_MAX_PATH];
	char weapon[72];               /**< Killing weapon or active weapon at the second lock sample. */
	L4D2GuardTarget target;
	float playerPos[3];
	float targetPos[3];
	int signals;                   /**< Aimbot only, bitmask of L4D2_GUARD_SIGNAL_* values. */
	bool headshot;                 /**< Aimbot only, from the death event. */
	float delta;                   /**< Aimbot only, largest angular change. */
	float totalDelta;              /**< Aimbot only, accumulated angular change. */
	L4D2GuardTarget firstTarget;   /**< Aimlock only, first of the two samples. */
	float firstPlayerPos[3];
	float firstTargetPos[3];
}

/** Same detection IDs, lifetime and failure semantics as GetDetectionDetails. */
native bool L4D2Guard_GetDetectionContext(int detectionId, L4D2GuardDetectionContext result);

/**
 * Replaces the caller's snapshot with active L4D2GuardTracking rows.
 * Allocate it with new ArrayList(sizeof(L4D2GuardTracking)).
 *
 * @param snapshot      Caller-owned ArrayList with a block size of
 *                      sizeof(L4D2GuardTracking).
 * @return              Number of rows, or -1 if the snapshot is unavailable
 *                      or the destination is null or has the wrong block size.
 *                      A return value of -1 leaves the list untouched.
 */
native int L4D2Guard_GetTrackingSnapshot(ArrayList snapshot);

/**
 * Reads the diagnostic data for a recent detection.
 *
 * The data is available during L4D2Guard_OnDetection(). It is retained for the
 * latest 256 detection and ban-request IDs of the current plugin load.
 *
 * @param detectionId   ID delivered by L4D2Guard_OnDetection().
 * @param result        Destination for the captured details.
 * @return              True if found. False leaves the destination untouched.
 */
native bool L4D2Guard_GetDetectionDetails(int detectionId, L4D2GuardDetectionDetails result);

/** Optional since 1.8.8. Closed JSON projection for this detection only.
 * Same history as GetDetectionDetails. False leaves the destination untouched. */
#define L4D2_GUARD_EVIDENCE_LENGTH 320
native bool L4D2Guard_GetDetectionEvidence(int detectionId, char[] result, int length);

/**
 * Called when L4D2 Guard reports a normalized detection for a validated player.
 *
 * A detection that opens a tracking window is delivered before Tracking_Started.
 *
 * @param client        Client index at the time of the detection.
 * @param accountId     Validated Steam account ID from GetSteamAccountID().
 * @param detection     Detection type.
 * @param detectionId   Detection ID for the current plugin load.
 */
forward void L4D2Guard_OnDetection(int client, int accountId, L4D2GuardDetection detection, int detectionId);

/**
 * Called when a tracking window opens or closes.
 *
 * The window closes once and keeps its ID across chapter changes.
 *
 * @param client        Current client index, or 0 if the player is unavailable.
 * @param accountId     Validated Steam account ID from GetSteamAccountID().
 * @param detection     Detection type associated with the window.
 * @param trackingId    Tracking ID for the current plugin load.
 * @param change        Reason for opening or closing the window.
 */
forward void L4D2Guard_OnTrackingChanged(int client, int accountId, L4D2GuardDetection detection,
	int trackingId, L4D2GuardTrackingChange change);

/**
 * Called before the provider considers the ban request or the ban is applied locally.
 *
 * The tracking window remains available during this callback. The provider
 * reports the outcome separately.
 *
 * @param client        Client index at the time of the request.
 * @param accountId     Validated Steam account ID from GetSteamAccountID().
 * @param detection     Detection type that led to the request.
 * @param requestId     Request ID for the current plugin load.
 * @param trackingId    Active tracking ID, or 0 if no window is active.
 * @param minutes       Ban length in minutes. 0 means a permanent ban.
 * @param reason        Reason submitted with the ban request.
 */
forward void L4D2Guard_OnBanRequested(int client, int accountId, L4D2GuardDetection detection,
	int requestId, int trackingId, int minutes, const char[] reason);

/**
 * Synchronous audit record also emitted for unvalidated players and non-aim checks.
 * Positive dispositions are counts, 0 is a ban request, -1 a kick and -2 log-only.
 * data1 and data2 are detector-specific legacy metrics; angles are the latest usercmd.
 * version identifies the emitting core. Client indices are only valid during dispatch.
 */
forward void L4D2Guard_OnAudit(int client, const char[] detector, int disposition, float data1, float data2,
	const float angles[3], const char[] version);

#define L4D2_GUARD_HITS_LENGTH 192

/**
 * During a positive Aimbot audit, returns the trace count for the evaluated
 * victim and writes a JSON object of hitgroup counts. Returns 0 when absent
 * or the buffer is too small. Available since Guard 1.8.6.
 */
native int L4D2Guard_GetAuditHits(int client, char[] json, int length);

#define L4D2_GUARD_CLASS_LENGTH 16

/**
 * During an Aimbot or Aimlock audit, read the target's infected class.
 * Pass first=true for the first Aimlock sample. Returns false and clears
 * name if absent, outside the matching audit or the buffer is too small.
 * Available since Guard 1.8.7.
 */
native bool L4D2Guard_GetAuditInfectedClass(int client, char[] name, int length, bool first = false);

#if !defined L4D2_GUARD_PROVIDER
public SharedPlugin __pl_l4d2_guard =
{
	name = "l4d2_guard",
	file = "l4d2_guard.smx",
	#if defined REQUIRE_PLUGIN
	required = 1
	#else
	required = 0
	#endif
};

public void __pl_l4d2_guard_SetNTVOptional()
{
	MarkNativeAsOptional("L4D2Guard_GetAuditHits");
	MarkNativeAsOptional("L4D2Guard_GetAuditInfectedClass");
	MarkNativeAsOptional("L4D2Guard_GetTrackingSnapshot");
	MarkNativeAsOptional("L4D2Guard_GetDetectionDetails");
	MarkNativeAsOptional("L4D2Guard_GetDetectionEvidence");
	MarkNativeAsOptional("L4D2Guard_GetDetectionContext");
}
#endif
