class_name GangLooks
extends RefCounted
## A bandit gang's mark on a man's head, in its colour (GangStyles "mark"): a hood, a headband, a
## flat cap, or a scarf over the face. Men in helmets (Armour) show none.

const BLOCKS := {
	"hood": [[Vector3(0.31, 0.08, 0.31), Vector3(0, 0.27, -0.01)], [Vector3(0.31, 0.26, 0.06), Vector3(0, 0.15, -0.14)],
		[Vector3(0.04, 0.22, 0.28), Vector3(0.15, 0.16, -0.01)], [Vector3(0.04, 0.22, 0.28), Vector3(-0.15, 0.16, -0.01)]],
	"band": [[Vector3(0.29, 0.05, 0.29), Vector3(0, 0.21, -0.01)]],
	"cap": [[Vector3(0.3, 0.06, 0.34), Vector3(0, 0.27, 0.02)]],
	"scarf": [[Vector3(0.28, 0.08, 0.06), Vector3(0, 0.06, 0.13)]],
}


static func mark(r: Raider, style: String) -> void:
	if style == "" or r.T.has("gear") or Armour.helmed(r.kit):
		return
	var mat := Mats.flat(GangStyles.colour(style).lightened(0.08))
	var front := Blocky._front(r.skel)
	for blk in BLOCKS.get(str(GangStyles.style(style).get("mark", "")), []):
		Blocky._block(r.skel, "Head", blk[0], mat, blk[1], front)


## The Order of the White Hart's surcoat: white over the chest and belly, over whatever armour,
## with a dark hart's antlers on the breast.
static func surcoat(r: Raider) -> void:
	var white := Mats.flat(Color("e4e7ea"))
	var dark := Mats.flat(Color("5a2a22"))
	var front := Blocky._front(r.skel)
	Blocky._block(r.skel, "spine_03", Vector3(0.5, 0.36, 0.06), white, Vector3(0, 0.08, 0.17), front)
	Blocky._block(r.skel, "spine_01", Vector3(0.44, 0.3, 0.06), white, Vector3(0, 0.02, 0.16), front)
	Blocky._block(r.skel, "spine_03", Vector3(0.05, 0.14, 0.02), dark, Vector3(0, 0.1, 0.205), front)
	for x in [-0.06, 0.06]:
		Blocky._block(r.skel, "spine_03", Vector3(0.04, 0.1, 0.02), dark, Vector3(x * 1.6, 0.17, 0.205), front)


## The Sultan's men: a white turban wound over a bare head (a turban helm has its own wrap).
static func turban(r: Raider) -> void:
	if r.T.has("gear") or Armour.helmed(r.kit):
		return
	var cloth := Mats.flat(Color("e7e1d2"))
	var front := Blocky._front(r.skel)
	Blocky._block(r.skel, "Head", Vector3(0.32, 0.12, 0.32), cloth, Vector3(0, 0.25, -0.01), front)
	Blocky._block(r.skel, "Head", Vector3(0.24, 0.06, 0.24), cloth, Vector3(0, 0.33, -0.01), front)
