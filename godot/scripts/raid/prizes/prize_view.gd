class_name PrizeView
extends Node2D
## The hulk's prize on the floor (Draft 68, art bible art_raid_prizes), under
## the creatures: what it is and how it stands, a glow you can see from the
## door, the flesh over the ways out, and the F prompt.

const TEXTURE := preload("res://assets/art/raid/prizes.png")
const FRAME := 64
const TILE := RoomGrid.TILE
const ROWS := { PrizeDef.CORE: 0, PrizeDef.VAULT: 1, PrizeDef.HEART: 2 }
const GLOWS := {
	PrizeDef.CORE: Color("ff8a1f"),
	PrizeDef.VAULT: Color("7fd4c8"),
	PrizeDef.HEART: Color("e2505a"),
}
const CELLS := 4
const BEATS_PER_SECOND := 1.4

var prize: RaidPrize
var player: RaidPlayer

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
	var corner: Vector2 = (prize.at - Vector2.ONE * FRAME * 0.5).round()
	if prize.def.id == PrizeDef.VAULT:
		_draw_cells(corner)
	else:
		_draw_frame(corner, 2 if prize.is_taken() else _beat())
	if not player.state.is_dead() and prize.in_reach(player.position):
		var foot: Vector2 = prize.at - Vector2(0, FRAME * 0.5 + 4.0)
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
	var from := Rect2(column * FRAME, ROWS[prize.def.id] * FRAME, FRAME, FRAME)
	draw_texture_rect_region(TEXTURE, Rect2(corner, Vector2.ONE * FRAME), from)


## Each cell of the vault is a strip of its own: open once taken.
func _draw_cells(corner: Vector2) -> void:
	var wide: float = float(FRAME) / CELLS
	for k: int in CELLS:
		var column: int = 2 if k < prize.used else _beat()
		var from := Rect2(column * FRAME + k * wide, FRAME, wide, FRAME)
		draw_texture_rect_region(
			TEXTURE,
			Rect2(corner + Vector2(k * wide, 0), Vector2(wide, FRAME)),
			from,
		)


func _draw_gate(cell: Vector2i) -> void:
	var from := Rect2(3 * FRAME, 2 * FRAME, TILE, TILE)
	var beat: float = 0.85 + 0.15 * sin(_time * TAU * BEATS_PER_SECOND)
	var box := Rect2(Vector2(cell) * TILE, Vector2.ONE * TILE)
	draw_texture_rect_region(TEXTURE, box, from, Color(beat, beat, beat))
