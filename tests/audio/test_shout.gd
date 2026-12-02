extends TestCase


## A plain tone, as a calmly read line stands in for here.
func _tone(n: int, amp: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		s[i] = amp * sin(i * 0.05)
	return s


func when_a_line_is_shouted_then_it_is_quicker_and_peaks_just_under_full() -> void:
	var out := Shout.of(_tone(22050, 0.2))
	expect_near(float(out.size()), 22050.0 / Shout.PITCH, 2.0)
	var peak := 0.0
	for v in out:
		peak = maxf(peak, absf(v))
	expect_near(peak, Shout.PEAK, 0.01)


func when_a_line_is_shouted_then_it_is_pushed_loud_all_through() -> void:
	var calm := _tone(22050, 0.5)
	var out := Shout.of(calm)
	expect(_rms(out) / Shout.PEAK > _rms(calm) / 0.5 * 1.15, "driven: louder for its peak than the calm read")


func _rms(s: PackedFloat32Array) -> float:
	var sum := 0.0
	for v in s:
		sum += v * v
	return sqrt(sum / s.size())
