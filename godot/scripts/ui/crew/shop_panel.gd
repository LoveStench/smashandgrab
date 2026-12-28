class_name ShopPanel
extends VBoxContainer
## An NPC's SHOP on CREW (Drafts 60 and 67): three basic parts that never sell
## out (hold to keep buying) and the lots of this half hour, each gone once
## bought. Shops only sell; you sell from the stash, and SELL SPARES is here too.
## Rows are only rebuilt when the shelf changes, so a held button is never
## replaced.

const BUTTON := Vector2(96, 30)
const PART_PICTURE := 32.0

var crew: Crew
var npc: String = ""
var _shown: Array = []
var _clock: Label
var _spares: Button
## Every BUY button and what it buys; and each basic part's count.
var _buys: Dictionary[Button, ItemDef] = { }
var _counts: Dictionary[String, Label] = { }
var _basic_buttons: Dictionary[String, Button] = { }
var _repeat := HoldRepeat.new()
var _held_part: String = ""
var _second: int = -1


func show_shop(owner_crew: Crew) -> void:
	crew = owner_crew
	npc = crew.npc_id
	var key: Array = [npc, is_open(), str(crew.screen.profile.shop_lots.get(npc, []))]
	if key != _shown:
		_shown = key
		_rebuild()
	_refresh_prices()


func is_open() -> bool:
	var screen: MothershipScreen = crew.screen
	var keeper: ShopKeeper = screen.shop_def.shop_of(npc)
	return keeper != null and ShopRules.is_open(screen.profile, keeper, screen.progression)


func _rebuild() -> void:
	ScreenParts.clear(self)
	_buys.clear()
	_counts.clear()
	_basic_buttons.clear()
	_let_go()
	_clock = null
	_spares = null
	if not is_open():
		ScreenParts.label(self, "Not open yet: finish a job first, under WORK.", UiStyle.MUTE)
		return
	_heading("ALWAYS IN STOCK", "hold to buy more")
	var shelf: HBoxContainer = ScreenParts.row(self, 10)
	for id: String in crew.screen.shop_def.shop_of(npc).basics:
		_add_basic(shelf, crew.screen.catalog.item(id))
	_clock = _heading("THIS HALF HOUR", "")
	_second = -1
	for k: int in ShopStock.LOTS:
		var item: ItemDef = ShopRules.lot(crew.screen.profile, npc, k, crew.screen.catalog)
		if item == null:
			_add_sold()
		else:
			_buy_button(_row(item), item).pressed.connect(crew.buy_lot.bind(k))
	_add_selling()


## A title with a quiet note after it; returns the note.
func _heading(title: String, note: String) -> Label:
	var line: HBoxContainer = ScreenParts.row(self, 12)
	ScreenParts.styled(line, title, &"TitleS")
	return ScreenParts.label(line, note, UiStyle.MUTE)


## A plate for one thing on the shelf; returns its line.
func _plate(parent: Node, edge: Color, tall: float) -> HBoxContainer:
	var plate := PanelContainer.new()
	var box: StyleBoxFlat = ScreenParts.strip_box(edge)
	box.content_margin_top = 4.0
	box.content_margin_bottom = 4.0
	plate.add_theme_stylebox_override("panel", box)
	plate.custom_minimum_size.y = tall
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(plate)
	return ScreenParts.row(plate, 6)


func _add_basic(shelf: HBoxContainer, item: ItemDef) -> void:
	var line: HBoxContainer = _plate(shelf, UiStyle.SEAM, 50)
	BenchPanel.add_picture(line, item, crew.screen.catalog, PART_PICTURE)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	ScreenParts.label(words, item.name)
	_counts[item.id] = ScreenParts.label(words, "", UiStyle.MUTE)
	var buy: Button = _buy_button(line, item)
	buy.custom_minimum_size.x = 58
	buy.button_down.connect(_hold.bind(item.id))
	buy.button_up.connect(_let_go)
	_basic_buttons[item.id] = buy


func _add_sold() -> void:
	var line: HBoxContainer = _plate(self, UiStyle.SEAM, 48)
	var gone: Label = ScreenParts.label(line, "SOLD", UiStyle.MUTE)
	gone.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _buy_button(line: Container, item: ItemDef) -> Button:
	var made := Button.new()
	made.focus_mode = Control.FOCUS_NONE
	line.add_child(made)
	made.custom_minimum_size = BUTTON
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_buys[made] = item
	return made


