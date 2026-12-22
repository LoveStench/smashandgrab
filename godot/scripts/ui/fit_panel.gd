class_name FitPanel
extends PanelContainer
## The right-hand panel on LOADOUT (Draft 58): what you wear adds up to, or,
## with a place picked, everything that fits it and how each compares with what
## is there. Dropping something here takes it off.

const ROW_TEXT := 146.0
const ROW_LEAST := 46.0

var _tab: LoadoutTab
var _rows: Array[LoadoutCell] = []

@onready var _head: Label = $Box/Head
@onready var _scroll: ScrollContainer = $Box/Scroll
@onready var _list: VBoxContainer = $Box/Scroll/List


func setup(tab: LoadoutTab) -> void:
	_tab = tab


func rows() -> Array[LoadoutCell]:
	return _rows


func heading() -> String:
	return _head.text


## The panel's words, for tests and nothing else.
func text() -> String:
	var words := PackedStringArray()
	for label: Node in _list.find_children("*", "Label", true, false):
		words.append((label as Label).text)
	for label: Node in _list.find_children("*", "RichTextLabel", true, false):
		words.append((label as RichTextLabel).get_parsed_text())
	return "\n".join(words)


func _clear() -> void:
	_rows.clear()
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()


func show_totals() -> void:
	_clear()
	_head.text = "YOUR TOTALS"
	var screen: MothershipScreen = _tab.screen
	if screen.loadout.freebie:
		ScreenParts.label(
			_list,
			"The freebie kit takes no gear or mods. Yours stay home, safe.",
			MothershipScreen.MUTE,
			12,
			true,
		)
		return
	var lines: PackedStringArray = FitText.totals(screen.profile, screen.catalog)
	for line: String in lines:
		ScreenParts.label(_list, line, MothershipScreen.INK, 12, true)
	if lines.size() > 9:
		return
	var hint: String = "Click a box to see what fits it, or drag things about."
	ScreenParts.label(_list, hint, MothershipScreen.FAINT, 11, true)


## Lists `choices` for `place`, what is `worn` there first. `focus` is the row
## the keys are on.
func show_choices(
	title: String,
	place: LoadoutPlace,
	worn: PodSlot,
	choices: Array[PodSlot],
	focus: int,
) -> void:
	var was: int = _scroll.scroll_vertical
	_clear()
	_head.text = title
	if worn != null:
		_add_row(place, worn, null, "On now. Click to take off", focus == 0)
	for thing: PodSlot in choices:
		_add_row(place, thing, worn, _where(thing), focus == _rows.size())
	if choices.is_empty():
		ScreenParts.label(_list, _nothing(place), MothershipScreen.MUTE, 12, true)
	_scroll.set_deferred("scroll_vertical", was)


func follow(row: int) -> void:
	if row >= 0 and row < _rows.size():
		_scroll.ensure_control_visible.call_deferred(_rows[row])


func _nothing(place: LoadoutPlace) -> String:
	match place.kind:
		LoadoutPlace.Kind.GEAR:
			return "No other %s in the stash that fits" % GearRules.slot_of(place.index)
		LoadoutPlace.Kind.MOD:
			return "No other mods in the stash that fit"
		LoadoutPlace.Kind.OFF_HAND:
			return "You need another of the same gun in the stash"
	return "No other guns in the stash"


func _where(thing: PodSlot) -> String:
	var at: int = _tab.screen.profile.guns.find(thing)
	return "Weapon %d: they swap over" % (at + 1) if at >= 0 else ""


func _add_row(
	place: LoadoutPlace,
	thing: PodSlot,
	worn: PodSlot,
	note: String,
	focused: bool,
) -> void:
	var catalog: ItemCatalog = _tab.screen.catalog
	var item: ItemDef = catalog.item(thing.item_id)
	var row: LoadoutCell = LoadoutCell.make(_tab, place, Rect2(0, 0, 204, ROW_LEAST))
	row.choice = thing
	row.pressed.connect(_tab.choose.bind(_rows.size()))
	_list.add_child(row)
	var words := RichTextLabel.new()
	words.bbcode_enabled = true
	words.scroll_active = false
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for font: String in ["normal_font_size", "bold_font_size"]:
		words.add_theme_font_size_override(font, 11)
	words.add_theme_constant_override("line_separation", -1)
	words.position = Vector2(54, 3)
	words.size = Vector2(ROW_TEXT, 200)
	row.add_child(words)
	var colour: String = Rarity.color(item.tier).to_html(false)
	words.text = "[color=#%s]%s[/color]\n%s" % [
		colour,
		item.name + (" x2" if thing.off_hand != null else ""),
		FitText.about(thing, worn, catalog),
	]
	if not note.is_empty():
		words.text += "\n[color=#%s]%s[/color]" % [MothershipScreen.MUTE.to_html(false), note]
	row.custom_minimum_size.y = maxf(words.get_content_height() + 8.0, ROW_LEAST)
	words.size.y = row.custom_minimum_size.y - 4.0
	var gun: bool = item.kind == "weapon"
	var is_worn: bool = worn == null and note.begins_with("On now")
	var edge: Color = Rarity.color(item.tier).lightened(0.4 if focused else 0.0)
	row.show_thing(GunLooks.picture(item), 0.8 if gun else 2.0, edge, focused or is_worn)
	row.place_picture(Vector2(-75, 0))
	_rows.append(row)


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return _tab.can_drop(null, data)


func _drop_data(_at: Vector2, data: Variant) -> void:
	_tab.drop(null, data)
