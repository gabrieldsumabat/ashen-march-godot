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
