class_name StashTab
extends Control
## The STASH tab (Stage 5 step 6; DESIGN §9): everything you own in one grid,
## best first, with the kind filters and a ticket for the hovered item. Nothing leaves from here since Draft 60: any NPC's SHOP on COMMS
## buys it at full value (the recycler is only on the pod screen).

const HELP := "Point at an item to see what it is and what it sells for."

var screen: MothershipScreen
var sort: PodSort
var _filter: String = ""
var _info_text: String = ""

@onready var _head: Label = $Left/Head
@onready var _filters: KindFilter = $Left/Filters
@onready var _grid: PodGridView = $Left/Grid
@onready var _more: Label = $More
@onready var _info: ItemTicket = $Info


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	_grid.catalog = screen.catalog
	_grid.cell_hovered.connect(_on_hovered)
	_filters.picked.connect(set_filter)
	_info.show_words(HELP)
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


func is_modal_open() -> bool:
	return false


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
	return ""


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
	return head + "\nSells for %d each (%d for this slot)" % [
		def.recycle_bits,
		sort.value_of(found),
	]


func _effects(found: PodSlot) -> String:
	return GearText.hover_line(found, screen.catalog) + ModText.hover_line(found, screen.catalog)
