class_name PrizeGloom
extends Node2D
## The lights go out when the reactor core is pulled (Draft 68): dark all
## round, and a pool of light that moves with you. Over the floor and the
## creatures, under shots, loot and enemy fire, so what can hurt you and what
## you want still shine. One quad.

const REACH := 1500.0
const LIGHT := 90.0
const EDGE := 290.0
const DARK := Color("0a0306")
## Seconds to go dark, with a flicker.
const FADE := 1.2

var player: Node2D
## How dark it gets (0-1); 0 is off.
var target: float = 0.0

var _level: float = 0.0
var _texture: GradientTexture2D


func _ready() -> void:
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([LIGHT / REACH, EDGE / REACH])
	ramp.colors = PackedColorArray([Color(DARK, 0.0), DARK])
	_texture = GradientTexture2D.new()
	_texture.gradient = ramp
	_texture.width = 1024
	_texture.height = 1024
	_texture.fill = GradientTexture2D.FILL_RADIAL
	_texture.fill_from = Vector2(0.5, 0.5)
	_texture.fill_to = Vector2(1.0, 0.5)


func _process(delta: float) -> void:
	if target <= 0.0:
		return
	visible = true
	_level = move_toward(_level, target, target * delta / FADE)
	var steady: bool = _level >= target
	modulate.a = _level if steady else _level * (0.6 + 0.4 * float(randi() % 2))
	position = player.position
	queue_redraw()


func is_dark() -> bool:
	return target > 0.0


func _draw() -> void:
	draw_texture_rect(_texture, Rect2(-Vector2.ONE * REACH, Vector2.ONE * REACH * 2.0), false)
