class_name ClearingGrid
extends RefCounted
## The ground of the combat test, as a grid a raid's world can be built from (TileWorld): a
## clearing of trodden earth in a wood, a track leading out of it to the south, a fire's place
## in the middle. Made, not read from a file.

const TRACK_HALF := 2.0    # the track's half width, metres
const OPEN_HALF := 9.0     # south of the clearing no tree stands this near the track, so the wood is seen into
const THICKET := 0.11      # of the tiles left to the wood, the share a tree stands on
const WHOLE_TREES := 28.0  # trees this near the clearing are seen close and are the whole ones; beyond, the lighter


## side: tiles along each edge; clearing: its middle, in metres; radius: of its bare earth;
## trees_from: no tree stands nearer its middle than this; wooded: false leaves it open grass.
static func build(side: int, tile: float, clearing: Vector2, radius: float, trees_from: float, wooded: bool, rng: RandomNumberGenerator) -> TileLayout:
	var layout := TileLayout.blank("clearing", side, tile)
	for y in side:
		for x in side:
			var t := Vector2i(x, y)
			var at := layout.tile_centre(t)
			var out := at.distance_to(clearing)
			var south := at.y > clearing.y
			var roll := rng.randf()
			if out < radius or (south and absf(at.x - clearing.x) < TRACK_HALF):
				layout.put(t, TileLayout.DIRT)
			elif out < radius + tile * 1.5 and roll < 0.5:
				layout.put(t, TileLayout.MUD)
			elif wooded and out >= trees_from and not (south and absf(at.x - clearing.x) < OPEN_HALF) and roll < THICKET:
				layout.put(t, TileLayout.TREE)
	var middle := (clearing + Vector2.ONE * layout.half_size()) / tile
	layout.data = {"props": [], "fires": [{"kind": "fire", "x": middle.x, "y": middle.y}], "buildings": [],
		"env": {"trees": [0.3, 0.55, 0.15], "whole_trees_within": [clearing.x, clearing.y, WHOLE_TREES]}}
	return layout
