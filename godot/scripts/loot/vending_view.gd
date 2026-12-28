class_name VendingView
extends Node2D
## Vending machines (art bible art_vending_machine): the body sprite, the
## product's loot icon on its screen and the price on a tag above it,
## readable at a glance. A machine you cannot afford dims and its price
## turns pale red. The machine in reach shows
## an F prompt beside the price.

const BODY := "res://assets/art/loot/vending_machine.png"
## Top-left of the 16px icon on the machine's screen (the screen is 22x30 at 5,7).
const ICON_AT := Vector2(8, 5)
const DIM := Color(0.45, 0.45, 0.5)
## Price you can pay: the bits ivory, as on the HUD.
const PRICE := UiStyle.PAPER

var _vending: Vending
var _body: Texture2D
var _icons: Texture2D
var _frames := PackedInt32Array()
var _affordable := PackedByteArray()
var _reach: int = -1


func setup(vending: Vending) -> void:
	_vending = vending
	_body = load(BODY)
	_icons = load(LootIcons.ATLAS)
	_frames.clear()
	var catalog: ItemCatalog = Session.catalog()
	for i: int in vending.count():
		var item: ItemDef = catalog.item(vending.def_of(i).item)
		_frames.append(LootIcons.frame(item.icon if item != null else ""))
	_affordable.resize(vending.count())
	_affordable.fill(1)
	queue_redraw()


## Redraws only when what you can afford or the machine in reach changes.
func sync(bits: int, reach: int) -> void:
	var changed: bool = reach != _reach
	_reach = reach
	for i: int in _vending.count():
		var can: int = 1 if bits >= _vending.def_of(i).price else 0
		if can != _affordable[i]:
			_affordable[i] = can
			changed = true
	if changed:
		queue_redraw()


func is_affordable(i: int) -> bool:
	return _affordable[i] == 1


func prompt_shown() -> int:
	return _reach


func _draw() -> void:
	for i: int in _vending.count():
		var top: Vector2 = _vending.bounds(i).position
		var tint: Color = Color.WHITE if is_affordable(i) else DIM
		draw_texture(_body, top, tint)
		var src := Rect2(_frames[i] * LootIcons.FRAME, 0, LootIcons.FRAME, LootIcons.FRAME)
		draw_texture_rect_region(
			_icons,
			Rect2(top + ICON_AT, Vector2.ONE * LootIcons.FRAME),
			src,
			tint,
		)
		_draw_tag(i, top)


## Price tag centred above the machine, with the F key in front in reach.
func _draw_tag(i: int, top: Vector2) -> void:
	var colour: Color = PRICE if is_affordable(i) else UiStyle.WARN_TEXT
	var key: String = Settings.key("interact") if i == _reach else ""
	WorldTag.draw(self, top + Vector2(16, -1), str(_vending.def_of(i).price), colour, key)
