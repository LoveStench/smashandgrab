extends SceneTree
## Synthesises the Stage 1 placeholder sound effects (status: placeholder in
## the manifest). 16-bit mono 44.1 kHz WAV, peak-normalised to -1 dBFS.
## Deterministic (fixed noise seed): rerunning gives identical files.
## Run from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_placeholder_audio.gd

const OUT := "res://assets/audio/raid/"
const RATE := 44100
const PEAK := 0.89

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for cue: String in _recipes():
		_rng.seed = hash(cue)
		_save(_recipes()[cue].call(), cue)
	print("placeholder audio written to ", OUT)
	quit()


func _recipes() -> Dictionary:
	return {
		"rifle_shot": func() -> PackedFloat32Array:
			return _mix(_noise(0.12, 0.03, 0.5), _sweep(0.12, 140, 60, 0.05)),
		"revolver_shot": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(0.05, 0.01, 0.95), _noise(0.6, 0.16, 0.3)),
				_sweep(0.6, 130, 32, 0.2),
			),
		"ammo_empty": func() -> PackedFloat32Array:
			return _concat(
				[_square(0.012, 1800, 0.006), _silence(0.05), _square(0.012, 1200, 0.006)]
			),
		"melee_swing": func() -> PackedFloat32Array:
			return _whoosh(0.18, 0.15, 0.6),
		"melee_hit": func() -> PackedFloat32Array:
			return _mix(_sweep(0.14, 95, 45, 0.06), _noise(0.03, 0.008, 0.7)),
		"dash": func() -> PackedFloat32Array:
			return _whoosh(0.22, 0.3, 0.9),
		"enemy_hit": func() -> PackedFloat32Array:
			return _mix(_noise(0.06, 0.01, 0.8), _sweep(0.06, 620, 500, 0.02)),
		"enemy_death": func() -> PackedFloat32Array:
			return _mix(_noise(0.3, 0.09, 0.2), _sweep(0.3, 300, 70, 0.12)),
		"player_hurt": func() -> PackedFloat32Array:
			return _mix(_square(0.25, 110, 0.1), _noise(0.12, 0.04, 0.4)),
		"player_death": func() -> PackedFloat32Array:
			return _mix(_sweep(0.9, 220, 40, 0.4), _noise(0.9, 0.35, 0.1)),
		"bullet_wall": func() -> PackedFloat32Array:
			return _noise(0.05, 0.008, 0.95),
		"gore_splat": func() -> PackedFloat32Array:
			return _mix(
				_mix(_sweep(0.22, 170, 45, 0.05), _squelch(0.26, 0.08, 0.35, 38.0)),
				_delay(_patter(0.25, 7, 0.5), 0.06),
			),
		"gore_spatter": func() -> PackedFloat32Array:
			return _patter(0.3, 9, 0.35),
	}


func _save(samples: PackedFloat32Array, cue: String) -> void:
	var peak: float = 0.0001
	for s: float in samples:
		peak = maxf(peak, absf(s))
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i: int in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i] / peak * PEAK, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	wav.save_to_wav(OUT + cue + ".wav")


## Decaying white noise through a one-pole low-pass (brightness 0..1).
func _noise(length: float, decay: float, brightness: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	var low: float = 0.0
	for i: int in out.size():
		low += (_rng.randf_range(-1.0, 1.0) - low) * brightness
		out[i] = low * exp(-float(i) / RATE / decay)
	return out


## Sine whose pitch slides from f0 to f1, with exponential decay.
func _sweep(length: float, f0: float, f1: float, decay: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	var phase: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / out.size()
		phase += TAU * lerpf(f0, f1, t) / RATE
		out[i] = sin(phase) * exp(-float(i) / RATE / decay)
	return out


func _square(length: float, freq: float, decay: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	for i: int in out.size():
		var level: float = 1.0 if fmod(float(i) * freq / RATE, 1.0) < 0.5 else -1.0
		out[i] = level * 0.6 * exp(-float(i) / RATE / decay)
	return out


## Noise that swells and fades, brightening as it goes.
func _whoosh(length: float, start_brightness: float, end_brightness: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	var low: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / out.size()
		low += (_rng.randf_range(-1.0, 1.0) - low) * lerpf(start_brightness, end_brightness, t)
		out[i] = low * sin(PI * t)
	return out


## Wet squelch: decaying noise whose low-pass opens and closes at wobble_hz.
func _squelch(
	length: float,
	decay: float,
	brightness: float,
	wobble_hz: float,
) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	var low: float = 0.0
	for i: int in out.size():
		var time: float = float(i) / RATE
		var open: float = brightness * (
			0.15 + 0.85 * absf(sin(TAU * wobble_hz * time * (1.0 - time)))
		)
		low += (_rng.randf_range(-1.0, 1.0) - low) * open
		out[i] = low * 2.5 * exp(-time / decay)
	return out


## Scattered droplet ticks: `drops` short noise blips at random times, fading out.
func _patter(length: float, drops: int, brightness: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _silence(length)
	for k: int in drops:
		var start: int = int(_rng.randf_range(0.0, length * 0.8) * RATE)
		var blip: PackedFloat32Array = _noise(0.012, 0.003, brightness)
		var gain: float = _rng.randf_range(0.3, 1.0) * (1.0 - float(start) / out.size())
		for j: int in blip.size():
			if start + j < out.size():
				out[start + j] += blip[j] * gain
	return out


func _delay(samples: PackedFloat32Array, seconds: float) -> PackedFloat32Array:
	return _concat([_silence(seconds), samples])


func _silence(length: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	return out


func _mix(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(maxi(a.size(), b.size()))
	for i: int in out.size():
		out[i] = (a[i] if i < a.size() else 0.0) + (b[i] if i < b.size() else 0.0)
	return out


func _concat(parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for part: PackedFloat32Array in parts:
		out.append_array(part)
	return out
