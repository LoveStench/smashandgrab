extends Node2D
## Blood that never goes away: each frame, only the stains GoreSim added since
## the last frame are painted (round blobs, and streaks with round ends) into
## a room-sized render target that is never cleared, shown as one sprite over
## the floor and walls and under the swarm. Cost depends on new stains only,
## however much blood has built up. Clearing the sim (sandbox reset) wipes the
## canvas. Landed gibs are stamped into the same canvas. A rim shader on the
## canvas gives every pool and gib a one-pixel dark edge, so red blood reads
## on light and dark floors (art bible fx_gore_stain, fx_gibs).

const RIM_SHADER := preload("res://resources/shaders/gore_rim.gdshader")

## Sprite per gib source, as in GibView.
var gib_textures: Array[Texture2D] = []

var _viewport: SubViewport
var _brush: Node2D
var _synced: int = 0
var _pending_from := PackedVector2Array()
var _pending_to := PackedVector2Array()
var _pending_size := PackedFloat32Array()
var _pending_shade := PackedByteArray()
var _gib_at := PackedVector2Array()
var _gib_angle := PackedFloat32Array()
var _gib_source := PackedByteArray()
var _gib_region := PackedByteArray()
var _painted_last_frame: bool = false


func setup(area: Vector2) -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(area.ceil())
	_viewport.transparent_bg = true
	_viewport.disable_3d = true
	_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	add_child(_viewport)
	_brush = Node2D.new()
	_brush.draw.connect(_paint)
	_viewport.add_child(_brush)
	var canvas := Sprite2D.new()
	canvas.centered = false
	canvas.texture = _viewport.get_texture()
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var rim := ShaderMaterial.new()
	rim.shader = RIM_SHADER
	rim.set_shader_parameter("rim_colour", RaidPalette.BLOOD_RIM)
	canvas.material = rim
	add_child(canvas)


func sync(gore: GoreSim) -> void:
	if gore.stains_written < _synced:
		_synced = 0
		_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	_pending_from.clear()
	_pending_to.clear()
	_pending_size.clear()
	_pending_shade.clear()
	var first: int = maxi(_synced, gore.stains_written - gore.stain_capacity)
	for k: int in range(first, gore.stains_written):
		var slot: int = k % gore.stain_capacity
		_pending_from.append(gore.stain_positions[slot])
		_pending_to.append(gore.stain_ends[slot])
		_pending_size.append(gore.stain_sizes[slot])
		_pending_shade.append(gore.stain_shades[slot])
	_synced = gore.stains_written
	_gib_at = gore.gib_landed_positions.duplicate()
	_gib_angle = gore.gib_landed_angles.duplicate()
	_gib_source = gore.gib_landed_sources.duplicate()
	_gib_region = gore.gib_landed_regions.duplicate()
	gore.clear_gib_landings()
	var has_new: bool = not _pending_from.is_empty() or not _gib_at.is_empty()
	# Redraw when there is something new, and once more after, so last
	# frame's strokes are not painted again every frame.
	if has_new or _painted_last_frame:
		_brush.queue_redraw()
	_painted_last_frame = has_new


## Called while the brush draws: paints this frame's new stains.
func _paint() -> void:
	for n: int in _pending_from.size():
		var from: Vector2 = _pending_from[n].round()
		var to: Vector2 = _pending_to[n].round()
		var radius: float = maxf(_pending_size[n] * 0.5, 0.75)
		var colour: Color = RaidPalette.BLOOD_STAINS[_pending_shade[n]]
		_brush.draw_circle(from, radius, colour)
		if to != from:
			_brush.draw_line(from, to, colour, radius * 2.0)
			_brush.draw_circle(to, radius, colour)
	for n: int in _gib_at.size():
		if _gib_source[n] < gib_textures.size():
			GibView.draw_gib(
				_brush,
				gib_textures[_gib_source[n]],
				_gib_at[n],
				_gib_angle[n],
				_gib_region[n],
			)
	_brush.draw_set_transform(Vector2.ZERO)
