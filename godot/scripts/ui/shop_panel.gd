class_name ShopPanel
extends VBoxContainer
## An NPC's SHOP on COMMS (Draft 60). BUY: three basic parts that never sell
## out (hold to keep buying) and the lots of this half hour, each gone once
## bought. SELL: the whole stash in one grid; click or drag to pick, then one
## button sells the lot at full value, the same in every shop. Rows are only
## rebuilt when the shelf changes, so a held button is never replaced.

signal said(news: String)

const DEALS := {
	ShopRules.Deal.SHORT: "Not enough bits.",
	ShopRules.Deal.FULL: "No room in your stash.",
	ShopRules.Deal.GONE: "That one is gone.",
}
const GRID_COLUMNS := 15
const BUTTON := Vector2(90, 34)
const PART_PICTURE := 32.0

var screen: MothershipScreen
var npc: String = ""
var selling: bool = false
## What is picked to sell.
var sort: PodSort
var _shown: Array = []
var _clock: Label
var _what: RichTextLabel
var _grid: PodGridView
var _sell: Button
## Every BUY button and what it buys; and each basic part's count.
var _buys: Dictionary[Button, ItemDef] = { }
var _counts: Dictionary[String, Label] = { }
var _basic_buttons: Dictionary[String, Button] = { }
var _repeat := HoldRepeat.new()
var _held_part: String = ""
var _second: int = -1


func show_shop(owner_screen: MothershipScreen, npc_id: String) -> void:
	screen = owner_screen
	if npc != npc_id:
		selling = false
	npc = npc_id
	var key: Array = [npc, selling, is_open(), str(screen.profile.shop_lots.get(npc, []))]
	if key != _shown or selling:
		_shown = key
		_rebuild()
	_refresh_prices()


func is_open() -> bool:
	var keeper: ShopKeeper = screen.shop_def.shop_of(npc)
	return keeper != null and ShopRules.is_open(screen.profile, keeper, screen.progression)


func _rebuild() -> void:
	ScreenParts.clear(self)
	_buys.clear()
	_counts.clear()
	_basic_buttons.clear()
	_let_go()
	_clock = null
	if not is_open():
		ScreenParts.label(self, "Not open yet: do a job first (QUESTS).", UiStyle.MUTE)
		return
	_add_top()
	if selling:
		_add_sell()
	else:
		_add_buy()


func _add_top() -> void:
	var top: HBoxContainer = ScreenParts.row(self, 6)
	for sells: bool in [false, true]:
		var button: Button = ScreenParts.button(
			top,
			"SELL" if sells else "BUY",
			show_side.bind(sells),
			&"TabButton",
		)
		button.name = "SellSide" if sells else "BuySide"
		button.toggle_mode = true
		button.set_pressed_no_signal(sells == selling)
		button.custom_minimum_size = Vector2(64, 28)
	if not selling:
		ScreenParts.label(top, "Parts never sell out: hold to buy more", UiStyle.MUTE)
		_second = -1
		return
	_sell = ScreenParts.button(top, "", sell_picked)
	_sell.name = "Sell"
	ScreenParts.button(top, "CLEAR", clear_pick)


func show_side(sells: bool) -> void:
	selling = sells
	screen.play(&"ui_select")
	show_shop(screen, npc)

# --- BUY ---


func _add_buy() -> void:
	var shelf: HBoxContainer = ScreenParts.row(self, 8)
	for id: String in screen.shop_def.shop_of(npc).basics:
		_add_basic(shelf, screen.catalog.item(id))
	_clock = ScreenParts.label(self, "", UiStyle.MUTE)
	for k: int in ShopStock.LOTS:
		var item: ItemDef = ShopRules.lot(screen.profile, npc, k, screen.catalog)
		if item == null:
			_add_sold()
			continue
		_buy_button(_row(item), item).pressed.connect(buy_lot.bind(k))


## A basic part: picture, name, how many you have, and BUY, side by side with
## the others so every lot stays in view under them.
func _add_basic(shelf: HBoxContainer, item: ItemDef) -> void:
	var line: HBoxContainer = ScreenParts.row(shelf, UiStyle.GAP_S)
	BenchPanel.add_picture(line, item, screen.catalog, PART_PICTURE)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	ScreenParts.label(words, item.name.to_upper())
	_counts[item.id] = ScreenParts.label(words, "", UiStyle.MUTE)
	var buy: Button = _buy_button(line, item)
	buy.custom_minimum_size.x = 64
	buy.button_down.connect(_hold.bind(item.id))
	buy.button_up.connect(_let_go)
	_basic_buttons[item.id] = buy


