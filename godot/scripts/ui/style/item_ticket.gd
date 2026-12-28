class_name ItemTicket
extends Control
## The paper ticket for the item under the mouse: its picture, name, rarity as
## a word, what it does, its flavour line and what it recycles for. It has one
## fixed place on a screen and never follows the mouse.

const ICON := Rect2(12, 14, 64, 64)
const TEXT_X := 88.0
const BURST := Vector2(82, 76)
const LINE := 20.0
const CUT := 10.0

static var _colour_tags := RegEx.create_from_string("\\[/?color[^\\]]*\\]")

var _def: ItemDef
var _catalog: ItemCatalog
var _title: Label
var _tags: HBoxContainer
var _words: RichTextLabel
var _price: PriceBurst
## Held here: a texture loaded inside _draw is gone before it is shown.
var _frames: Texture2D = load(ItemLook.ATLAS)
var _icons: Texture2D = load(LootIcons.ATLAS)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_title = ScreenParts.styled(self, "", &"PaperTitleM")
	_title.position = Vector2(TEXT_X, 6)
	_tags = ScreenParts.row(self, 6)
	_tags.position = Vector2(TEXT_X, 31)
	_words = RichTextLabel.new()
	_words.theme_type_variation = &"PaperRich"
	_words.bbcode_enabled = true
	_words.scroll_active = false
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.position = Vector2(TEXT_X, 50)
	add_child(_words)
	_price = PriceBurst.new()
	_price.size = BURST
	add_child(_price)
	resized.connect(_place_price)
	_place_price()
	show_words("")


func _place_price() -> void:
	_price.position = Vector2(size.x - BURST.x - 6.0, 8.0)


## `worth` below zero shows no price; `note` is a rule worth knowing.
func show_item(found: PodSlot, catalog: ItemCatalog, worth: int, note: String = "") -> void:
	_catalog = catalog
	_def = catalog.item(found.item_id)
	_price.visible = worth >= 0
	_price.big = str(worth)
	_price.small = "BIT" if worth == 1 else "BITS"
	_set_title(_def.name.to_upper())
	_show_tags(found)
	var effects: String = (
		GearText.hover_line(found, catalog) + ModText.hover_line(found, catalog)
	).strip_edges()
	# Those lines colour their words for a dark plate; here they are ink.
	effects = _colour_tags.sub(effects, "", true)
	var lines := PackedStringArray()
	for line: String in [note, effects]:
		if not line.is_empty():
			lines.append(line)
	if not _def.flavour.is_empty():
		lines.append("[color=#%s]%s[/color]" % [UiStyle.PAPER_MUTE.to_html(false), _def.flavour])
	_words.theme_type_variation = &"PaperRich"
	_words.text = "\n".join(lines)
	_words.position.y = 50.0
	# Whole lines only, so none is cut in half.
	_words.size = Vector2(_room(), floorf((size.y - 54.0) / LINE) * LINE)
	queue_redraw()


## No item: a plain line of help on a dark plate, so bare paper never shouts.
func show_words(text: String) -> void:
	_def = null
	_price.hide()
	_set_title("")
	ScreenParts.clear(_tags)
	_words.theme_type_variation = &""
	_words.text = text
	_words.position = Vector2(14, 12)
	_words.size = Vector2(size.x - 28.0, size.y - 20.0)
	queue_redraw()


func title() -> String:
	return _title.text


func _show_tags(found: PodSlot) -> void:
	_words.position.x = TEXT_X
	ScreenParts.clear(_tags)
	var quest: bool = _def.kind == "quest_story"
	ScreenParts.chip(_tags, "QUEST" if quest else _def.rarity.to_upper(), Rarity.color(_def.tier))
	var word: String = ItemLook.word(_def)
	if found.count > 1:
		word += "  x%d" % found.count
	ScreenParts.styled(_tags, word, &"PaperText")


## The long names drop a size instead of running under the price.
func _set_title(text: String) -> void:
	_title.text = text
	var font: Font = get_theme_font(&"font", &"TitleM")
	var wide: float = font.get_string_size(text, 0, -1, UiStyle.TITLE_M).x
	var small: bool = wide > _room()
	_title.theme_type_variation = &"PaperTitleS" if small else &"PaperTitleM"
	_title.position.y = 10.0 if small else 6.0


func _room() -> float:
	return size.x - TEXT_X - (BURST.x + 12.0 if _price.visible else 12.0)


func _draw() -> void:
	if _def == null:
		draw_colored_polygon(_sheet(Vector2.ZERO), UiStyle.PLATE)
		return
	draw_colored_polygon(_sheet(Vector2(3, 3)), UiStyle.SHADOW)
	draw_colored_polygon(_sheet(Vector2.ZERO), UiStyle.PAPER)
	draw_rect(ICON, UiStyle.WELL)
	var tint: Color = Rarity.color(_def.tier)
	var shape: Rect2 = ItemLook.region(ItemLook.shape(_def))
	draw_texture_rect_region(_frames, ICON.grow(-2.0), shape, tint)
	var side: int = LootIcons.FRAME
	var from := Rect2(ItemLook.icon_frame(_def, _catalog) * side, 0, side, side)
	draw_texture_rect_region(_icons, ICON.grow(-8.0), from)


func _sheet(shift: Vector2) -> PackedVector2Array:
	return PackedVector2Array(
		[
			Vector2(CUT, 0) + shift,
			Vector2(size.x - CUT, 0) + shift,
			Vector2(size.x, CUT) + shift,
			size + shift,
			Vector2(0, size.y) + shift,
			Vector2(0, CUT) + shift,
		]
	)
