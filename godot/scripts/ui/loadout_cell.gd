class_name LoadoutCell
extends Button
## A box on the LOADOUT screen (Draft 58): a place something goes, or a row in
## the list of what fits. Click it, or drag what is in it to where it should go.
## Its edge is the rarity of what it holds, or thick yellow while it is picked;
## the tab owns the rules.

const FILL := UiStyle.WELL
const FILL_ON := Color("3a3413")
const FAINT_EDGE := UiStyle.SEAM
const PAIR_SHADE := Color(0.55, 0.55, 0.6)
const PREVIEW := 48.0

var tab: LoadoutTab
## The place it shows, or the place its `choice` would go.
var place: LoadoutPlace
## Rows only: the thing offered.
var choice: PodSlot
var _picture: Texture2D
var _scale: float = 2.0
var _paired: bool = false
var _offset := Vector2.ZERO
var _faded: bool = false


static func make(owner_tab: LoadoutTab, at: LoadoutPlace, box: Rect2) -> LoadoutCell:
	var cell := LoadoutCell.new()
	cell.tab = owner_tab
	cell.place = at
	cell.position = box.position
	cell.size = box.size
	cell.custom_minimum_size = box.size
	cell.focus_mode = Control.FOCUS_NONE
	cell.clip_text = true
	cell.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cell.add_theme_font_override("font", UiStyle.font())
	cell.add_theme_font_size_override("font_size", UiStyle.SMALL)
	cell.add_theme_color_override("font_color", UiStyle.MUTE)
	return cell


## Shows `picture` (null for none) at `zoom`, twice for a pair, inside `edge`.
func show_thing(
	picture: Texture2D,
	zoom: float,
	edge: Color,
	is_on: bool = false,
	paired: bool = false,
	see_through: bool = false,
) -> void:
	_picture = picture
	_scale = zoom
	_paired = paired
	var fill: Color = FILL_ON if is_on else FILL
	if see_through:
		fill.a = 0.25 if is_on else 0.0
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = fill.lightened(0.08) if state == "hover" and not see_through else fill
		box.anti_aliasing = false
		box.border_color = edge.lightened(0.25) if state == "hover" else edge
		if is_on:
			box.border_color = UiStyle.BRAND
		box.set_border_width_all(3 if is_on else 2)
		add_theme_stylebox_override(state, box)
	queue_redraw()


## Draws the picture left of centre by `pixels`, or see-through when `faded`.
func place_picture(pixels: Vector2, faded: bool = false) -> void:
	_offset = pixels
	_faded = faded
	queue_redraw()


func _draw() -> void:
	if _picture == null:
		return
	var shown: Vector2 = _picture.get_size() * _scale
	var at: Vector2 = ((size - shown) * 0.5 + _offset).round()
	var tint: Color = Color(1, 1, 1, 0.35) if _faded else Color.WHITE
	if _paired:
		var behind := Vector2(_scale * 5.0, -_scale * 2.5).round()
		draw_texture_rect(_picture, Rect2(at + behind, shown), false, PAIR_SHADE * tint)
		at -= behind * 0.5
	draw_texture_rect(_picture, Rect2(at, shown), false, tint)


func _get_drag_data(_at: Vector2) -> Variant:
	var data: Dictionary = tab.drag_from(self)
	if data.is_empty():
		return null
	var ghost := TextureRect.new()
	ghost.texture = _picture
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ghost.size = Vector2(PREVIEW, PREVIEW)
	ghost.position = -ghost.size * 0.5
	var holder := Control.new()
	holder.add_child(ghost)
	set_drag_preview(holder)
	return data


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return tab.can_drop(self, data)


func _drop_data(_at: Vector2, data: Variant) -> void:
	tab.drop(self, data)
