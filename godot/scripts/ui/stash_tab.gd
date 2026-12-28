class_name StashTab
extends Control
## The STASH tab (Stage 5 step 6; DESIGN §9): everything you own in one grid,
## best first, with the kind filters and a ticket for the hovered item: what it
## is, what needs it and what it sells for. Click or drag to pick, then SELL, at
## the shops' price (Draft 64). SELL SPARES sells the parts nothing needs, after
## saying which. Rules: PodSort, PartNeeds, ShopRules.

const HELP := "Point at an item to see what it is. Click to pick it for selling."
const MESSAGE_SECONDS := 3.5
const SPARES_NAMED := 6

var screen: MothershipScreen
var sort: PodSort
var _filter: String = ""
var _info_text: String = ""
var _needs: PartNeeds
var _spares: Dictionary[String, int] = { }
var _message_left: float = 0.0

@onready var _head: Label = $Left/Head
@onready var _filters: KindFilter = $Left/Filters
@onready var _grid: PodGridView = $Left/Grid
@onready var _more: Label = $More
@onready var _info: ItemTicket = $Info
@onready var _message: Label = $Message
@onready var _sell: Button = $Sell
@onready var _sell_spares: Button = $SellSpares
@onready var _clear: Button = $Clear
@onready var _confirm: ConfirmBox = $Confirm


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	_grid.catalog = screen.catalog
	_grid.cell_hovered.connect(_on_hovered)
	_grid.slot_clicked.connect(_on_slot_clicked)
	_grid.slots_dragged.connect(_on_dragged)
	_filters.picked.connect(set_filter)
	_sell.pressed.connect(sell_picked)
	_sell_spares.pressed.connect(ask_spares)
	_clear.pressed.connect(clear_pick)
	_confirm.confirmed.connect(sell_spares)
	_confirm.refused.connect(close_confirm)
	for button: Button in [_sell, _sell_spares, _clear]:
		button.focus_mode = Control.FOCUS_NONE
	_info.show_words(HELP)
	# Over the whole screen, tabs and all, not only this pane.
	_confirm.top_level = true
	_confirm.position = Vector2.ZERO
	_confirm.size = Vector2(GameScreen.SOURCE_SIZE)
	rebuild()


## A fresh sorter over the stash (after the stash changed elsewhere).
func rebuild() -> void:
	sort = PodSort.of_stash(
		screen.profile.stash,
		screen.catalog,
		screen.pod_def,
		screen.shop_def.sell_rate,
	)
	sort.freed = QuestRules.freed_items(screen.profile, screen.content.quests)


func _process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_message.text = ""


## The SELL SPARES question, which owns the keys while it is up.
func is_modal_open() -> bool:
	return _confirm.visible


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not _confirm.visible:
		return
	if event.is_action_pressed("ui_accept"):
		sell_spares()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		close_confirm()
	else:
		return
	get_viewport().set_input_as_handled()


func grid() -> PodGridView:
	return _grid


func set_filter(kind: String) -> void:
	_filter = kind
	refresh()


func refresh() -> void:
	var stash: Stash = screen.profile.stash
	var shown: Array[PodSlot] = sort.in_place(PodSort.POD)
	var none: Array[int] = []
	_grid.show_slots(shown, maxi(stash.capacity, shown.size()), none, sort.selected, _faded(shown))
	var named: String = KindFilter.name_of(_filter).to_upper()
	_head.text = named if not named.is_empty() else "STASH %d/%d" % [shown.size(), stash.capacity]
	_more.visible = shown.size() > _grid.columns * _grid.rows
	_filters.show_kind(_filter)
	_needs = PartNeeds.of(screen.profile, screen.catalog, screen.progression)
	_spares = _needs.spares(stash)
	_refresh_selling()


func _refresh_selling() -> void:
	var picked: Array[PodSlot] = sort.selected_in(PodSort.POD)
	var worth: int = 0
	for found: PodSlot in picked:
		worth += sort.value_of(found)
	_clear.visible = not picked.is_empty()
	_sell.disabled = picked.is_empty()
	_sell.theme_type_variation = &"" if picked.is_empty() else &"PrimaryButton"
	_sell.text = (
		"CLICK ITEMS TO SELL THEM"
		if picked.is_empty()
		else "SELL %d FOR %s b" % [picked.size(), MothershipScreen.group(worth)]
	)
	_sell_spares.disabled = _spares.is_empty()
	_sell_spares.text = (
		"NO SPARE PARTS"
		if _spares.is_empty()
		else "SELL SPARE PARTS FOR %s b" % MothershipScreen.group(_spares_worth())
	)


