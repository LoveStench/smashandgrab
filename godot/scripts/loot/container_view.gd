class_name ContainerView
extends Node2D
## Draws every intact container from its sprite, in one _draw pass that is
## only redone when one changes. What stands taller than its tile is drawn
## again over the creatures (PropTops). A hit flashes it white for FLASH_TIME (art
## bible art_crate, art_locker); broken ones vanish (their debris is gibs),
## except props, which show a broken region of their sheet. A prop's sheet
## is its biome's recolour: `biome_at` gives the biome id for a cell.

const FLASH_TIME := 0.08
const FLASH_TINT := Color(3.0, 3.0, 3.0)

## Where the tall parts go; null in scenes without creatures.
var tops: PropTops
var _containers: Containers
## Per container: its texture and broken-region pick.
var _textures: Array[Texture2D] = []
var _picks := PackedInt32Array()
var _last_hp := PackedFloat32Array()
var _flash := PackedFloat32Array()
var _drawn: int = 0


func setup(containers: Containers, biome_at: Callable = Callable()) -> void:
	_containers = containers
	_textures.clear()
	_picks.clear()
	var loaded: Dictionary[String, Texture2D] = { }
	for i: int in containers.count():
		var biome: String = biome_at.call(containers.origin(i)) if biome_at.is_valid() else ""
		var path: String = containers.def_of(i).sprite_for(biome)
		if not loaded.has(path):
			loaded[path] = load(path)
		_textures.append(loaded[path])
		_picks.append(int(HulkTiles.noise(containers.origin(i), 0, 6) * 1024.0))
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
		var def: ContainerDef = _containers.def_of(i)
		var broken: bool = _containers.is_broken(i)
		var id := StringName("container_%d" % i)
		if broken and not def.shows_broken():
			if tops != null:
				tops.drop(id)
			continue
		var tint: Color = FLASH_TINT if _flash[i] > 0.0 else Color.WHITE
		var texture: Texture2D = _textures[i]
		var region: Rect2 = def.region(broken, _picks[i], texture.get_size())
		var bounds: Rect2 = _containers.bounds(i)
		var rect: Rect2 = ContainerDef.draw_rect(bounds, region.size)
		PropTops.draw_shadow(self, bounds)
		draw_texture_rect_region(texture, rect, region, tint)
		if tops != null:
			tops.put(id, texture, rect, region, bounds.position.y, tint)
		_drawn += 1
