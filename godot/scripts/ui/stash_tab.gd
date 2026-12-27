class_name StashTab
extends Control
## The STASH tab (Stage 5 step 6; DESIGN §9): everything you own in one grid,
## best first, with the kind filters and what the hovered item is, does and
## sells for. Nothing leaves from here since Draft 60: any NPC's SHOP on COMMS
## buys it at full value (the recycler is only on the pod screen).

const FILTERS := {
	"All": "",
	"Components": "component",
	"Weapons": "weapon",
	"Gear": "gear",
	"Mods": "mod",
	"Implants": "implant",
	"Blueprints": "blueprint",
	"Quest": "quest_story",
	"Ritual": "monster_part",
}

var screen: MothershipScreen
var sort: PodSort
var _filter: String = ""

@onready var _head: Label = $Left/Head
@onready var _filters: Container = $Left/Filters
@onready var _grid: PodGridView = $Left/Grid
@onready var _info: RichTextLabel = $Info


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	_grid.catalog = screen.catalog
	_grid.cell_hovered.connect(_on_hovered)
	for label: String in FILTERS:
		var button := _filters.get_node(label) as Button
		button.icon = ItemLook.badge(FILTERS[label])
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(set_filter.bind(FILTERS[label]))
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
	_head.text = "STASH %d/%d  ·  sell on COMMS, to anyone with a shop" % [
		shown.size(),
		stash.capacity,
	]
	if shown.size() > _grid.columns * _grid.rows:
		_head.text += "  ·  scroll for more"
	for label: String in FILTERS:
		(_filters.get_node(label) as Button).set_pressed_no_signal(FILTERS[label] == _filter)


func _faded(shown: Array[PodSlot]) -> Dictionary[int, bool]:
	var faded: Dictionary[int, bool] = { }
	if _filter.is_empty():
		return faded
	for found: PodSlot in shown:
		if ItemLook.category(screen.catalog.item(found.item_id)) != _filter:
			faded[found.uid] = true
	return faded


## The hover text (BBCode) under the grid.
func info_text() -> String:
	return _info.text


func _on_hovered(index: int) -> void:
	var uid: int = _grid.uid_at(index)
	_info.text = _describe(sort.slot(uid)) if uid >= 0 else ""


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
