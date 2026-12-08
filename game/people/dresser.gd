class_name Dresser
extends RefCounted
## What a person is seen in: the forged body on their skeleton and, on it, the pieces of a look
## (WornLook). Asked again with another look it takes off what is no longer worn and puts on what
## is new, so a corpse stripped of its helm loses it, and its hair is seen again.
## Who they are under it (ManLook: face, skin, eyes, hair, beard) is said with be().
##   var d := Dresser.new(skel)
##   d.be(ManLook.of(raider.speaker))
##   d.wear(WornLook.of({"head": "kettle_helm"}, "host"), Palette.faction("host"))

static var _dyes := {}

var skel: Skeleton3D
var body: MeshInstance3D
var hair := "hair_short"      # the piece that is their hair ("": none)
var hair_tint := Color.WHITE
var beard := ""               # and their beard
var brows := ""               # and their brows, if those are not part of their body
var own := {}                 # who the fighting man is (ManLook); empty for someone with a body of their own
var worn := {}                # piece -> its mesh on the skeleton


## body_piece: whose body it is (assets/people): "body" is the man everyone but the traders is.
func _init(skeleton: Skeleton3D, body_piece := "body") -> void:
	skel = skeleton
	body = WornMesh.on(skel, body_piece)
	if body_piece == "body":
		be(ManLook.PLAIN)


## Makes the fighting man this man (ManLook.of): his skin, eyes, haircut, beard and their colour
## now, the shape of his face when he is next dressed (wear).
func be(man: Dictionary) -> void:
	own = man
	hair = str(man.cut)
	beard = str(man.beard)
	brows = str(man.brows)
	hair_tint = man.hair
	WornMesh.give_skin(body, str(man.skin), str(man.eyes), man.tone)


## dye: the colour the look's dyed pieces take (WornDb "dyed"): a gang's, a side's, a player's.
## cloth: the colour his plain cloth takes (WornDb "cloth"): a gang boss's own; white leaves it be.
func wear(look: Dictionary, dye := Color.WHITE, cloth := Color.WHITE) -> void:
	var wanted := {}
	for piece: String in (look.pieces as Dictionary).values():
		wanted[piece] = dye if WornDb.is_dyed(piece) else (cloth if WornDb.is_cloth(piece) else Color.WHITE)
	if bool(look.hair) and hair != "":
		wanted[hair] = hair_tint
	if beard != "" and bool(look.get("beard", true)):
		wanted[beard] = hair_tint
	if brows != "":
		wanted[brows] = hair_tint * ManLook.BROWS_SHADE
	for piece: String in worn.keys():
		if not wanted.has(piece):
			(worn[piece] as Node).free()
			worn.erase(piece)
	for piece: String in wanted:
		if not worn.has(piece):
			worn[piece] = WornMesh.on(skel, piece)
		_dye(worn[piece], wanted[piece])
	WornMesh.hide_regions(body, look.hidden)
	if not own.is_empty():
		var shapes := ManLook.shapes(own, bool(look.get("beard", true)))
		for mi in meshes():
			WornMesh.shape_face(mi, shapes)


## Every mesh this person is made of, body first.
func meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = [body]
	for mi: MeshInstance3D in worn.values():
		out.append(mi)
	return out


func _dye(mi: MeshInstance3D, colour: Color) -> void:
	for s in mi.mesh.get_surface_count():
		var plain := mi.mesh.surface_get_material(s) as BaseMaterial3D
		if plain == null or colour == Color.WHITE:
			mi.set_surface_override_material(s, null)
			continue
		var key := [plain, colour]
		if not _dyes.has(key):
			var dyed := plain.duplicate() as BaseMaterial3D
			dyed.albedo_color = colour
			_dyes[key] = dyed
		mi.set_surface_override_material(s, _dyes[key])
