class_name FitPanel
extends Control
## The right-hand column of the LAUNCH BAY while a box is picked (Drafts 58 and 67):
## what is on, everything in the stash that fits and how each compares, and what
## could be made for it now. The start buffs and your totals open here too.
## Dropping something here takes it off.

const ROW_WIDTH := 396.0
## The words start here, clear of the 32 px picture.
const ROW_LEFT := 56.0
const ROW_TEXT := 334.0
const ROW_LEAST := 52.0
## The most the paper shows before it rolls.
const PAPER_ROLL := 342.0

var desk: LoadUp
var _kit: KitPanel
var _rows: Array[Button] = []

@onready var _head: Label = $Head
@onready var _close: Button = $Close
@onready var _scroll: ScrollContainer = $Scroll
@onready var _list: VBoxContainer = $Scroll/List
@onready var _paper: PanelContainer = $Paper
@onready var _sums: VBoxContainer = $Paper/Roll/Sums


func setup(owner_desk: LoadUp) -> void:
	desk = owner_desk
	_kit = desk.kit
	_close.pressed.connect(desk.close_side)
	set_drag_forwarding(Callable(), _can_take, _take)


func rows() -> Array[Button]:
	return _rows


func heading() -> String:
	return _head.text


## The column's words, for tests and nothing else.
func text() -> String:
	var words := PackedStringArray()
	for from: Node in [_list, _sums]:
		if not (from as CanvasItem).is_visible_in_tree():
			continue
		for label: Node in from.find_children("*", "Label", true, false):
			words.append((label as Label).text)
		for label: Node in from.find_children("*", "RichTextLabel", true, false):
			words.append((label as RichTextLabel).get_parsed_text())
	return "\n".join(words)


func _start(title: String, on_paper: bool) -> void:
	_rows.clear()
	ScreenParts.clear(_list)
	ScreenParts.clear(_sums)
	_head.text = title
	_paper.visible = on_paper
	_scroll.visible = not on_paper
	# A list rebuilt at the same height leaves the scroll area with a stale size.
	_scroll.update_minimum_size.call_deferred()


func show_totals() -> void:
	_start("YOUR TOTALS", true)
	var screen: MothershipScreen = desk.screen
	var lines: PackedStringArray = FitText.totals(screen.profile, screen.catalog)
	for id: String in screen.loadout.start_buffs.picked:
		lines.append("Start buff: %s" % desk.buff(id).label(1))
	if lines.is_empty():
		lines.append("Nothing on yet.")
	for line: String in lines:
		ScreenParts.styled(_sums, line, &"PaperText", true)
	_fit_paper.call_deferred()


## The paper is as long as its lines, up to where LAUNCH starts.
func _fit_paper() -> void:
	var roll := _sums.get_parent() as ScrollContainer
	roll.custom_minimum_size.y = minf(_sums.get_combined_minimum_size().y, PAPER_ROLL)
	_paper.reset_size()


func show_buffs() -> void:
	var buffs: StartBuffs = desk.screen.loadout.start_buffs
	_start("START BUFF, %d BITS" % buffs.price, false)
	for id: String in buffs.stock:
		var def: BuffDef = desk.buff(id)
		_add_buff(def.name.to_upper(), def.bonus_text(1), id, buffs.picked.has(id))
	_add_buff("NONE", "No buff", "", buffs.picked.is_empty())
	var more: int = desk.screen.progression.def.start_buffs.size() - buffs.slots
	var words: String = "Lasts one raid."
	if more > 0:
		words += " Lee sells %d more slot%s." % [more, "" if more == 1 else "s"]
	ScreenParts.label(_list, words, UiStyle.MUTE, true)


func _add_buff(title: String, about: String, id: String, on: bool) -> void:
	var row := Button.new()
	row.focus_mode = Control.FOCUS_NONE
	row.custom_minimum_size = Vector2(ROW_WIDTH, 48)
	for state: String in ["normal", "hover", "pressed"]:
		var box: StyleBoxFlat = _face(on, state == "hover")
		row.add_theme_stylebox_override(state, box)
	ScreenParts.styled(row, title, &"TitleS").position = Vector2(12, 5)
	ScreenParts.label(row, about, UiStyle.MUTE).position = Vector2(12, 25)
	row.pressed.connect(desk.pick_buff.bind(id))
	_list.add_child(row)
	_rows.append(row)


