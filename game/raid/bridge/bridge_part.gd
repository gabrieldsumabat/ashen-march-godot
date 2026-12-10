class_name BridgePart
extends RefCounted
## A part of the bridge between the director's parties and their bodies (game/raid/bridge/).

var bridge: WarbandBridge


func _init(owner_bridge: WarbandBridge) -> void:
	bridge = owner_bridge
