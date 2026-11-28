extends Node3D
## Procedural low-poly people (poly_body.gd) beside today's block raider, all on one clip and frame.
##   --style=faceted|smooth|detailed|chunky  --clip=mx/idle  --at=0.5  --mood=lineup|dusk  --angle=0
##   --dist=  --only=<outfit> (one man, centred)
##   --set=<style>:<outfit>,... (a mixed lineup; "block" for today's raider), e.g.
##   --set=block,detailed:raider,detailed:knight,chunky:raider,chunky:knight

const PolyBody := preload("res://lab/raider_look/poly_body.gd")
const CarvedBody := preload("res://lab/raider_look/carved_body.gd")
const LowPoly := preload("res://lab/raider_look/lowpoly_body.gd")
const Look := preload("res://lab/raider_look/raider_look.gd")
const ORDER := ["levy", "marauder", "raider", "knight"]


func _ready() -> void:
	var clip := Args.text("--clip", "mx/idle")
	var at := Args.number("--at", 0.5)
	var style := Args.text("--style", "faceted")
	var only := Args.text("--only", "")
	var helper: Node3D = Look.new()
	helper._environment(Args.text("--mood", "lineup"))
	for c in helper.get_children():
		c.reparent(self, false)
	helper.free()
	var t: Dictionary = Raider.TYPES["raider"]
	var men: Array = []
	if Args.given("--set"):
		men = Array(Args.list("--set"))
	elif only != "":
		men = [style + ":" + only]
	else:
		men = ["block"]
		for o in ORDER:
			men.append(style + ":" + o)
	for i in men.size():
		var x := (i - (men.size() - 1) * 0.5) * 1.15
		var built := CharacterModel.build(t.outfit)
		var model: Node3D = built[0]
		var skel: Skeleton3D = built[1]
		var ap: AnimationPlayer = built[2]
		add_child(model)
		model.position = Vector3(x, 0, 0)
		if men[i] == "block":
			Blocky.hide_skins(model)
			Blocky.body(skel, Blocky.LOOKS.raider)
		else:
			var parts: PackedStringArray = String(men[i]).split(":")
			if parts[0] == "lowpoly":
				LowPoly.dress(skel, parts[1], Args.has("--outline"))
			elif parts[0] == "carved":
				CarvedBody.dress(skel, parts[1], Args.has("--outline"))
			else:
				PolyBody.dress(skel, parts[1], parts[0])
		var grip := BoneAttachment3D.new()
		grip.bone_name = "hand_r"
		skel.add_child(grip)
		var w: Node3D = CarvedBody.sword() if String(men[i]).begins_with("carved:") or String(men[i]).begins_with("lowpoly:") else Sword.new(t.weapon)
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
	var single := men.size() == 1
	var dist := Args.number("--dist", 2.6 if single else 1.6 + men.size() * 1.05)
	cam.position = Vector3(sin(r) * dist, 1.3, cos(r) * dist)
	cam.look_at(Vector3(0, 1.05 if single else 0.95, 0), Vector3.UP)
	cam.make_current()