func _spares_worth() -> int:
	return ShopRules.worth(screen.shop_def, screen.catalog, _spares)


func _faded(shown: Array[PodSlot]) -> Dictionary[int, bool]:
	var faded: Dictionary[int, bool] = { }
	if _filter.is_empty():
		return faded
	for found: PodSlot in shown:
		if ItemLook.category(screen.catalog.item(found.item_id)) != _filter:
			faded[found.uid] = true
	return faded


## What the hovered item is, does and sells for (BBCode).
func info_text() -> String:
	return _info_text


func message_text() -> String:
	return _message.text


func say(text: String) -> void:
	_message.text = text
	_message_left = MESSAGE_SECONDS


func clear_pick() -> void:
	sort.clear_selection()
	refresh()


func _on_slot_clicked(uid: int, _shift: bool) -> void:
	if sort.is_quest(sort.slot(uid)):
		_refuse("Story items are not for sale while their quest is open.")
		return
	sort.toggle(uid)
	screen.play(&"pod_move")
	refresh()


func _on_dragged(uids: Array[int]) -> void:
	for uid: int in uids:
		if not sort.is_quest(sort.slot(uid)):
			sort.selected[uid] = true
	refresh()


func _refuse(why: String) -> void:
	say(why)
	screen.play(&"shop_refuse")


func sell_picked() -> void:
	var count: int = sort.selected_in(PodSort.POD).size()
	if count == 0:
		return
	var paid: int = ShopRules.sell(screen.profile, sort)
	if paid < 0:
		_refuse("No room for the mods on those guns: free some slots first.")
		return
	_sold("Sold %d slot%s for %d bits." % [count, "" if count == 1 else "s", paid])


## Says what would go and what for, and asks.
func ask_spares() -> void:
	if _spares.is_empty():
		return
	var names := PackedStringArray()
	for id: String in _spares:
		names.append("%s x%d" % [screen.catalog.item(id).name, _spares[id]])
	var more: int = names.size() - SPARES_NAMED
	if more > 0:
		names = names.slice(0, SPARES_NAMED)
		names.append("%d more" % more)
	screen.play(&"ui_select")
	_confirm.ask(
		"SELL SPARE PARTS?",
		"%s, for %d bits.\nEnough stays for all your recipes and upgrades."
		% [", ".join(names), _spares_worth()],
		"SELL  [ENTER]",
	)


func close_confirm() -> void:
	_confirm.hide()


func sell_spares() -> void:
	close_confirm()
	var paid: int = ShopRules.sell_items(screen.profile, screen.shop_def, screen.catalog, _spares)
	if paid > 0:
		_sold("Sold your spare parts for %d bits." % paid)


func _sold(news: String) -> void:
	screen.play(&"shop_sell")
	say(news)
	_info_text = ""
	_info.show_words(HELP)
	screen.settle_claims()
	screen.changed(true)


func _on_hovered(index: int) -> void:
	var uid: int = _grid.uid_at(index)
	if uid < 0:
		_info_text = ""
		_info.show_words(HELP)
		return
	var found: PodSlot = sort.slot(uid)
	_info_text = _describe(found)
	var worth: int = -1 if sort.is_quest(found) else sort.value_of(found)
	_info.show_item(found, screen.catalog, worth, _rule(found))


## What stops an item being sold, or makes it worth nothing.
func _rule(found: PodSlot) -> String:
	if sort.is_quest(found):
		return "Hand it in on COMMS. It can't be sold while its quest is open."
	if screen.catalog.item(found.item_id).kind == "quest_story":
		return "Its quest is done, so it is worth nothing."
	return _need_line(found)


func _need_line(found: PodSlot) -> String:
	return _needs.line(found.item_id)


func _describe(found: PodSlot) -> String:
	var def: ItemDef = screen.catalog.item(found.item_id)
	var head: String = "[color=#%s]%s[/color] x%d  %s %s" % [
		Rarity.color(def.tier).to_html(false),
		def.name,
		found.count,
		def.rarity,
		ItemLook.word(def),
	]
	head += "\n" + ItemText.flavour_line(def) + _effects(found)
	if sort.is_quest(found):
		return head + "\nStory item: hand it in on COMMS. It can't be sold while its quest is open."
	if def.kind == "quest_story":
		return head + "\nIts quest is done: a spare is worth nothing, but a shop will take it."
	head += "\nSells for %d each (%d for this slot)" % [def.recycle_bits, sort.value_of(found)]
	return (head + "\n" + _need_line(found)).strip_edges()


func _effects(found: PodSlot) -> String:
	return GearText.hover_line(found, screen.catalog) + ModText.hover_line(found, screen.catalog)
