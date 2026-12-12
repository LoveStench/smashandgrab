class_name AngeredVignette
extends Control
## The red screen-edge vignette while a life pod's horde is out (in-house, reserved colour;
## art bible fx_horde_vignette). Pulses while active; nothing else uses it.

const BANDS := 10
const BAND_WIDTH := 6.0
const PULSE_HZ := 1.2

var active: bool = false
var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	if active:
		queue_redraw()


func set_active(on: bool) -> void:
	active = on
	visible = on
	queue_redraw()


func _draw() -> void:
	if not active:
		return
	var pulse: float = 0.55 + 0.45 * sin(_time * TAU * PULSE_HZ)
	for k: int in BANDS:
		var alpha: float = pulse * 0.5 * pow(1.0 - float(k) / BANDS, 2.0)
		var c := Color(RaidPalette.VIGNETTE, alpha)
		var inset: float = k * BAND_WIDTH
		draw_rect(Rect2(inset, inset, size.x - inset * 2, size.y - inset * 2), c, false, BAND_WIDTH)
