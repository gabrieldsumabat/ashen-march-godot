class_name SyncPart
extends RefCounted
## A part of a co-op raid's sync (game/net/sync/).

var sync: RaidSync


func _init(owner_sync: RaidSync) -> void:
	sync = owner_sync
