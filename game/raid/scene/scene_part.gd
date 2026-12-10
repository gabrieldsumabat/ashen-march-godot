class_name ScenePart
extends RefCounted
## A part of the raid scene (game/raid/scene/): it works on the scene it belongs to.

var scene: RaidScene
var player: Player:   # you, once the scene has stood you up (RaidBuilder.spawn_player)
	get:
		return scene.player


func _init(owner_scene: RaidScene) -> void:
	scene = owner_scene
