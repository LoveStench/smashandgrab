class_name ScorpionMarks
extends Node2D
## What you must read over the top of everything while the Scorpion hunts you: the ground
## its next attack covers, filling up in the enemy-fire magenta and white once it has
## stopped following you; the bodies in the air; and the ring while it is open.
## Code-drawn (art bible fx_scorpion_marks).

const FILL := 0.28
const LOCKED_FILL := 0.5
## The bodies a creature sheet holds side by side, and the frames down it.
const LOOKS := 3
const FRAMES := 4
const SPIN := 16.0
const RING := 52.0
const TRAIL := 26.0

var scorpion: Scorpion
## Takes a creature type, returns its sheet.
var texture_of: Callable
var _clock: float = 0.0
var _drawn: bool = false


func _process(delta: float) -> void:
	_clock += delta
	var shows: bool = scorpion.body != null or not scorpion.flung.is_empty()
	if shows or _drawn:
		queue_redraw()
	_drawn = shows


func _draw() -> void:
	var body: ScorpionBody = scorpion.body
	if body != null:
		if body.state == ScorpionBody.State.WIND:
			_draw_warning(body.attack, body.wound(), body.locked)
		if body.is_open:
			var beat: float = 0.5 + 0.5 * sin(_clock * 14.0)
			draw_arc(body.at, RING * body.size(), 0.0, TAU, 48, Color(UiStyle.BRAND, beat), 4.0)
		if body.held != null:
			var up: Vector2 = body.at + Vector2(0, -34.0)
			_draw_body(body.held, up, 1.2, _clock * 3.0)
	for flung: ScorpionFlung in scorpion.flung:
		_draw_flung(flung)


## Fills from it outwards; the edge is there from the start.
func _draw_warning(attack: ScorpionAttack, full: float, locked: bool) -> void:
	if attack.reach < 1.0:
		return
	var colour: Color = Color.WHITE if locked else RaidPalette.ENEMY_FIRE
	if full > 0.02:
		var alpha: float = LOCKED_FILL if locked else FILL
		draw_colored_polygon(_shut(attack.outline(full)), Color(RaidPalette.ENEMY_FIRE, alpha))
	draw_polyline(attack.outline(), Color(RaidPalette.ENEMY_FIRE, 0.45), 5.0)
	draw_polyline(attack.outline(), colour, 2.0)


## An outline without its closing point, as a polygon wants it.
static func _shut(points: PackedVector2Array) -> PackedVector2Array:
	return points.slice(0, points.size() - 1)


## Never mistaken for one of the swarm running at you: ringed in magenta, spinning,
## with a tail behind it, and a thrown one's landing place stays marked.
func _draw_flung(flung: ScorpionFlung) -> void:
	var turn: float = _clock * SPIN
	if flung.is_lob():
		_draw_warning(flung.mark, flung.gone / flung.full, true)
	var lift := Vector2(0, -44.0 * flung.height())
	var back: Vector2 = flung.to.direction_to(flung.from) * TRAIL
	var at: Vector2 = flung.at + lift
	draw_line(at, at + back, Color(RaidPalette.ENEMY_FIRE, 0.5), 7.0)
	draw_arc(at, 15.0, 0.0, TAU, 20, RaidPalette.ENEMY_FIRE, 2.0)
	_draw_body(flung, at, 1.0 + 0.5 * flung.height(), turn)


func _draw_body(flung: ScorpionFlung, at: Vector2, scaled: float, turn: float) -> void:
	var sheet: Texture2D = texture_of.call(flung.type)
	var side := Vector2(sheet.get_width() / float(LOOKS), sheet.get_height() / float(FRAMES))
	draw_set_transform(at, turn, Vector2(scaled, scaled))
	draw_texture_rect_region(
		sheet,
		Rect2(-side * 0.5, side),
		Rect2(Vector2((flung.look % LOOKS) * side.x, 0), side),
	)
	draw_set_transform(Vector2.ZERO)
