class_name FitPanel
extends PanelContainer
## The right-hand panel on LOADOUT (Draft 58): what you wear adds up to, or,
## with a place picked, everything that fits it and how each compares with what
## is there. Dropping something here takes it off.

const ROW_WIDTH := 288.0
const ROW_TEXT := 224.0
const ROW_LEAST := 46.0

var _tab: LoadoutTab
var _rows: Array[LoadoutCell] = []
## The panel's full height.
var _tall: float = 0.0

@onready var _head: Label = $Box/Head
@onready var _scroll: ScrollContainer = $Box/Scroll
@onready var _list: VBoxContainer = $Box/Scroll/List


func _ready() -> void:
	_list.minimum_size_changed.connect(_trim)
	_list.resized.connect(_trim)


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
	# A list rebuilt at the same height leaves the scroll area with a stale size,
	# and the next scroll would cut its range to nothing.
	_scroll.update_minimum_size.call_deferred()


func show_totals() -> void:
	_clear()
	_head.text = "YOUR TOTALS"
	_as_paper(true)
	var screen: MothershipScreen = _tab.screen
	if screen.loadout.freebie:
		var words: String = "The freebie kit takes no gear or mods. Yours stay home, safe."
		ScreenParts.styled(_list, words, &"PaperText", true)
		return
	var lines: PackedStringArray = FitText.totals(screen.profile, screen.catalog)
	for line: String in lines:
		ScreenParts.styled(_list, line, &"PaperText", true)
	if lines.size() > 9:
		return
	var hint: String = "Click a box to see what fits it, or drag things about."
	ScreenParts.styled(_list, hint, &"PaperMuteText", true)


## Your totals are a sum, so they are on paper; a list to pick from is not.
func _as_paper(on: bool) -> void:
	theme_type_variation = &"ReceiptPanel" if on else &""
	_head.theme_type_variation = &"PaperTitleS" if on else &"TitleS"
	if _tall == 0.0:
		_tall = size.y
	size.y = _tall


## Cuts the paper to its lines.
func _trim() -> void:
	if theme_type_variation == &"ReceiptPanel" and _tall > 0.0:
		size.y = minf(_list.get_combined_minimum_size().y + 60.0, _tall)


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
	_as_paper(false)
	_head.text = title
	if worn != null:
		_add_row(place, worn, null, "On now. Click to take off", focus == 0)
	for thing: PodSlot in choices:
		_add_row(place, thing, worn, _where(thing), focus == _rows.size())
	if choices.is_empty():
		ScreenParts.label(_list, _nothing(place), UiStyle.MUTE, true)
	_scroll.set_deferred("scroll_vertical", was)


## Scrolls to `row`, once the rebuilt list has been laid out: until then every
## row is still at the top.
func follow(row: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if row >= 0 and row < _rows.size():
		_scroll.ensure_control_visible(_rows[row])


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
	var row: LoadoutCell = LoadoutCell.make(_tab, place, Rect2(0, 0, ROW_WIDTH, ROW_LEAST))
	row.choice = thing
	row.pressed.connect(_tab.choose.bind(_rows.size()))
	_list.add_child(row)
	var words := RichTextLabel.new()
	words.bbcode_enabled = true
	words.scroll_active = false
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.position = Vector2(60, 4)
	words.size = Vector2(ROW_TEXT, 200)
	row.add_child(words)
	words.text = "%s%s  [color=#%s]%s[/color]\n%s" % [
		"> " if focused else "",
		(item.name + (" x2" if thing.off_hand != null else "")).to_upper(),
		UiStyle.MUTE.to_html(false),
		item.rarity,
		FitText.about(thing, worn, catalog),
	]
	if not note.is_empty():
		words.text += "\n[color=#%s]%s[/color]" % [UiStyle.MUTE.to_html(false), note]
	row.custom_minimum_size.y = maxf(words.get_content_height() + 8.0, ROW_LEAST)
	words.size.y = row.custom_minimum_size.y - 4.0
	var gun: bool = item.kind == "weapon"
	var is_worn: bool = worn == null and note.begins_with("On now")
	# Yellow is only ever what is on; the row the keys are on is cream.
	var edge: Color = UiStyle.PAPER if focused else Rarity.color(item.tier)
	row.show_thing(GunLooks.picture(item), 0.8 if gun else 2.0, edge, is_worn)
	row.place_picture(Vector2(30.0 - ROW_WIDTH * 0.5, 0))
	_rows.append(row)


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return _tab.can_drop(null, data)


func _drop_data(_at: Vector2, data: Variant) -> void:
	_tab.drop(null, data)
