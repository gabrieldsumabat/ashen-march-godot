extends SceneTree
## Bakes the eight ground layers from the Poly Haven photographs, as the browser version did:
## each brought to the tone its place is lit for, with its height in the alpha channel.
##   godot --headless --path . -s res://tools/bake_ground.gd
## Writes assets/drawn/ground_<n>.png (0 grass, 1 dirt, 2 mud, 3 cobble, 4 flagstone, 5 planks,
## 6 forest floor, 7 silt).

const SIZE := 1024
const LAYERS := ["leafy_grass", "dirt", "brown_mud", "mossy_cobblestone", "rock_tile_floor", "old_wood_floor", "forest_ground_04", "river_small_rocks"]
const TONE := [[50, 58, 31], [78, 67, 52], [48, 40, 29], [90, 88, 80], [94, 92, 87], [84, 65, 44], [60, 52, 37], [52, 52, 40]]
const KEEP := 0.4


func _initialize() -> void:
	for i in LAYERS.size():
		var colour := _load("res://assets/polyhaven/tex/%s_diff.jpg" % LAYERS[i])
		var height := _load("res://assets/polyhaven/tex/%s_disp.jpg" % LAYERS[i])
		_tone(colour, TONE[i])
		_pack_height(colour, height)
		var out := "res://assets/drawn/ground_%d.png" % i
		colour.save_png(ProjectSettings.globalize_path(out))
		print("baked ", out)
	quit()


func _load(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.convert(Image.FORMAT_RGBA8)
	if img.get_width() != SIZE:
		img.resize(SIZE, SIZE, Image.INTERPOLATE_BILINEAR)
	return img


## Moves the picture's mean colour to the target, keeping some of its own hue.
func _tone(img: Image, target: Array) -> void:
	var sum := Vector3.ZERO
	for y in SIZE:
		for x in SIZE:
			var c := img.get_pixel(x, y)
			sum += Vector3(c.r, c.g, c.b)
	var mean := sum / float(SIZE * SIZE) * 255.0
	var t := Vector3(target[0], target[1], target[2])
	var all := (t.x + t.y + t.z) / (mean.x + mean.y + mean.z)
	var k := Vector3.ZERO
	for q in 3:
		var own := t[q] / maxf(mean[q], 0.001)
		k[q] = own + (all - own) * KEEP
	for y in SIZE:
		for x in SIZE:
			var c := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(minf(c.r * k.x, 1.0), minf(c.g * k.y, 1.0), minf(c.b * k.z, 1.0), 1.0))


## The height map stretched to 0..1, in alpha.
func _pack_height(img: Image, height: Image) -> void:
	var lo := 1.0
	var hi := 0.0
	for y in SIZE:
		for x in SIZE:
			var v := height.get_pixel(x, y).r
			lo = minf(lo, v)
			hi = maxf(hi, v)
	var k := 1.0 / maxf(hi - lo, 0.001)
	for y in SIZE:
		for x in SIZE:
			var c := img.get_pixel(x, y)
			c.a = (height.get_pixel(x, y).r - lo) * k
			img.set_pixel(x, y, c)
