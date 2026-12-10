class_name WarmUp
extends RefCounted
## Reads, while a raid is being built, everything a raid would otherwise read from the disk the
## first time it is wanted: every sound and shout (Sounds), every weapon's and shield's shape
## (ForgedPiece), every piece a man wears (WornMesh). Read on first use they stopped the game for
## a tenth to a quarter of a second each time: at the first horn from the castle, the first time a
## band's man in a kit nobody had yet worn came near (2026-12-07). Each is done once: all three
## keep what they have read. The loading screen names each as it is done (RaidLoading).

const GEAR := "res://assets/gear"
const PEOPLE := "res://assets/people"

static var _done := {}


## All three, behind the loading screen, which names each as it is done.
static func behind(screen: LoadingScreen, place: String) -> void:
	await screen.step(RaidLoading.SOUNDS, place)
	sounds()
	await screen.step(RaidLoading.ARMS, place)
	arms()
	await screen.step(RaidLoading.CLOTHES, place)
	clothes()


static func sounds() -> void:
	if _first("sounds"):
		for name: String in SoundBook.all().keys() + SoundBook.recorded().keys():
			Sounds.stream(name)
			LongWork.breathe()


static func arms() -> void:
	if _first("arms"):
		for file in ResourceLoader.list_directory(GEAR):
			if file.ends_with(".gltf"):
				ForgedPiece.scene("%s/%s" % [GEAR, file])


static func clothes() -> void:
	if not _first("clothes"):
		return
	var built := CharacterModel.build()
	for file in ResourceLoader.list_directory(PEOPLE):
		if file.ends_with(".glb"):
			WornMesh.on(built.skeleton, file.get_basename())
			LongWork.breathe()
	(built.root as Node).free()


## Whether this is the first time a thing is asked for (and from now on it is not).
static func _first(what: String) -> bool:
	if _done.has(what):
		return false
	_done[what] = true
	return true
