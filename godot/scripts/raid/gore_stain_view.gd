extends Node2D
## Blood that never goes away: each frame, only the stains GoreSim added since
## the last frame are painted (round blobs, and streaks with round ends) into
## a room-sized render target that is never cleared, shown as one sprite over
## the floor and walls and under the swarm. Cost depends on new stains only,
## however much blood has built up. Clearing the sim (sandbox reset) wipes the
## canvas. Placeholder look: three blood shades (art bible fx_gore_stain).

const SHADES: Array[Color] = [Color("4a0d26"), Color("62142f"), Color("7a1d3b")]

var _viewport: SubViewport
var _brush: Node2D
var _synced: int = 0
var _pending_from := PackedVector2Array()
var _pending_to := PackedVector2Array()
var _pending_size := PackedFloat32Array()
var _pending_shade := PackedByteArray()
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
	# Redraw when there is something new, and once more after, so last
	# frame's strokes are not painted again every frame.
	if not _pending_from.is_empty() or _painted_last_frame:
		_brush.queue_redraw()
	_painted_last_frame = not _pending_from.is_empty()


## Called while the brush draws: paints this frame's new stains.
func _paint() -> void:
	for n: int in _pending_from.size():
		var from: Vector2 = _pending_from[n].round()
		var to: Vector2 = _pending_to[n].round()
		var radius: float = maxf(_pending_size[n] * 0.5, 0.75)
		var colour: Color = SHADES[_pending_shade[n]]
		_brush.draw_circle(from, radius, colour)
		if to != from:
			_brush.draw_line(from, to, colour, radius * 2.0)
			_brush.draw_circle(to, radius, colour)