static func _face(on: bool, hovered: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.anti_aliasing = false
	box.bg_color = UiStyle.PLATE_HOVER if hovered else UiStyle.PLATE
	if on:
		box.bg_color = LoadoutCell.FILL_ON
		box.border_color = UiStyle.BRAND
		box.set_border_width_all(3)
	return box


## Lists what fits the picked `place`.
func show_place(place: LoadoutPlace) -> void:
	var was: int = _scroll.scroll_vertical
	var screen: MothershipScreen = desk.screen
	_start("FITS " + _title_of(place), false)
	var worn: PodSlot = LoadoutEdit.held(screen.profile, place)
	if worn != null:
		var off: LoadoutCell = _add_row(place, worn, null, "ON NOW: click to take off", true)
		off.pressed.connect(_kit.take_off.bind(place))
	var choices: Array[PodSlot] = LoadoutEdit.choices(screen.profile, place, screen.catalog)
	for thing: PodSlot in choices:
		var row: LoadoutCell = _add_row(place, thing, worn, _where(thing), false)
		row.pressed.connect(_kit.put_on.bind(place, thing))
	if choices.is_empty():
		var other: String = "else " if worn != null else ""
		ScreenParts.label(_list, "Nothing %sin the stash fits." % other, UiStyle.MUTE)
	_add_makes(place, worn)
	_scroll.set_deferred("scroll_vertical", was)


## What the bench could make for it now, that you do not have.
func _add_makes(place: LoadoutPlace, worn: PodSlot) -> void:
	var found: Array[ItemDef] = makes(place, worn)
	if found.is_empty():
		return
	ScreenParts.styled(_list, "YOU CAN MAKE", &"TitleS")
	for item: ItemDef in found:
		var thing: PodSlot = PodSlot.make(0, item.id, 1)
		var row: LoadoutCell = _add_row(place, thing, worn, "Click to make it and put it on", false)
		row.choice = null
		row.pressed.connect(desk.make_for.bind(place, item.id))


func makes(place: LoadoutPlace, worn: PodSlot) -> Array[ItemDef]:
	var screen: MothershipScreen = desk.screen
	if not screen.upgrades.has("bench"):
		return []
	return BenchRules.craftable(screen.profile, screen.catalog).filter(
		func(item: ItemDef) -> bool:
			var thing: PodSlot = PodSlot.make(0, item.id, 1)
			return (
				(worn == null or worn.item_id != item.id)
				and screen.profile.stash.count_of(item.id) == 0
				and BenchRules.can_craft(screen.profile, item, screen.catalog)
				and LoadoutEdit.accepts(screen.profile, place, thing, screen.catalog)
			),
	)


func _title_of(place: LoadoutPlace) -> String:
	match place.kind:
		LoadoutPlace.Kind.GEAR:
			return GearRules.place_name(place.index)
		LoadoutPlace.Kind.GUN:
			return "WEAPON %d" % (place.index + 1)
		LoadoutPlace.Kind.OFF_HAND:
			return "THE PAIR"
	var gun: PodSlot = LoadoutEdit.gun_of(desk.screen.profile, place)
	var item: ItemDef = desk.screen.catalog.item(gun.item_id)
	return ModDef.slot_name(place.slot, desk.screen.catalog.gun(item.weapon).flesh)


func _where(thing: PodSlot) -> String:
	var at: int = desk.screen.profile.guns.find(thing)
	return "In slot %d: they swap over" % (at + 1) if at >= 0 else ""


func _add_row(
	place: LoadoutPlace,
	thing: PodSlot,
	worn: PodSlot,
	note: String,
	is_on: bool,
) -> LoadoutCell:
	var catalog: ItemCatalog = desk.screen.catalog
	var item: ItemDef = catalog.item(thing.item_id)
	var row: LoadoutCell = LoadoutCell.make(_kit, place, Rect2(0, 0, ROW_WIDTH, ROW_LEAST))
	row.choice = thing
	_list.add_child(row)
	var pair: String = " x2" if thing.off_hand != null else ""
	var title: Label = ScreenParts.styled(row, (item.name + pair).to_upper(), &"TitleS")
	title.position = Vector2(ROW_LEFT, 4)
	title.size.x = ROW_TEXT
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var words := RichTextLabel.new()
	words.bbcode_enabled = true
	words.scroll_active = false
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.position = Vector2(ROW_LEFT, 24)
	words.size = Vector2(ROW_TEXT, 200)
	words.add_theme_color_override("default_color", UiStyle.MUTE)
	row.add_child(words)
	words.text = FitText.about(thing, worn, catalog)
	if not note.is_empty():
		words.text += "\n[color=#%s]%s[/color]" % [UiStyle.PAPER.to_html(false), note]
	row.custom_minimum_size.y = maxf(words.get_content_height() + 30.0, ROW_LEAST)
	words.size.y = row.custom_minimum_size.y - 26.0
	var zoom: float = 1.0 if item.kind == "weapon" else 2.0
	row.show_thing(GunLooks.picture(item), zoom, Rarity.color(item.tier), is_on)
	row.place_picture(Vector2(30.0 - ROW_WIDTH * 0.5, 0))
	_rows.append(row)
	return row


func _can_take(_at: Vector2, data: Variant) -> bool:
	return _kit.can_drop(null, data)


func _take(_at: Vector2, data: Variant) -> void:
	_kit.drop(null, data)
