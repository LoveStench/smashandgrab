class_name HowlerView
extends Node2D
## The howler's tell (art bible fx_howler_charge): while its scream charges,
## ripples emit outward and force lines point away from it, more and
## brighter as the charge builds. Amber, the threat colour, because a scream
## adds threat.

const RIPPLE_HZ := 1.6
const MAX_RIPPLE := 46.0
const FORCE_LINES := 8

var _centres := PackedVector2Array()
var _charges := PackedFloat32Array()
var _time: float = 0.0


func sync(swarm: SwarmSim, delta: float) -> void:
	_time += delta
	_centres.clear()
	_charges.clear()
	for i: int in swarm.members("howl"):
		var charge: float = HowlerBehaviour.charge_of(swarm, i)
		if charge > 0.0:
			_centres.append(swarm.positions[i])
			_charges.append(charge)
	queue_redraw()


## Howlers showing a tell last sync (tests).
func shown() -> int:
	return _centres.size()


func _draw() -> void:
	for k: int in _centres.size():
		_draw_tell(_centres[k], _charges[k])


func _draw_tell(at: Vector2, charge: float) -> void:
	var rate: float = RIPPLE_HZ * (1.0 + charge * 2.0)
	for r: int in 3:
		var phase: float = fmod(_time * rate + r / 3.0, 1.0)
		var colour := Color(RaidPalette.THREAT_WARNING, (1.0 - phase) * (0.25 + 0.75 * charge))
		draw_arc(at, 12.0 + phase * MAX_RIPPLE * (0.5 + charge * 0.5), 0.0, TAU, 24, colour, 1.5)
	var line_colour := Color(RaidPalette.THREAT_WARNING, charge)
	for k: int in FORCE_LINES:
		var out: Vector2 = Vector2.from_angle(k * TAU / FORCE_LINES + _time)
		var start: float = 16.0 + charge * 10.0
		draw_line(at + out * start, at + out * (start + 4.0 + charge * 12.0), line_colour, 1.5)
