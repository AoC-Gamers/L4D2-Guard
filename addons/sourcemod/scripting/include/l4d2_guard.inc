#if defined _l4d2_guard_included
 #endinput
#endif
#define _l4d2_guard_included

#define L4D2_GUARD_API_VERSION 1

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
	MarkNativeAsOptional("L4D2Guard_GetTrackingSnapshot");
	MarkNativeAsOptional("L4D2Guard_GetDetectionDetails");
}
#endif
