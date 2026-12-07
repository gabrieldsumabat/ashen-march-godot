class_name PartyReady
extends RefCounted
## When a party's raid begins: once every guest has built it and said so, so that nobody is in the
## ruins while the rest still look at a loading screen. The host waits for its guests, each guest
## for the host's word. Neither waits for ever: a machine that takes too long, or has gone, is left
## to drop in when it is ready, as a guest joining late does.

const HOST_WAITS := 60.0    # seconds a host waits for its guests before it begins without those still building
const GUEST_WAITS := 90.0   # seconds a guest waits for its host's word before it begins anyway


## The guests still building the raid: those of the party's guests that have not said they are ready.
## guests: their member ids; loaded: member id -> true once it has said so.
static func still_loading(guests: Array, loaded: Dictionary) -> Array:
	return guests.filter(func(member: int) -> bool: return not loaded.get(member, false))


## Whether the host may begin: nobody is still building, or it has waited HOST_WAITS.
static func host_may_begin(guests: Array, loaded: Dictionary, waited: float) -> bool:
	return still_loading(guests, loaded).is_empty() or waited >= HOST_WAITS


## Whether a guest may begin: the host has said so, or is gone, or the guest has waited GUEST_WAITS.
static func guest_may_begin(told: bool, host_there: bool, waited: float) -> bool:
	return told or not host_there or waited >= GUEST_WAITS
