extends Node2D
## Draws every live projectile from ProjectileSim in one _draw pass. Shot arts
## past the exported ones load by name (WeaponDef.SHOT_ARTS). Saws spin and
## flames swell and fade instead of pointing where they fly.

const ART := "res://assets/art/raid/bullet_%s.png"
const SAW_TURNS := 26.0

@export var style_textures: Array[Texture2D] = []

var _sim: ProjectileSim
var _flame: int = WeaponDef.SHOT_ARTS.find("flame")
var _saw: int = WeaponDef.SHOT_ARTS.find("saw")
var _textures: Array[Texture2D] = []


func _ready() -> void:
	_textures = style_textures.duplicate()
	for art: String in WeaponDef.SHOT_ARTS.slice(_textures.size()):
		_textures.append(load(ART % art))


func sync(sim: ProjectileSim) -> void:
	_sim = sim
	queue_redraw()


func _draw() -> void:
	if _sim == null:
		return
	var turn: float = Time.get_ticks_msec() * 0.001 * SAW_TURNS
	for i: int in _sim.count:
		var style: int = _sim.styles[i]
		var angle: float = turn if style == _saw else _sim.velocities[i].angle()
		var size: float = 1.0
		var tint := Color.WHITE
		if style == _flame:
			var left: float = _sim.life_left(i)
			size = lerpf(1.7, 0.5, left)
			tint.a = minf(left * 2.0, 0.9)
		var texture: Texture2D = _textures[style]
		draw_set_transform(_sim.positions[i], angle, Vector2.ONE * size)
		draw_texture(texture, -texture.get_size() * 0.5, tint)
	draw_set_transform(Vector2.ZERO)
