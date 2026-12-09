class_name ContainerView
extends Node2D
## Draws every intact container from its sprite, in one _draw pass that is
## only redone when one changes. A hit flashes it white for FLASH_TIME (art
## bible art_crate, art_locker); broken ones vanish (their debris is gibs).

const FLASH_TIME := 0.08
const FLASH_TINT := Color(3.0, 3.0, 3.0)

var _containers: Containers
var _textures: Array[Texture2D] = []
var _last_hp := PackedFloat32Array()
var _flash := PackedFloat32Array()
var _drawn: int = 0


func setup(containers: Containers) -> void:
	_containers = containers
	_textures.clear()
	for def: ContainerDef in containers.kinds():
		_textures.append(load(def.sprite))
	_last_hp = containers.hp.duplicate()
	_flash.resize(containers.count())
	_flash.fill(0.0)
	queue_redraw()


func sync(delta: float) -> void:
	if _containers == null:
		return
	var redraw: bool = false
	for i: int in _containers.count():
		if _containers.hp[i] != _last_hp[i]:
			_last_hp[i] = _containers.hp[i]
			_flash[i] = FLASH_TIME
			redraw = true
		elif _flash[i] > 0.0:
			_flash[i] = maxf(_flash[i] - delta, 0.0)
			redraw = true
	if redraw:
		queue_redraw()


func is_flashing(i: int) -> bool:
	return _flash[i] > 0.0


## Containers drawn by the last redraw.
func drawn_count() -> int:
	return _drawn


func _draw() -> void:
	_drawn = 0
	if _containers == null:
		return
	for i: int in _containers.count():
		if _containers.is_broken(i):
			continue
		var tint: Color = FLASH_TINT if _flash[i] > 0.0 else Color.WHITE
		draw_texture(_textures[_containers.kind_of(i)], _containers.bounds(i).position, tint)
		_drawn += 1
