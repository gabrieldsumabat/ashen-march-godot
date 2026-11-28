extends Node3D
## The Quaternius outfits already on disk (rigged to our skeleton), on the raider's clips, beside
## a block raider: a look at a smoother low-poly style with no new downloads.
##   --clip=mx/idle  --at=0.5  --mood=lineup|dusk  --angle=0  --dist=5.5

const OUTFITS := ["Male_Peasant", "Male_Ranger", "Female_Ranger", "Female_Peasant"]
const Look := preload("res://lab/raider_look/raider_look.gd")


func _ready() -> void:
	var clip := Args.text("--clip", "mx/idle")
	var at := Args.number("--at", 0.5)
	var helper: Node3D = Look.new()
	helper._environment(Args.text("--mood", "lineup"))
	for c in helper.get_children():
		c.reparent(self, false)
	helper.free()
	var t: Dictionary = Raider.TYPES["raider"]
	var xs := [-1.8, -0.6, 0.6, 1.8]
	for i in OUTFITS.size():
		var outfit: String = OUTFITS[i]
		var body := "Superhero_Female_FullBody" if outfit.begins_with("Female") else "Superhero_Male_FullBody"
		var built := CharacterModel.build_source(outfit, body)
		var model: Node3D = built[0]
		var skel: Skeleton3D = built[1]
		var ap: AnimationPlayer = built[2]
		add_child(model)
		model.position = Vector3(xs[i], 0, 0)
		var grip := BoneAttachment3D.new()
		grip.bone_name = "hand_r"
		skel.add_child(grip)
		var w := Sword.new(t.weapon)
		w.basis = Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, float(GripRig.spins().get(t.idle, 0.0)))
		grip.add_child(w)
		if ap.has_animation(clip):
			ap.play(clip)
			ap.seek(at, true)
			ap.pause()
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	var r := deg_to_rad(Args.number("--angle", 0.0))
	var dist := Args.number("--dist", 5.5)
	cam.position = Vector3(sin(r) * dist, 1.3, cos(r) * dist)
	cam.look_at(Vector3(0, 0.95, 0), Vector3.UP)
	cam.make_current()
