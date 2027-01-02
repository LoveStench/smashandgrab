class_name SeedsView
extends Node2D
## The Seeder's seeds (Draft 110, art bible art_seeds): in the air, then on the
## floor growing until they open. Over the creatures and the plants, since you
## must see them to shoot them.

const SHEET := preload("res://assets/art/raid/seeds.png")
const FRAME := 32.0
## On the sheet: lying, half grown, about to open, in the air.
const FLYING := 3
const STAGES := 3
const ARC := 46.0
const SHADOW := Color(0, 0, 0, 0.35)
const WARNING := Color("ff5a4a")

var seeds: SeedBehaviour

var _drawn: bool = false


func _process(_delta: float) -> void:
	if seeds != null and (seeds.count() > 0 or _drawn):
		queue_redraw()


func _draw() -> void:
	_drawn = seeds != null and seeds.count() > 0
	if not _drawn:
		return
	for k: int in seeds.count():
		var grown: float = seeds.grown(k)
		if grown < 0.0:
			_draw_flying(k, grown + 1.0)
		else:
			_draw_growing(k, grown)


func _draw_flying(k: int, along: float) -> void:
	var at: Vector2 = seeds.from[k].lerp(seeds.spots[k], along)
	draw_circle(at, 5.0, SHADOW)
	_draw_frame(at - Vector2(0, sin(along * PI) * ARC), FLYING, 1.0)


## It swells a little between one look and the next; the last one throbs.
func _draw_growing(k: int, grown: float) -> void:
	var at: Vector2 = seeds.spots[k]
	var stage: int = stage_of(grown)
	if stage == STAGES - 1:
		var beat: float = 0.5 + 0.5 * sin(seeds.ages[k] * 22.0)
		draw_arc(at, 12.0 + beat * 2.0, 0.0, TAU, 20, Color(WARNING, 0.35 + 0.4 * beat), 2.0)
	_draw_frame(at, stage, 1.0 + 0.15 * fposmod(grown * STAGES, 1.0))


static func stage_of(grown: float) -> int:
	return clampi(floori(grown * STAGES), 0, STAGES - 1)


func _draw_frame(at: Vector2, frame: int, size: float) -> void:
	var side: float = roundf(FRAME * size)
	var box := Rect2((at - Vector2.ONE * side * 0.5).round(), Vector2.ONE * side)
	draw_texture_rect_region(SHEET, box, Rect2(frame * FRAME, 0, FRAME, FRAME))
