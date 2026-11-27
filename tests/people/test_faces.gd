extends TestCase
## The traders' faces: each trader's look and pieces, the moods, and a live Portrait's eyes, brows
## and mouth (blinking, speaking, taking a mood), and the studio sharing one face among its users.

const TRADER_IDS := ["maud", "ysolde", "osric", "anselm", "brand"]
const BODY_KEYS := ["skin", "shirt", "sleeve", "pants", "boots", "hair", "belt"]
const STEP := 1.0 / 60.0


func when_each_trader_is_looked_up_then_their_look_has_every_body_colour_and_pieces() -> void:
	for id: String in TRADER_IDS:
		expect(Faces.has(id), id + " has a face")
		var entry := Faces.of(id)
		var look: Dictionary = entry.get("look", {})
		for key: String in BODY_KEYS:
			expect(look.get(key) is Color, "%s's look has %s" % [id, key])
		var pieces: Array = entry.get("pieces", [])
		expect(pieces.size() >= 5, id + " has their own pieces")
		for p: Array in pieces:
			expect(look.has(p[2]), "%s's look has the colour %s" % [id, p[2]])


func when_the_trader_book_is_read_then_every_trader_in_it_has_a_face() -> void:
	for id: String in TraderDb.TRADERS:
		expect(Faces.has(id), id + " has a face")


func when_a_mood_is_unknown_then_the_face_is_plain() -> void:
	expect_eq(Faces.mood("baffled"), Faces.mood("plain"))


func when_any_of_the_six_moods_is_asked_for_then_it_shapes_every_part() -> void:
	for m: String in ["plain", "glad", "stern", "sad", "sly", "angry"]:
		expect(Faces.MOODS.has(m), m + " is a mood")
		for key: String in Faces.mood("plain"):
			expect(Faces.mood(m).has(key), "%s sets %s" % [m, key])


func when_a_portrait_is_built_then_its_eyes_brows_and_mouth_hang_on_the_head() -> void:
	var p := Portrait.new("osric")
	for part: String in ["Eye_L", "Eye_R", "Brow_L", "Brow_R", "Mouth", "Mouth_L", "Mouth_R", "Teeth"]:
		var mi := p.find_child(part, true, false) as MeshInstance3D
		expect(mi != null, "has " + part)
		if mi != null:
			expect_eq(String((mi.get_parent() as BoneAttachment3D).bone_name), "Head", part + " is on the head")
	p.free()


func when_a_portrait_talks_then_its_mouth_opens_and_shuts_between_words() -> void:
	var p := Portrait.new("maud")
	p.mood = "plain"
	_run(p, 1.0)
	p.talking = true
	var widest := 0.0
	var shuttest := 1.0
	for i in 240:
		p.step(STEP)
		widest = maxf(widest, p.mouth_open())
		shuttest = minf(shuttest, p.mouth_open())
	expect(widest > 0.6, "opens wide, got %f" % widest)
	expect(shuttest < 0.15, "shuts, got %f" % shuttest)
	p.free()


func when_a_portrait_stops_talking_then_its_mouth_closes() -> void:
	var p := Portrait.new("brand")
	p.mood = "plain"
	p.talking = true
	_run(p, 2.0)
	p.talking = false
	_run(p, 1.0)
	expect(p.mouth_open() < 0.05, "closed, got %f" % p.mouth_open())
	p.free()


func when_the_mood_turns_angry_then_the_brows_come_down_and_in() -> void:
	var p := Portrait.new("anselm")
	p.mood = "plain"
	_run(p, 1.5)
	var brow := p.find_child("Brow_R", true, false) as MeshInstance3D
	var plain_y := brow.position.y
	var plain_roll := absf(brow.transform.basis.get_euler().z)
	p.mood = "angry"
	_run(p, 1.5)
	expect(brow.position.y < plain_y - 0.008, "brow lowered")
	expect(absf(brow.transform.basis.get_euler().z) > plain_roll + 0.3, "brow tilted")
	p.free()


func when_seven_seconds_pass_then_the_eyes_have_blinked() -> void:
	var p := Portrait.new("ysolde")
	p.mood = "plain"
	var eye := p.find_child("Eye_L", true, false) as MeshInstance3D
	var open_height := eye.transform.basis.get_scale().y
	var lowest := open_height
	for i in 420:
		p.step(STEP)
		lowest = minf(lowest, eye.transform.basis.get_scale().y)
	expect(lowest < open_height * 0.4, "eye squashed shut, lowest %f" % lowest)
	p.free()


func when_two_screens_ask_for_one_face_then_the_studio_makes_it_once() -> void:
	var holder := Node.new()
	PortraitStudio.attach(holder)
	var first := PortraitStudio.texture("maud")
	var second := PortraitStudio.texture("maud")
	expect(first != null, "a texture")
	expect(first == second, "the same texture")
	expect_eq(holder.find_children("Portrait_*", "", true, false).size(), 1)
	expect(PortraitStudio.texture("nobody") == null, "no face for an unknown id")
	holder.free()


func _run(p: Portrait, seconds: float) -> void:
	for i in int(seconds / STEP):
		p.step(STEP)
