class_name TutorialPart
extends RefCounted
## A part of the tutorial (its ring, its field, its bot, its count of costs): it knows the scene.

var scene: TutorialScene


func _init(owner_scene: TutorialScene) -> void:
	scene = owner_scene
