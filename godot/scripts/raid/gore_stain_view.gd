extends Node2D
## Blood that never goes away: each frame, only the stains GoreSim added since
## the last frame are painted (round blobs, and streaks with round ends) into
## a room-sized render target that is never cleared, shown as one sprite over
## the floor and walls and under the swarm. Cost depends on new stains only,
## however much blood has built up. Clearing the sim (sandbox reset) wipes the
## canvas. The splats of each kill (GoreSplats) and landed gibs are stamped into
## the same canvas. A rim shader on the
## canvas gives every pool and gib a one-pixel dark edge, so red blood reads
## on light and dark floors (art bible fx_gore_stain, fx_gibs).

const RIM_SHADER := preload("res://resources/shaders/gore_rim.gdshader")
const MASK_SHADER := preload("res://resources/shaders/gore_mask.gdshader")
const SPLATS := preload("res://assets/art/raid/gore_splats.png")

## Sprite per gib source, as in GibView.
var gib_textures: Array[Texture2D] = []

var _viewport: SubViewport
## Bottom to top: drops and streaks, splats, landed gibs.
var _brush: Node2D
var _splat_brush: Node2D
var _gib_brush: Node2D
var _synced: int = 0
var _pending_from := PackedVector2Array()
var _pending_to := PackedVector2Array()
var _pending_size := PackedFloat32Array()
var _pending_shade := PackedByteArray()
var _splat_at := PackedVector2Array()
var _splat_angle := PackedFloat32Array()
var _splat_size := PackedVector2Array()
var _splat_cell: Array[Vector2i] = []
var _gib_at := PackedVector2Array()
var _gib_angle := PackedFloat32Array()
var _gib_source := PackedByteArray()
var _gib_region := PackedByteArray()
var _painted_last_frame: bool = false


## `floor_mask` is where splats may land (mask_of); none lets them land anywhere.
func setup(area: Vector2, floor_mask: Texture2D = null) -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(area.ceil())
	_viewport.transparent_bg = true
	_viewport.disable_3d = true
	_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	add_child(_viewport)
	_brush = _add_brush(_paint)
	_splat_brush = _add_brush(_paint_splats)
	_gib_brush = _add_brush(_paint_gibs)
	if floor_mask != null:
		var mask := ShaderMaterial.new()
		mask.shader = MASK_SHADER
		mask.set_shader_parameter("floor_mask", floor_mask)
		_splat_brush.material = mask
	var canvas := Sprite2D.new()
	canvas.centered = false
	canvas.texture = _viewport.get_texture()
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var rim := ShaderMaterial.new()
	rim.shader = RIM_SHADER
	rim.set_shader_parameter("rim_colour", RaidPalette.BLOOD_RIM)
	canvas.material = rim
	add_child(canvas)


func _add_brush(paint: Callable) -> Node2D:
	var brush := Node2D.new()
	brush.draw.connect(paint)
	_viewport.add_child(brush)
	return brush


## A texel for each tile of `grid`: white where blood may land. That is floor,
## things that stand on it (`stands` takes a cell) and walls whose front we see.
static func mask_of(grid: RoomGrid, stands: Callable) -> ImageTexture:
	var image: Image = blank_mask(grid)
	mask_rows(image, grid, stands, 0, grid.height)
	return ImageTexture.create_from_image(image)


static func blank_mask(grid: RoomGrid) -> Image:
	return Image.create(grid.width, grid.height, false, Image.FORMAT_L8)


## Rows `from` up to `to` of mask_of, for doing it a few at a time.
static func mask_rows(image: Image, grid: RoomGrid, stands: Callable, from: int, to: int) -> void:
	for y: int in range(from, mini(to, grid.height)):
		for x: int in grid.width:
			var cell := Vector2i(x, y)
			if grid.is_gap(cell):
				continue
			var below: Vector2i = cell + Vector2i.DOWN
			var open: bool = not grid.is_solid(cell) or stands.call(cell)
			var front: bool = not grid.is_solid(below) and not grid.is_gap(below)
			if open or front:
				image.set_pixel(x, y, Color.WHITE)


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
	_splat_at = gore.splats.positions.duplicate()
	_splat_angle = gore.splats.angles.duplicate()
	_splat_size = gore.splats.sizes.duplicate()
	_splat_cell = gore.splats.cells.duplicate()
	gore.splats.clear()
	_gib_at = gore.gib_landed_positions.duplicate()
	_gib_angle = gore.gib_landed_angles.duplicate()
	_gib_source = gore.gib_landed_sources.duplicate()
	_gib_region = gore.gib_landed_regions.duplicate()
	gore.clear_gib_landings()
	var has_new: bool = not (
		_pending_from.is_empty() and _splat_at.is_empty() and _gib_at.is_empty()
	)
	# Redraw when there is something new, and once more after, so last
	# frame's strokes are not painted again every frame.
	if has_new or _painted_last_frame:
		_brush.queue_redraw()
		_splat_brush.queue_redraw()
		_gib_brush.queue_redraw()
	_painted_last_frame = has_new


## Called while the brush draws: paints this frame's new stains.
func _paint() -> void:
	for n: int in _pending_from.size():
		var from: Vector2 = _pending_from[n].round()
		var to: Vector2 = _pending_to[n].round()
		var radius: float = maxf(_pending_size[n] * 0.5, 0.75)
		var colour: Color = RaidPalette.STAINS[_pending_shade[n]]
		_brush.draw_circle(from, radius, colour)
		if to != from:
			_brush.draw_line(from, to, colour, radius * 2.0)
			_brush.draw_circle(to, radius, colour)


func _paint_splats() -> void:
	var cell := Vector2.ONE * GoreSplats.CELL
	for n: int in _splat_at.size():
		_splat_brush.draw_set_transform(_splat_at[n].round(), _splat_angle[n], _splat_size[n])
		_splat_brush.draw_texture_rect_region(
			SPLATS,
			Rect2(-cell * 0.5, cell),
			Rect2(Vector2(_splat_cell[n]) * GoreSplats.CELL, cell),
		)


func _paint_gibs() -> void:
	for n: int in _gib_at.size():
		if _gib_source[n] < gib_textures.size():
			GibView.draw_gib(
				_gib_brush,
				gib_textures[_gib_source[n]],
				_gib_at[n],
				_gib_angle[n],
				_gib_region[n],
			)
