class_name PatternView
extends Node2D
## What a bullet pattern shows before it hurts (Draft 68, art bible
## fx_pattern_tell and fx_marked_blast), all in the enemy-fire magenta: the
## glow round shooters about to fire, the turning beads round a creature that
## will burst into a ring, the line a wall starts from, and the marked circles filling up on the floor.
## Code-drawn, under enemy shots.

const GLOW_NEAR := 13.0
const GLOW_FAR := 14.0
const BEADS := 8
const BEAD_RADIUS := 22.0
const TURN := 2.5
const FILL := 0.3

var troop: ShooterTroop

var _time: float = 0.0
var _drawn: bool = false


func _process(delta: float) -> void:
	_time += delta
	var shows: bool = shows_anything()
	if shows or _drawn:
		queue_redraw()
	_drawn = shows


func shows_anything() -> bool:
	if troop == null:
		return false
	return troop.marks.count() > 0 or troop.glow > 0.0 or not troop.ring_at.is_empty()


func _draw() -> void:
	if troop == null:
		return
	_draw_marks(troop.marks)
	if troop.glow > 0.0:
		for at: Vector2 in troop.glow_at:
			var width: float = 2.0 + troop.glow * 3.0
			var reach: float = GLOW_NEAR + troop.glow * GLOW_FAR
			draw_arc(at, reach, 0.0, TAU, 24, RaidPalette.ENEMY_FIRE, width)
	for at: Vector2 in troop.line:
		draw_arc(at, troop.pattern.radius, 0.0, TAU, 12, Color(RaidPalette.ENEMY_FIRE, 0.7), 1.5)
		draw_circle(at, troop.pattern.radius * troop.glow * 0.8, RaidPalette.ENEMY_FIRE)
	for at: Vector2 in troop.ring_at:
		for k: int in BEADS:
			var bead: Vector2 = at + Vector2.from_angle(TAU * k / BEADS + _time * TURN) * BEAD_RADIUS
			draw_circle(bead, 3.0, RaidPalette.ENEMY_FIRE)


func _draw_marks(marks: MarkedBlasts) -> void:
	for k: int in marks.count():
		var at: Vector2 = marks.positions[k]
		var reach: float = marks.radii[k]
		draw_circle(at, reach * marks.burnt(k), Color(RaidPalette.ENEMY_FIRE, FILL))
		draw_arc(at, reach, 0.0, TAU, 40, RaidPalette.ENEMY_FIRE, 2.0)
