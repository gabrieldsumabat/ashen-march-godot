class_name WarmUp
extends RefCounted
## Reads, while a raid is being built, everything a raid would otherwise read from the disk the
## first time it is wanted: every sound and shout (Sounds), every weapon's and shield's shape
## (ForgedPiece), every piece a man wears (WornMesh). Read on first use they stopped the game for
## a tenth to a quarter of a second each time: at the first horn from the castle, the first time a
## band's man in a kit nobody had yet worn came near (2026-12-07). Done once: all three keep what
## they have read.

const GEAR := "res://assets/gear"
const PEOPLE := "res://assets/people"

static var _done := false


static func everything() -> void:
	if _done:
		return
	_done = true
	for name: String in SoundBook.all().keys() + SoundBook.recorded().keys():
		Sounds.stream(name)
	for file in ResourceLoader.list_directory(GEAR):
		if file.ends_with(".gltf"):
			ForgedPiece.scene("%s/%s" % [GEAR, file])
	var built := CharacterModel.build()
	for file in ResourceLoader.list_directory(PEOPLE):
		if file.ends_with(".glb"):
			WornMesh.on(built[1], file.get_basename())
	(built[0] as Node).free()
