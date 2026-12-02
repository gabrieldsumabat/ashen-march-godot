extends TestCase
## The traders' faces: each trader's own body and clothes, the moods, a face's life (blinking,
## speaking, taking a mood), a live Portrait drawing it, and the studio sharing one face among its
## users.

const TRADER_IDS := ["maud", "ysolde", "osric", "anselm", "brand"]
const STEP := 1.0 / 60.0


func when_each_trader_is_looked_up_then_they_have_a_body_of_their_own_and_forged_clothes() -> void:
	var bodies := {}
	for id: String in TRADER_IDS:
		expect(Faces.has(id), id + " has a face")
		var entry := Faces.of(id)
		bodies[entry.body] = true
		for piece: String in [entry.body, entry.hair, entry.beard]:
			expect(piece == "" or FileAccess.file_exists("res://assets/people/%s.glb" % piece), "%s's %s" % [id, piece])
		for slot: String in entry.wear:
			expect_eq(str(WornDb.PIECES[entry.wear[slot]].slot), slot, id)
		expect(MoveKeys.MOVES.has(str(entry.idle)), "%s stands in %s" % [id, entry.idle])
		expect(Faces.MOODS.has(str(entry.rest)), id)
	expect_eq(bodies.size(), TRADER_IDS.size(), "no two traders share a body")


func when_the_trader_book_is_read_then_every_trader_in_it_has_a_face() -> void:
	for id: String in TraderDb.TRADERS:
		expect(Faces.has(id), id + " has a face")


func when_someone_has_no_face_of_their_own_then_they_look_like_anyone() -> void:
	expect_eq(str(Faces.look_of("nobody").body), "body")
	expect_eq(str(Faces.look_of("osric").body), "body_osric")


func when_a_mood_is_unknown_then_the_face_is_plain() -> void:
	expect_eq(Faces.mood("baffled"), Faces.mood("plain"))


func when_any_of_the_six_moods_is_asked_for_then_it_only_names_shapes_a_face_has() -> void:
	for m: String in ["plain", "glad", "stern", "sad", "sly", "angry"]:
		expect(Faces.MOODS.has(m), m + " is a mood")
		for shape: String in Faces.mood(m):
			expect(Faces.SHAPES.has(shape), "%s sets %s" % [m, shape])


func when_a_face_talks_then_its_mouth_opens_and_shuts_between_words() -> void:
	var life := FaceLife.new(7)
	_run(life, 1.0)
	life.talking = true
	var widest := 0.0
	var shuttest := 1.0
	for i in 240:
		life.step(STEP)
		widest = maxf(widest, life.mouth_open())
		shuttest = minf(shuttest, life.mouth_open())
	expect(widest > 0.6, "opens wide, got %f" % widest)
	expect(shuttest < 0.15, "shuts, got %f" % shuttest)


func when_a_face_stops_talking_then_its_mouth_closes() -> void:
	var life := FaceLife.new(3)
	life.talking = true
	_run(life, 2.0)
	life.talking = false
	_run(life, 1.0)
	expect(life.mouth_open() < 0.05, "closed, got %f" % life.mouth_open())
	expect(float(life.shapes().mouth_open) < 0.05)


func when_the_mood_turns_angry_then_the_brows_come_down() -> void:
	var life := FaceLife.new(11)
	_run(life, 1.5)
	expect(float(life.shapes().brow_down) < 0.05)
	life.mood = "angry"
	_run(life, 1.5)
	expect(float(life.shapes().brow_down) > 0.9, "brows down")
	life.mood = "plain"
	_run(life, 1.5)
	expect(float(life.shapes().brow_down) < 0.05, "and back")


func when_a_face_rests_in_a_mood_then_it_starts_in_it() -> void:
	expect(float(FaceLife.new(1, "glad").shapes().smile) > 0.5)


func when_seven_seconds_pass_then_both_eyes_have_blinked() -> void:
	var life := FaceLife.new(5)
	var most := 0.0
	for i in 420:
		life.step(STEP)
		most = maxf(most, minf(float(life.shapes().blink_l), float(life.shapes().blink_r)))
	expect(most > 0.9, "eyes shut, most %f" % most)


func when_any_shape_is_asked_of_a_face_then_it_is_between_nought_and_one() -> void:
	var life := FaceLife.new(9, "glad")
	life.talking = true
	for i in 600:
		life.step(STEP)
		var now := life.shapes()
		for shape: String in Faces.SHAPES:
			expect(float(now[shape]) >= 0.0 and float(now[shape]) <= 1.0, shape)


func when_a_portrait_is_built_then_the_traders_own_head_has_every_shape_of_a_face() -> void:
	var p := Portrait.new("osric")
	var body := p.find_child("BodyOsric", true, false) as MeshInstance3D
	expect(body != null, "his own body")
	if body != null:
		for shape: String in Faces.SHAPES:
			expect(body.find_blend_shape_by_name(shape) >= 0, shape)
	expect(p.find_child("BeardOsric", true, false) != null, "his beard")
	expect(p.find_child("SmithApron", true, false) != null, "his apron")
	p.free()


func when_a_portrait_talks_then_the_mouth_it_draws_opens() -> void:
	var p := Portrait.new("maud")
	p.talking = true
	var widest := 0.0
	for i in 240:
		p.step(STEP)
		widest = maxf(widest, p.drawn("mouth_open"))
	expect(widest > 0.4, "drawn open, got %f" % widest)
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


func _run(life: FaceLife, seconds: float) -> void:
	for i in int(seconds / STEP):
		life.step(STEP)
