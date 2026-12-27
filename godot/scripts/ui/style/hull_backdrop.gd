class_name HullBackdrop
extends Control
## The dark behind every menu: hull plates with faint seams, and over them a
## department's own pattern in its accent, kept so faint that it never gets in
## the way of the text. Drawn once, not every frame.

enum Pattern {
	PLATES,
	TREAD,
	PEGBOARD,
	TILES,
	CHEVRONS,
	STONE,
}

const PATTERNS := {
	"chief_engineer_lee": Pattern.TREAD,
	"mabel_brasswell": Pattern.PEGBOARD,
	"the_good_doctor": Pattern.TILES,
	"bay_boss_gideon": Pattern.CHEVRONS,
	"mother_umbra": Pattern.STONE,
}
const PLATE_SIZE := Vector2(160, 120)
const FAINT := 0.1
const RIVET := 6.0

@export var pattern: Pattern = Pattern.PLATES:
	set(value):
		pattern = value
		queue_redraw()
@export var accent: Color = UiStyle.SEAM:
	set(value):
		accent = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The look of an NPC's department; "" for the plain hull.
func show_department(npc_id: String) -> void:
	pattern = PATTERNS.get(npc_id, Pattern.PLATES)
	accent = UiStyle.department(npc_id)


func _draw() -> void:
	var stone: bool = pattern == Pattern.STONE
	draw_rect(Rect2(Vector2.ZERO, size), UiStyle.VAULT if stone else UiStyle.HULL)
	match pattern:
		Pattern.TREAD:
			_draw_tread()
		Pattern.PEGBOARD:
			_draw_pegs()
		Pattern.TILES:
			_draw_grid(Vector2(32, 32), Color(accent, FAINT * 0.7))
		Pattern.CHEVRONS:
			_draw_chevrons()
		Pattern.STONE:
			_draw_stone()
		_:
			_draw_plates()


func _draw_plates() -> void:
	_draw_grid(PLATE_SIZE, Color(UiStyle.SHADOW, 0.6))
	for x: int in range(0, ceili(size.x / PLATE_SIZE.x) + 1):
		for y: int in range(0, ceili(size.y / PLATE_SIZE.y) + 1):
			var at := Vector2(x, y) * PLATE_SIZE + Vector2(RIVET, RIVET)
			draw_rect(Rect2(at, Vector2(2, 2)), UiStyle.PLATE)


func _draw_grid(step: Vector2, colour: Color) -> void:
	var x: float = step.x
	while x < size.x:
		draw_rect(Rect2(x, 0, 1, size.y), colour)
		x += step.x
	var y: float = step.y
	while y < size.y:
		draw_rect(Rect2(0, y, size.x, 1), colour)
		y += step.y


## Short raised bars, turned at each step.
func _draw_tread() -> void:
	var colour := Color(accent, FAINT)
	for x: int in ceili(size.x / 16.0):
		for y: int in ceili(size.y / 16.0):
			var middle := Vector2(x * 16 + 8, y * 16 + 8)
			var reach := Vector2(3, -3) if (x + y) % 2 == 0 else Vector2(3, 3)
			draw_line(middle - reach, middle + reach, colour, 2.0)


func _draw_pegs() -> void:
	var hole := Color(UiStyle.SHADOW, 0.7)
	for x: int in ceili(size.x / 16.0):
		for y: int in ceili(size.y / 16.0):
			draw_rect(Rect2(x * 16 + 7, y * 16 + 7, 3, 3), hole)
			draw_rect(Rect2(x * 16 + 7, y * 16 + 10, 3, 1), Color(accent, FAINT * 1.5))


func _draw_chevrons() -> void:
	var colour := Color(accent, FAINT * 0.6)
	for x: int in ceili(size.x / 64.0) + 1:
		for y: int in ceili(size.y / 48.0) + 1:
			var at := Vector2(x * 64, y * 48)
			draw_line(at, at + Vector2(16, 16), colour, 6.0)
			draw_line(at + Vector2(16, 16), at + Vector2(0, 32), colour, 6.0)


## Rough blocks in broken courses.
func _draw_stone() -> void:
	var seam := Color(UiStyle.STONE, 0.9)
	for y: int in ceili(size.y / 48.0) + 1:
		draw_rect(Rect2(0, y * 48, size.x, 1), seam)
		for x: int in ceili(size.x / 96.0) + 1:
			var shift: float = 48.0 if y % 2 == 1 else 0.0
			draw_rect(Rect2(x * 96 + shift, y * 48, 1, 48), seam)
