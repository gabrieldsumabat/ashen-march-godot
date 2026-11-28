extends RefCounted
## The great helm, in the D10 faceted style: a twelve-sided drum with a sharp ridge (the prow) down
## the face, eye slits between a riveted brow band and the lower face plate, a reinforcing cross in
## the trim colour, crosses of breathing holes on both cheeks, a rolled lower edge and a crown
## plate ringed with rivets. Variants:
##   flat       the classic flat-topped helm
##   sugarloaf  the crown rises to a point, the ridge running up to it
##   crowned    flat-topped, under a spiked iron crown and a twisted wreath, cloth mantling down the back
##   cross      the sight is a cross-shaped slit (no strap down the face)
## All of it is held by the Head bone (the mantling blends into the neck and back).

const SIDES := 12
const DEPTH := 1.1          # front to back over side to side
const RIDGE_WIDTH := 0.8    # radians either side of the front over which the prow falls away

## [height, radius, prow] from the helm's bottom edge, in metres for a head of size 1.
const DRUM := [[0.0, 0.133, 0.03], [0.025, 0.127, 0.036], [0.12, 0.125, 0.044], [0.2, 0.124, 0.042], [0.27, 0.122, 0.03], [0.305, 0.117, 0.016]]
const FLAT_TOP := [[0.305, 0.117, 0.016], [0.322, 0.106, 0.006], [0.334, 0.06, 0.0], [0.338, 0.0, 0.0]]
const SUGARLOAF := [[0.305, 0.117, 0.016], [0.355, 0.096, 0.014], [0.405, 0.062, 0.006], [0.44, 0.026, 0.002], [0.452, 0.0, 0.0]]

static var _profile: Array = DRUM

const SIGHT := 0.198        # the slit's height
const BROW := [0.214, 0.244]
const FACE_EDGE := [0.168, 0.186]


static func build(m, base: Vector3, s: float, variant: String) -> void:
	var b := base + Vector3(0, -0.085, 0) * s
	var hold: Array = m.w([["Head", 1]])
	var top: Array = SUGARLOAF if variant == "sugarloaf" else FLAT_TOP
	var profile: Array = DRUM.duplicate()
	profile.append_array(top.slice(1))
	_profile = profile
	_shell(m, "metal", b, profile, s, hold)
	_band(m, "metal_dark", b, 0.0, 0.022, 0.006, s, hold)                          # rolled lower edge
	_band(m, "trim", b, BROW[0], BROW[1], 0.007, s, hold)                          # brow band, all round
	_band(m, "metal", b, FACE_EDGE[0], FACE_EDGE[1], 0.005, s, hold, 1.45)         # the face plate's upper edge
	if variant != "sugarloaf":
		_band(m, "metal_dark", b, 0.3, 0.316, 0.005, s, hold)                      # the crown plate's lip
		_rivets(m, b, 0.309, 16, 0.009, s, hold)
	_rivets(m, b, (BROW[0] + BROW[1]) * 0.5, 14, 0.011, s, hold)
	_rivets(m, b, 0.011, 16, 0.009, s, hold)
	if variant == "cross":
		_slit(m, b, s, hold, true)
		_strap(m, b, BROW[1], 0.3, s, hold)
	else:
		_slit(m, b, s, hold, false)
		_strap(m, b, 0.025, FACE_EDGE[0], s, hold)
		_strap(m, b, BROW[1], 0.43 if variant == "sugarloaf" else 0.3, s, hold)
	for side in [1.0, -1.0]:
		_breaths(m, b, side * 0.62, 0.1, s, hold)
	if variant == "crowned":
		_crown(m, b, s, hold)
		_mantling(m, b, s)


# --- surface ------------------------------------------------------------------------------------

## The point on the helm's surface at angle 'a' round from the front (positive to the helm's left)
## at height 'y', 'out' metres proud of it.
static func surface(b: Vector3, a: float, y: float, s: float, out := 0.0) -> Vector3:
	var p := _profile_at(y)
	var r: float = p.x + out
	var prow: float = p.y + out * 0.5
	var w := wrapf(a, -PI, PI)
	return b + Vector3(sin(a) * r, y, cos(a) * r * DEPTH + prow * maxf(0.0, 1.0 - absf(w) / RIDGE_WIDTH)) * s


