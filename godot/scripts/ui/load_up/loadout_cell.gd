class_name LoadoutCell
extends Button
## A box on the LAUNCH BAY (Drafts 58 and 70): a place something goes, or a row in
## the list of what fits. Click it, or drag what is in it to where it should go.
## It has a thick yellow edge while it is picked; the kit panel owns the rules.

enum Look {
	ITEM,
	GUN,
	MARK,
	ROW,
}

const CELL := 40.0
const PREVIEW := 48.0
const FILL_ON := Color("3a3413")
const PAIR_SHADE := Color(0.55, 0.55, 0.6)
## Where a row's picture is centred.
const ROW_PICTURE := 34.0

var tab: KitPanel
## The place it shows, or the place its `choice` would go.
var place: LoadoutPlace
## Rows only: the thing offered.
var choice: PodSlot
var item: ItemDef
var _look: Look = Look.ITEM
var _is_on: bool = false
var _is_shut: bool = false
var _paired: bool = false
var _left: float = 0.0
var _icon: String = ""
var _tint: Color = UiStyle.SEAM


static func make(owner_tab: KitPanel, at: LoadoutPlace, box: Rect2) -> LoadoutCell:
	var cell := LoadoutCell.new()
	cell.tab = owner_tab
	cell.place = at
	cell.theme_type_variation = &"FaceButton"
	cell.position = box.position
	cell.size = box.size
	cell.focus_mode = Control.FOCUS_NONE
	cell.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return cell


## A gear piece, an implant or a mod in its frame; null is an empty place, and
## `shut` one not open yet.
func show_item(shown: ItemDef, is_on: bool, shut: bool = false) -> void:
	_show(Look.ITEM, shown, is_on)
	_is_shut = shut


## A gun from `left`, twice for a pair.
func show_gun(shown: ItemDef, is_on: bool, paired: bool, left: float) -> void:
	_show(Look.GUN, shown, is_on)
	_paired = paired
	_left = left


## A small icon with a coloured foot.
func show_mark(icon_id: String, tint: Color, is_on: bool) -> void:
	_show(Look.MARK, null, is_on)
	_icon = icon_id
	_tint = tint


## A row of the list; its words are its own children.
func show_row(shown: ItemDef, is_on: bool) -> void:
	_show(Look.ROW, shown, is_on)


func _show(look: Look, shown: ItemDef, is_on: bool) -> void:
	_look = look
	item = shown
	_is_on = is_on
	queue_redraw()


func is_shut() -> bool:
	return _is_shut


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	match _look:
		Look.ITEM:
			_draw_item(box)
		Look.GUN:
			_draw_gun(box)
		Look.MARK:
			draw_rect(box, UiStyle.BUTTON_HOVER if is_hovered() else UiStyle.BUTTON)
			Ink.icon(self, _icon, box.get_center() - Vector2(0, 1), 1.0)
			draw_rect(Rect2(0, size.y - 3, size.x, 3), _tint)
		Look.ROW:
			var plain: Color = UiStyle.PLATE_HOVER if is_hovered() else UiStyle.PLATE
			draw_rect(box, FILL_ON if _is_on else plain)
			draw_rect(Rect2(0, 0, 4, size.y), Rarity.color(item.tier))
			_draw_small(Vector2(ROW_PICTURE, 26.0))
	if _is_on:
		Ink.edge(self, box, UiStyle.BRAND, 3.0)
	elif is_hovered() and _look != Look.ROW:
		Ink.edge(self, box, Color.WHITE)


func _draw_item(box: Rect2) -> void:
	draw_rect(box, UiStyle.WELL)
	if _is_shut:
		Ink.icon(self, "lock", box.get_center(), 2.0, Color(1, 1, 1, 0.6))
	elif item == null:
		Ink.edge(self, box, UiStyle.SEAM)
	elif size.x < CELL:
		# Too narrow for a frame: the picture over its rarity.
		Ink.icon(self, item.icon, box.get_center() - Vector2(0, 2))
		draw_rect(Rect2(0, size.y - 4, size.x, 4), Rarity.color(item.tier))
	else:
		Ink.item(self, item, tab.screen.catalog, box.get_center())


func _draw_gun(box: Rect2) -> void:
	draw_rect(box, UiStyle.SHADOW)
	var foot: Color = Rarity.color(item.tier) if item != null else UiStyle.SEAM
	draw_rect(Rect2(0, size.y - 4, size.x, 4), foot)
	if item == null:
		Ink.icon(self, "rifle", Vector2(_left + 56.0, 29), 2.0, Color(1, 1, 1, 0.25))
		return
	var at := Vector2(_left + 56.0, 29)
	if _paired:
		Ink.gun(self, item.weapon, at + Vector2(8, -5), 2.0, PAIR_SHADE)
	Ink.gun(self, item.weapon, at, 2.0)


func _draw_small(at: Vector2) -> void:
	if item.kind != "weapon" or not Ink.gun(self, item.weapon, at, 1.0):
		Ink.item(self, item, tab.screen.catalog, at)


## What follows the mouse while something is dragged.
static func ghost(shown: ItemDef) -> Control:
	var picture := TextureRect.new()
	picture.texture = LootIcons.texture(LootIcons.frame(shown.icon), 3)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size = Vector2.ONE * PREVIEW
	picture.position = -picture.size * 0.5
	var holder := Control.new()
	holder.add_child(picture)
	return holder


func _get_drag_data(_at: Vector2) -> Variant:
	var data: Dictionary = tab.drag_from(self)
	if data.is_empty():
		return null
	var thing: PodSlot = data.get("thing", LoadoutEdit.held(tab.screen.profile, place))
	set_drag_preview(ghost(tab.screen.catalog.item(thing.item_id)))
	return data


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return tab.can_drop(self, data)


func _drop_data(_at: Vector2, data: Variant) -> void:
	tab.drop(self, data)
