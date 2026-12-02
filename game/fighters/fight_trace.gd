class_name FightTrace
extends RefCounted
## What the fighters print to be checked from the console (the arena, and a raid run with --trace),
## one kind of line each, and the counts the TALLY line sums. A raid's lines follow from its seed,
## so tools/replay.sh diffs them between two versions of the code; the timings, which do not, are
## kept to the MINDS line.
##   EV     something that happened to a man, as his log tells it
##   BLOW   an enemy's blow, and whether it came to his man or fell short
##   STUCK  a man held fast on his way, and what he was pressed against
##   TALLY  the counts so far
##   MINDS  what every man's thinking and walking cost a frame

static var on := false
static var stretches := 0      # stretches men meant to walk (StuckWatch)
static var stuck := 0          # and those they stood stuck through
static var blows := 0          # blows swung
static var landed := 0         # of them, those that came to someone
static var checked := 0        # blows let go unswung
static var mind_us := 0        # microseconds spent on every man's frame
static var way_us := 0         # and of that on finding ways


static func event(who: String, text: String) -> void:
	if on:
		print("EV %.2f %s: %s" % [Fighter.now(), who, text])


static func check(who: String) -> void:
	checked += 1
	event(who, "checks his blow")


## reach: of the blow; off: how far his man stood from him.
static func blow(who: String, anim: String, reach: float, off: float, came: bool) -> void:
	blows += 1
	landed += 1 if came else 0
	if on:
		print("BLOW %.2f %s %s reach %.2f, his man %.2f m off: %s" % [Fighter.now(), who, anim, reach, off, "came to him" if came else "short"])


## in_a_row: times stuck without getting clear; against: what holds him; goal and way: where he
## was going and the corners he meant to turn.
static func held(who: String, role: String, at: Vector3, in_a_row: int, against: String, goal: Variant, way: Array) -> void:
	stuck += 1
	if on:
		print("STUCK %.1f %s %s at (%.1f, %.1f) %d in a row, against %s, going to %s by %s" % [Fighter.now(), who, role, at.x, at.z, in_a_row, against, str(goal), str(way)])


static func tally(elapsed: float, extra := "") -> void:
	print("TALLY t=%.0f stretches %d stuck %d blows %d landed %d checked %d%s" % [elapsed, stretches, stuck, blows, landed, checked, extra])


## frames: physics frames so far; frame_ms: what a frame took all told, by the clock.
static func minds(frames: int, frame_ms: float) -> void:
	var per_frame := 1000.0 * maxf(frames, 1)
	print("MINDS %.2f ms a frame all told, %.2f ms of it every man's thinking and walking, %.2f ms finding ways" % [frame_ms, mind_us / per_frame, way_us / per_frame])