## Picture, name, rarity, and what it is, does or is for.
func _row(item: ItemDef) -> HBoxContainer:
	var screen: MothershipScreen = crew.screen
	var line: HBoxContainer = _plate(self, Rarity.color(item.tier), 48)
	BenchPanel.add_picture(line, item, screen.catalog)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	var named: HBoxContainer = ScreenParts.row(words)
	ScreenParts.styled(named, item.name.to_upper(), &"TitleS")
	ScreenParts.chip(named, item.rarity.to_upper(), Rarity.color(item.tier))
	var about: String = BenchPanel.effect_text(item, screen.catalog)
	if item.kind == "component":
		about = "you have %d. %s" % [
			screen.profile.stash.count_of(item.id),
			screen.deeds.needs().line(item.id),
		]
	elif about.is_empty():
		about = item.flavour if not item.flavour.is_empty() else ItemLook.word(item)
	var said: Label = ScreenParts.label(words, about, UiStyle.MUTE)
	said.clip_text = true
	said.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return line


func _add_selling() -> void:
	var line: HBoxContainer = _plate(self, UiStyle.BITS, 46)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	ScreenParts.styled(words, "SHORT OF BITS?", &"TitleS")
	var why: String = "Every shop pays the same, so you sell from the stash."
	ScreenParts.label(words, why, UiStyle.MUTE)
	_spares = ScreenParts.button(line, "", crew.ask_spares)
	_spares.name = "Spares"
	_spares.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var go: Button = ScreenParts.button(
		line,
		"STASH",
		crew.screen.show_place.bind(MothershipScreen.Place.LOAD_UP),
	)
	go.custom_minimum_size.x = 88
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## A lot you can't pay for says how much is short; the parts say how many you
## have.
func _refresh_prices() -> void:
	var bits: int = crew.screen.profile.bit_pool.bits
	for button: Button in _buys:
		var price: int = ShopRules.price(crew.screen.shop_def, _buys[button])
		var basic: bool = _basic_buttons.values().has(button)
		button.disabled = price > bits
		button.text = MothershipScreen.group(price)
		if price > bits and not basic:
			button.text = "%s SHORT" % MothershipScreen.group(price - bits)
	for id: String in _counts:
		_counts[id].text = "you have %d" % crew.screen.profile.stash.count_of(id)
	if _spares != null:
		var worth: int = crew.screen.deeds.spares_worth()
		_spares.visible = worth > 0
		_spares.text = "SELL SPARES +%s" % MothershipScreen.group(worth)


func _hold(id: String) -> void:
	_held_part = id
	_repeat = HoldRepeat.new()
	_step_hold(0.0)


func _let_go() -> void:
	_held_part = ""


func _process(delta: float) -> void:
	if crew == null or not is_visible_in_tree():
		_let_go()
		return
	if not _held_part.is_empty():
		_step_hold(delta)
	_tick_clock()


## Buys one on the press, then again and again until let go or refused.
func _step_hold(delta: float) -> void:
	var def: ShopDef = crew.screen.shop_def
	if not _repeat.step(true, delta, def.repeat_delay, def.repeat_interval):
		return
	if not crew.buy_basic(_held_part):
		_let_go()


## "... new in 12:04"; new stock comes in by itself while you look.
func _tick_clock() -> void:
	var screen: MothershipScreen = crew.screen
	var now: int = screen.now()
	if now == _second or _clock == null:
		return
	_second = now
	var left: int = ShopRules.seconds_left(screen.profile, screen.shop_def, now)
	if left > 0:
		_clock.text = "one of each, new in %s" % HulkReadout.clock(left)
		return
	screen.play(&"shop_restock")
	crew.say("New stock is in.")
	screen.changed(false)


## BUY button of basic part `item_id`, or null (tests).
func basic_button(item_id: String) -> Button:
	return _basic_buttons.get(item_id)


## BUY button of lot `index`, or null once it is sold (tests).
func lot_button(index: int) -> Button:
	var item: ItemDef = ShopRules.lot(crew.screen.profile, npc, index, crew.screen.catalog)
	for button: Button in _buys:
		if _buys[button] == item and not _basic_buttons.values().has(button):
			return button
	return null


func clock_text() -> String:
	return _clock.text if _clock != null else ""
