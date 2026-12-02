#if defined _bansystem_access_included
    #endinput
#endif
#define _bansystem_access_included

/**
 * Queues an access ban mutation using an already resolved accountid.
 *
 * This native is synchronous from the caller perspective only in the sense that it returns
 * whether the request was accepted by the module. Admission is asynchronous and durable through the local decision journal. A false return includes SAN being disabled or unavailable; there is no HTTP mutation route.
 *
 * @param iAdmin        Admin client index, or 0 for server console.
 * @param iAccountId    Internal Steam account id to punish.
 * @param iLength       Ban length in minutes. 0 means permanent.
 * @param szReason      Ban reason.
 * @param szContext     Optional ban context.
 * @param consoleName   Optional console/plugin issuer for iAdmin=0. Empty means Console.
 * @return              True if the request was accepted by the module.
 */
native bool  BSAccess_AddBanByAccountId(int iAdmin, int iAccountId, int iLength = 0, const char[] szReason = "", const char[] szContext = "", const char[] consoleName = "");

/** Requests an automatic ban from l4d2_guard.smx; BanSystem owns all IDs and receipts. */
native bool  BSAccess_RequestL4D2GuardBan(int client, int accountId, int trackingId, int minutes, const char[] reason);
/** Reads the exact local decision status for an L4D2 Guard operation UUID. */
native bool  BSAccess_GetLocalBanStatus(const char[] operationId, KeyValues status);
/** Emitted when an exact local decision receipt changes synchronization state. */
forward void BSAccess_OnLocalBanSynchronization(const char[] operationId, const char[] state, const char[] steamId64, const char[] incidentId, const char[] sanctionId, const char[] errorCode);

native bool  BSAccess_RemoveBanByAccountId(int iAdmin, int iAccountId);

/**
 * Returns true when the connected client currently has resolved access ban state loaded.
 *
 * @param iClient       Client index.
 * @return              True if the client has an active resolved access ban.
 */
native bool  BSAccess_IsClientBanned(int iClient);
/** Connection delivery only. Core is the caller; no kick status is returned. */
native void  BSAccess_HandleVPNDelivery(int client, const char[] actionId, int types);
enum eBSAccessVPNType
{
    kBSAccessVPN_VPN   = 1,
    kBSAccessVPN_Proxy = 2
}

/**
 * Fired from the committed kick path immediately before the access module
 * calls KickClient for an active access ban.
 *
 * @param iClient       Client index that is about to be denied.
 * @param iAccountId    Internal Steam account id for the denied client.
 */
forward void
    BSAccess_OnClientDenied(int iClient, int iAccountId);

public SharedPlugin __pl_bansystem_access = {
    name = "bansystem_access",
    file = "bansystem_access.smx",
#if defined REQUIRE_PLUGIN
    required = 1,
#else
    required = 0
#endif
};

#if !defined REQUIRE_PLUGIN

public void __pl_bansystem_access_SetNTVOptional()
{
    MarkNativeAsOptional("BSAccess_AddBanByAccountId");
    MarkNativeAsOptional("BSAccess_RequestL4D2GuardBan");
    MarkNativeAsOptional("BSAccess_GetLocalBanStatus");
    MarkNativeAsOptional("BSAccess_RemoveBanByAccountId");
    MarkNativeAsOptional("BSAccess_IsClientBanned");
    MarkNativeAsOptional("BSAccess_HandleVPNDelivery");
}
#endif
