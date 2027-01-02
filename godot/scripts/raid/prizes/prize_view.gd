class_name PrizeView
extends Node2D
## The hulk's prize on the floor (Draft 68, art bible art_raid_prizes), under
## the creatures: what it is and how it stands, a glow you can see from the
## door, the flesh over the ways out, and the F prompt.

const TEXTURE := preload("res://assets/art/raid/prizes.png")
const HEART := preload("res://assets/art/raid/heart.png")
## The machines: a frame each, FOOT down to the middle of their base.
const FRAME := Vector2(64, 96)
const FOOT := 69.0
## The First seed in its cradle, and the empty cradle. VinesView has its vines.
const SEED := preload("res://assets/art/raid/first_seed.png")
const SEED_FRAME := 96.0
const SEED_FOOT := 62.0
## The Heart: as its creature is drawn, so nothing jumps when it wakes.
const HEART_FRAME := 96.0
const HEART_BEATS := 4
const TILE := RoomGrid.TILE
const ROWS := { PrizeDef.CORE: 0, PrizeDef.VAULT: 1 }
const GLOWS := {
	PrizeDef.CORE: Color("ff8a1f"),
	PrizeDef.VAULT: Color("7fd4c8"),
	PrizeDef.HEART: Color("e2505a"),
	PrizeDef.SEED: Color("b8f060"),
}
const CELLS := 4
const BEATS_PER_SECOND := 1.4

var prize: RaidPrize
var player: RaidPlayer
## Where the part above its tile is drawn again, over the creatures.
var tops: PropTops

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if prize == null:
		return
	if prize.is_shut:
		for cell: Vector2i in prize.gates:
			_draw_gate(cell)
	if prize.heart != RaidPrize.NONE:
		return
	if not prize.is_taken():
		_draw_glow()
	var corner: Vector2 = (prize.at - Vector2(FRAME.x * 0.5, FOOT)).round()
	match prize.def.id:
		PrizeDef.VAULT:
			_draw_cells(corner)
		PrizeDef.HEART:
			corner = (prize.at - Vector2.ONE * HEART_FRAME * 0.5).round()
			_draw_heart(corner)
		PrizeDef.SEED:
			corner = (prize.at - Vector2(SEED_FRAME * 0.5, SEED_FOOT)).round()
			_draw_seed(corner)
		_:
			_draw_frame(corner, 2 if prize.is_taken() else _beat())
	if not player.state.is_dead() and prize.in_reach(player.position):
		var foot := Vector2(prize.at.x, corner.y - 4.0)
		WorldTag.draw(self, foot, prize.def.act, UiStyle.BRAND, Settings.key("interact"))


## Which of its two standing frames shows now.
func _beat() -> int:
	return int(_time * BEATS_PER_SECOND * 2.0) % 2


func _draw_glow() -> void:
	var colour: Color = GLOWS[prize.def.id]
	var swell: float = 0.5 + 0.5 * sin(_time * TAU * BEATS_PER_SECOND * 0.5)
	for ring: int in 3:
		colour.a = 0.05 + 0.03 * swell
		draw_circle(prize.at, 44.0 + ring * 18.0 + swell * 6.0, colour)


func _draw_frame(corner: Vector2, column: int) -> void:
	var from := Rect2(Vector2(column, ROWS[prize.def.id]) * FRAME, FRAME)
	_draw_standing(&"prize", Rect2(corner, FRAME), from)


func _draw_standing(id: StringName, rect: Rect2, from: Rect2) -> void:
	draw_texture_rect_region(TEXTURE, rect, from)
	if tops != null:
		tops.put(id, TEXTURE, rect, from, prize.at.y - TILE * 0.5)


## Beating, or what is left of it once it is dead.
func _draw_heart(corner: Vector2) -> void:
	var size := Vector2.ONE * HEART_FRAME
	if prize.is_taken():
		draw_texture_rect_region(TEXTURE, Rect2(corner, size), Rect2(Vector2(0, FRAME.y * 2), size))
		return
	var beat: int = int(_time * BEATS_PER_SECOND * HEART_BEATS) % HEART_BEATS
	draw_texture_rect_region(
		HEART,
		Rect2(corner, size),
		Rect2(Vector2(0, beat * HEART_FRAME), size),
	)


func _draw_seed(corner: Vector2) -> void:
	var size := Vector2.ONE * SEED_FRAME
	var from := Rect2(Vector2(SEED_FRAME if prize.is_taken() else 0.0, 0), size)
	draw_texture_rect_region(SEED, Rect2(corner, size), from)
	if tops != null:
		tops.put(&"prize", SEED, Rect2(corner, size), from, prize.at.y - TILE * 0.5)


## Each cell of the vault is a strip of its own: open once taken.
func _draw_cells(corner: Vector2) -> void:
	var wide: float = FRAME.x / CELLS
	for k: int in CELLS:
		var column: int = 2 if k < prize.used else _beat()
		var from := Rect2(column * FRAME.x + k * wide, FRAME.y, wide, FRAME.y)
		var rect := Rect2(corner + Vector2(k * wide, 0), Vector2(wide, FRAME.y))
		_draw_standing(StringName("prize_%d" % k), rect, from)


func _draw_gate(cell: Vector2i) -> void:
	var from := Rect2(HEART_FRAME, 2 * FRAME.y, TILE, TILE)
	var beat: float = 0.85 + 0.15 * sin(_time * TAU * BEATS_PER_SECOND)
	var box := Rect2(Vector2(cell) * TILE, Vector2.ONE * TILE)
	draw_texture_rect_region(TEXTURE, box, from, Color(beat, beat, beat))