func _add_sold() -> void:
	var gone: Label = ScreenParts.label(self, "SOLD", UiStyle.MUTE)
	gone.custom_minimum_size.y = 36
	gone.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _buy_button(line: Container, item: ItemDef) -> Button:
	var made: Button = Button.new()
	made.text = "%s b" % MothershipScreen.group(ShopRules.price(screen.shop_def, item))
	made.focus_mode = Control.FOCUS_NONE
	made.custom_minimum_size = BUTTON
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(made)
	_buys[made] = item
	return made


## Picture, name, rarity, and what it is or does.
func _row(item: ItemDef) -> HBoxContainer:
	var line: HBoxContainer = ScreenParts.row(self)
	BenchPanel.add_picture(line, item, screen.catalog)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	var named: HBoxContainer = ScreenParts.row(words)
	ScreenParts.label(named, item.name.to_upper())
	ScreenParts.chip(named, item.rarity.to_upper(), Rarity.color(item.tier))
	var about: String = BenchPanel.effect_text(item, screen.catalog)
	if about.is_empty():
		about = ItemLook.word(item)
	if item.kind == "component":
		about += "  ·  you have %d" % screen.profile.stash.count_of(item.id)
	ScreenParts.label(words, about, UiStyle.MUTE, true)
	return line


## Prices you can't meet are in the warning colour, and the parts say how many you have.
func _refresh_prices() -> void:
	for button: Button in _buys:
		var short: bool = (
			ShopRules.price(screen.shop_def, _buys[button]) > screen.profile.bit_pool.bits
		)
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			if short:
				button.add_theme_color_override(state, UiStyle.WARN_TEXT)
			else:
				button.remove_theme_color_override(state)
	for id: String in _counts:
		_counts[id].text = "you have %d" % screen.profile.stash.count_of(id)


func _hold(id: String) -> void:
	_held_part = id
	_repeat = HoldRepeat.new()
	_step_hold(0.0)


func _let_go() -> void:
	_held_part = ""


func _process(delta: float) -> void:
	if screen == null or not is_visible_in_tree():
		_let_go()
		return
	if not _held_part.is_empty():
		_step_hold(delta)
	_tick_clock()


## Buys one on the press, then again and again until let go or refused.
func _step_hold(delta: float) -> void:
	var def: ShopDef = screen.shop_def
	if not _repeat.step(true, delta, def.repeat_delay, def.repeat_interval):
		return
	if not buy_basic(_held_part):
		_let_go()


## "... new stock in 12:04"; new stock comes in by itself while you look.
func _tick_clock() -> void:
	var now: int = screen.now()
	if now == _second or _clock == null:
		return
	_second = now
	var left: int = ShopRules.seconds_left(screen.profile, screen.shop_def, now)
	if left > 0:
		_clock.text = "THIS HALF HOUR · one of each · new stock in %s" % HulkReadout.clock(left)
		return
	said.emit("New stock is in.")
	screen.play(&"shop_restock")
	screen.changed(false)


func buy_basic(item_id: String) -> bool:
	var deal: ShopRules.Deal = ShopRules.buy_basic(
		screen.profile,
		screen.shop_def,
		screen.catalog,
		npc,
		item_id,
	)
	return _settle(deal, item_id)


func buy_lot(index: int) -> bool:
	var item: ItemDef = ShopRules.lot(screen.profile, npc, index, screen.catalog)
	var deal: ShopRules.Deal = ShopRules.buy_lot(
		screen.profile,
		screen.shop_def,
		screen.catalog,
		npc,
		index,
	)
	return _settle(deal, item.id if item != null else "")


func _settle(deal: ShopRules.Deal, item_id: String) -> bool:
	if deal != ShopRules.Deal.DONE:
		said.emit(DEALS[deal])
		screen.play(&"shop_refuse")
		return false
	screen.play(&"shop_buy")
	said.emit("Bought: %s (in your stash)." % screen.item_name(item_id))
	screen.changed(true)
	return true