## The surface's axes at a point: x along the ring, y up, z out of the helm.
static func frame_at(b: Vector3, a: float, y: float, s: float) -> Basis:
	var t := (surface(b, a + 0.01, y, s) - surface(b, a - 0.01, y, s)).normalized()
	var n := t.cross(Vector3.UP).normalized()
	return Basis(t, n.cross(t).normalized(), n)


static func _profile_at(y: float) -> Vector2:
	var pts: Array = _profile
	if y <= pts[0][0]:
		return Vector2(pts[0][1], pts[0][2])
	for i in pts.size() - 1:
		if y <= pts[i + 1][0]:
			var t: float = (y - pts[i][0]) / (pts[i + 1][0] - pts[i][0])
			return Vector2(lerpf(pts[i][1], pts[i + 1][1], t), lerpf(pts[i][2], pts[i + 1][2], t))
	var last: Array = pts[pts.size() - 1]
	return Vector2(last[1], last[2])


## Rings of [height, radius, prow] joined into a faceted shell, a vertex exactly on the ridge.
static func _shell(m, key: String, b: Vector3, rings: Array, s: float, hold: Array, a_from := 0.0, a_to := TAU) -> void:
	var full := is_equal_approx(a_to - a_from, TAU)
	var count := SIDES if full else SIDES + 1
	var pts := []
	for rg in rings:
		var ring := []
		for j in count:
			var a: float = a_from + (a_to - a_from) * float(j) / SIDES
			var w: float = wrapf(a, -PI, PI)
			ring.append(b + Vector3(sin(a) * rg[1], rg[0], cos(a) * rg[1] * DEPTH + rg[2] * maxf(0.0, 1.0 - absf(w) / RIDGE_WIDTH)) * s)
		pts.append(ring)
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)]
	for i in rings.size() - 1:
		var inside: Vector3 = b + Vector3(0, (rings[i][0] + rings[i + 1][0]) * 0.5, 0.01) * s
		for j in SIDES:
			var j2 := (j + 1) % count
			m.tri(key, [pts[i][j], pts[i][j2], pts[i + 1][j]], [hold, hold, hold], uv, inside)
			m.tri(key, [pts[i][j2], pts[i + 1][j2], pts[i + 1][j]], [hold, hold, hold], uv, inside)


## A band round the helm from y0 to y1, standing 'out' proud; 'half' limits it to the front.
static func _band(m, key: String, b: Vector3, y0: float, y1: float, out: float, s: float, hold: Array, half := PI) -> void:
	var r0 := _profile_at(y0)
	var r1 := _profile_at(y1)
	var rings := [[y0, r0.x + out, r0.y + out * 0.5], [y1, r1.x + out, r1.y + out * 0.5]]
	_shell(m, key, b, rings, s, hold, -half, half if half < PI else TAU - half)


static func _rivets(m, b: Vector3, y: float, count: int, out: float, s: float, hold: Array) -> void:
	for i in count:
		var a := TAU * (i + 0.5) / count
		m.box("buckle", surface(b, a, y, s, out), Vector3(0.0055, 0.0055, 0.004) * s, hold, frame_at(b, a, y, s))


## The sight: a dark slit either side of the ridge at eye height, following the curve; with
## 'cross', a slit down the ridge as well.
static func _slit(m, b: Vector3, s: float, hold: Array, cross: bool) -> void:
	var y := SIGHT
	for side in [1.0, -1.0]:
		for a in [0.11, 0.27, 0.43, 0.59, 0.75, 0.91, 1.07]:
			var aa: float = side * a
			m.box("dark", surface(b, aa, y, s, 0.001), Vector3(0.013, 0.012, 0.004) * s, hold, frame_at(b, aa, y, s))
	if cross:
		m.box("dark", surface(b, 0.0, y, s, 0.001), Vector3(0.014, 0.0105, 0.004) * s, hold, frame_at(b, 0.0, y, s))
		for k in 4:
			var yy := y - 0.028 - k * 0.026
			m.box("dark", surface(b, 0.0, yy, s, 0.001), Vector3(0.009, 0.014, 0.004) * s, hold, frame_at(b, 0.0, yy, s))


