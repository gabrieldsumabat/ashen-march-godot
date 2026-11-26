class_name WavFile
extends RefCounted
## Reads a WAV file as it came from a sound pack (16-, 24- or 32-bit PCM, or 32-bit float; any
## number of channels) into mono samples, so the voice baker can make small copies of it.

var rate := 0
var samples := PackedFloat32Array()


## Null if the file is not a WAV this can read.
static func read(path: String) -> WavFile:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var b := f.get_buffer(f.get_length())
	if b.size() < 44 or b.slice(0, 4).get_string_from_ascii() != "RIFF" or b.slice(8, 12).get_string_from_ascii() != "WAVE":
		return null
	var fmt := 0
	var channels := 1
	var bits := 16
	var w := WavFile.new()
	var p := 12
	while p + 8 <= b.size():
		var id := b.slice(p, p + 4).get_string_from_ascii()
		var size := b.decode_u32(p + 4)
		var body := p + 8
		if id == "fmt ":
			fmt = b.decode_u16(body)
			channels = b.decode_u16(body + 2)
			w.rate = b.decode_u32(body + 4)
			bits = b.decode_u16(body + 14)
			if fmt == 0xFFFE:
				fmt = b.decode_u16(body + 24)   # extensible: the real format leads the sub-format GUID
		elif id == "data":
			w.samples = _decode(b, body, mini(size, b.size() - body), fmt, channels, bits)
			return w if w.rate > 0 else null
		p = body + size + (size & 1)
	return null


static func _decode(b: PackedByteArray, at: int, size: int, fmt: int, channels: int, bits: int) -> PackedFloat32Array:
	var step := bits / 8
	var frames := size / (step * channels)
	var out := PackedFloat32Array()
	out.resize(frames)
	for i in frames:
		var sum := 0.0
		for c in channels:
			var q := at + (i * channels + c) * step
			match bits:
				16:
					sum += b.decode_s16(q) / 32768.0
				24:
					var v := b[q] | (b[q + 1] << 8) | (b[q + 2] << 16)
					sum += (v - (1 << 24) if v & 0x800000 else v) / 8388608.0
				32:
					sum += b.decode_float(q) if fmt == 3 else b.decode_s32(q) / 2147483648.0
		out[i] = sum / channels
	return out


## The same sound at another sample rate (a box filter against aliasing, then straight lines
## between samples).
func resampled(to_rate: int) -> PackedFloat32Array:
	var ratio := float(rate) / float(to_rate)
	var width := maxi(1, int(ratio))
	var smooth := PackedFloat32Array()
	smooth.resize(samples.size())
	var acc := 0.0
	for i in samples.size():
		acc += samples[i]
		if i >= width:
			acc -= samples[i - width]
		smooth[i] = acc / mini(i + 1, width)
	var n := int(samples.size() / ratio)
	var out := PackedFloat32Array()
	out.resize(n)
	for j in n:
		var x := j * ratio
		var k := int(x)
		var t := x - k
		var a := smooth[mini(k, smooth.size() - 1)]
		var c := smooth[mini(k + 1, smooth.size() - 1)]
		out[j] = a + (c - a) * t
	return out