## BUY button of basic part `item_id`, or null (tests).
func basic_button(item_id: String) -> Button:
	return _basic_buttons.get(item_id)


func clock_text() -> String:
	return _clock.text if _clock != null else ""

# --- SELL ---


func _add_sell() -> void:
	sort = PodSort.of_stash(
		screen.profile.stash,
		screen.catalog,
		screen.pod_def,
		screen.shop_def.sell_rate,
	)
	sort.freed = QuestRules.freed_items(screen.profile, screen.content.quests)
	_what = RichTextLabel.new()
	_what.bbcode_enabled = true
	_what.scroll_active = false
	_what.custom_minimum_size = Vector2(0, 20)
	add_child(_what)
	_grid = PodGridView.new()
	_grid.catalog = screen.catalog
	_grid.columns = GRID_COLUMNS
	_grid.slot_clicked.connect(_on_slot_clicked)
	_grid.slots_dragged.connect(_on_dragged)
	_grid.cell_hovered.connect(_on_hovered)
	add_child(_grid)
	_refresh_sell()


func _refresh_sell() -> void:
	var shown: Array[PodSlot] = sort.in_place(PodSort.POD)
	var cells: int = maxi(screen.profile.stash.capacity, shown.size())
	_grid.rows = ceili(float(cells) / GRID_COLUMNS)
	_grid.custom_minimum_size = Vector2(
		GRID_COLUMNS * (PodGridView.CELL + PodGridView.GAP),
		_grid.rows * (PodGridView.CELL + PodGridView.GAP),
	)
	var no_states: Array[int] = []
	var locked: Dictionary[int, bool] = { }
	for slot: PodSlot in shown:
		if sort.is_quest(slot):
			locked[slot.uid] = true
	_grid.show_slots(shown, cells, no_states, sort.selected, locked)
	var picked: Array[PodSlot] = sort.selected_in(PodSort.POD)
	var worth: int = 0
	for slot: PodSlot in picked:
		worth += sort.value_of(slot)
	_sell.disabled = picked.is_empty()
	_sell.theme_type_variation = &"" if picked.is_empty() else &"PrimarySmall"
	_sell.text = (
		"PICK WHAT TO SELL"
		if picked.is_empty()
		else "SELL %d FOR %s b" % [picked.size(), MothershipScreen.group(worth)]
	)


func grid() -> PodGridView:
	return _grid


func clear_pick() -> void:
	sort.clear_selection()
	_refresh_sell()


func _on_slot_clicked(uid: int, _shift: bool) -> void:
	if sort.is_quest(sort.slot(uid)):
		said.emit("Story items are not for sale while their quest is open.")
		screen.play(&"shop_refuse")
		return
	sort.toggle(uid)
	screen.play(&"pod_move")
	_refresh_sell()


func _on_dragged(uids: Array[int]) -> void:
	for uid: int in uids:
		if not sort.is_quest(sort.slot(uid)):
			sort.selected[uid] = true
	_refresh_sell()


func _on_hovered(index: int) -> void:
	var uid: int = _grid.uid_at(index)
	_what.text = _describe(sort.slot(uid)) if uid >= 0 else ""


func _describe(slot: PodSlot) -> String:
	var item: ItemDef = screen.catalog.item(slot.item_id)
	return "[color=#%s]%s[/color] x%d  ·  %s %s  ·  %s" % [
		Rarity.color(item.tier).to_html(false),
		item.name,
		slot.count,
		item.rarity,
		ItemLook.word(item),
		"not for sale" if sort.is_quest(slot) else "sells for %d b" % sort.value_of(slot),
	]


func sell_picked() -> void:
	var count: int = sort.selected_in(PodSort.POD).size()
	if count == 0:
		screen.play(&"shop_refuse")
		return
	var paid: int = ShopRules.sell(screen.profile, sort)
	if paid < 0:
		said.emit("No room for the mods on those guns: free some slots first.")
		screen.play(&"shop_refuse")
		return
	screen.play(&"shop_sell")
	said.emit("Sold %d slot%s for %d bits." % [count, "" if count == 1 else "s", paid])
	screen.settle_claims()
	screen.changed(true)