## The reinforcing strap down the ridge, from y0 to y1, in short segments that follow its curve.
static func _strap(m, b: Vector3, y0: float, y1: float, s: float, hold: Array) -> void:
	var n := maxi(1, int(ceil((y1 - y0) / 0.035)))
	for k in n:
		var a0 := y0 + (y1 - y0) * float(k) / n
		var a1 := y0 + (y1 - y0) * float(k + 1) / n
		var p0 := surface(b, 0.0, a0, s, 0.004)
		var p1 := surface(b, 0.0, a1, s, 0.004)
		var up := (p1 - p0).normalized()
		var n_out := Vector3(1, 0, 0).cross(up).normalized()
		m.box("trim", (p0 + p1) * 0.5, Vector3(0.013, p0.distance_to(p1) * 0.5 + 0.001, 0.004 * s) * Vector3(s, 1, 1), hold, Basis(Vector3(1, 0, 0), up, n_out))


## Breathing holes in a cross on the cheek round angle 'a'.
static func _breaths(m, b: Vector3, a: float, y: float, s: float, hold: Array) -> void:
	var holes := [Vector2(0, 0)]
	for k in [1, 2]:
		holes.append_array([Vector2(k * 0.085, 0), Vector2(-k * 0.085, 0), Vector2(0, k * 0.024), Vector2(0, -k * 0.024)])
	for h in holes:
		var aa: float = a + h.x
		var yy: float = y + h.y
		m.box("dark", surface(b, aa, yy, s, 0.001), Vector3(0.0045, 0.0045, 0.004) * s, hold, frame_at(b, aa, yy, s))


## A crown of iron spikes round the top edge over a twisted wreath (torse) of livery and trim.
static func _crown(m, b: Vector3, s: float, hold: Array) -> void:
	var y := 0.318
	_band(m, "metal_dark", b, 0.3, 0.33, 0.012, s, hold)
	for i in 12:
		var a := TAU * i / 12.0
		var at := surface(b, a, y + 0.012, s, 0.006)
		var tall: float = 0.075 if i % 2 == 0 else 0.045
		m.wedge("metal_dark", at + Vector3(0, tall, 0) * s, at + Vector3(0, 0.0, 0) * s + frame_at(b, a, y, s).z * 0.012 * s,
			at - frame_at(b, a, y, s).x * 0.016 * s, at + frame_at(b, a, y, s).x * 0.016 * s, hold)
	for i in 16:
		var a := TAU * (i + 0.5) / 16.0
		m.box("livery" if i % 2 == 0 else "trim", surface(b, a, 0.336, s, -0.02), Vector3(0.024, 0.013, 0.02) * s, hold,
			frame_at(b, a, 0.3, s) * Basis(Vector3.BACK, 0.5))


## Cloth hanging from the crown down the back of the helm onto the shoulders, cut ragged.
static func _mantling(m, b: Vector3, s: float) -> void:
	var rows := [[0.33, 0.1, m.w([["Head", 1]])], [0.2, 0.15, m.w([["Head", 1]])], [0.02, 0.165, m.w([["Head", 0.6], ["neck_01", 0.4]])],
		[-0.14, 0.2, m.w([["neck_01", 0.4], ["spine_03", 0.6]])]]
	var a_from := PI - 1.15
	var a_to := PI + 1.15
	var n := 8
	var pts := []
	for r in rows.size():
		var ring := []
		for j in n + 1:
			var a: float = a_from + (a_to - a_from) * float(j) / n
			var y: float = rows[r][0]
			if r == rows.size() - 1:
				y -= 0.05 * (0.5 + 0.5 * sin(j * 2.3))
			ring.append(b + Vector3(sin(a) * rows[r][1], y, cos(a) * rows[r][1] * DEPTH - 0.012) * s)
		pts.append(ring)
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)]
	for r in rows.size() - 1:
		var inside: Vector3 = b + Vector3(0, (rows[r][0] + rows[r + 1][0]) * 0.5, 0.0) * s
		for j in n:
			var w0: Array = rows[r][2]
			var w1: Array = rows[r + 1][2]
			m.tri("livery", [pts[r][j], pts[r][j + 1], pts[r + 1][j]], [w0, w0, w1], uv, inside)
			m.tri("livery", [pts[r][j + 1], pts[r + 1][j + 1], pts[r + 1][j]], [w0, w1, w1], uv, inside)
