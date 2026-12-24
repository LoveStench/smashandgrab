class_name StashTab
extends Control
## The STASH tab (Stage 5 step 6; DESIGN §9, Drafts 29 and 32): the stash
## grid and the recycler, with the pod screen's grids and controls (click
## picks, a drag picks a group, Shift+click sends one across, Ctrl+A picks
## all, Esc drops the pick, R recycles behind a confirm) and the kind
## filters. A story item can't go in the recycler while its quest is open;
## once its quest is done a spare recycles for 0 bits (D5). Each recycle
## autosaves and lets waiting claims in. Rules: PodSort over the stash.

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
const MESSAGE_SECONDS := 2.4

var screen: MothershipScreen
var sort: PodSort
var _filter: String = ""
var _message_left: float = 0.0

@onready var _head: Label = $Left/Head
@onready var _filters: Container = $Left/Filters
@onready var _grid: PodGridView = $Left/Grid
@onready var _rec_grid: PodGridView = $Right/Grid
@onready var _worth: Label = $Right/Worth
@onready var _info: RichTextLabel = $Info
@onready var _message: Label = $Right/Message
@onready var _confirm: Control = $Confirm
@onready var _confirm_text: Label = $Confirm/Panel/Box/Text


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	_grid.catalog = screen.catalog
	_rec_grid.catalog = screen.catalog
	for grid: PodGridView in [_grid, _rec_grid]:
		grid.slot_clicked.connect(_on_slot_clicked)
		grid.slots_dragged.connect(_on_dragged)
	_grid.cell_hovered.connect(_on_hovered.bind(PodSort.POD))
	_rec_grid.cell_hovered.connect(_on_hovered.bind(PodSort.RECYCLER))
	$Left/Buttons/ToRecycler.pressed.connect(move_selected.bind(PodSort.POD))
	$Left/Buttons/Clear.pressed.connect(clear_selection)
	$Right/Back.pressed.connect(move_selected.bind(PodSort.RECYCLER))
	$Right/Recycle.pressed.connect(ask_recycle)
	$Confirm/Panel/Box/Buttons/Yes.pressed.connect(confirm_yes)
	$Confirm/Panel/Box/Buttons/No.pressed.connect(confirm_no)
	for label: String in FILTERS:
		var button := _filters.get_node(label) as Button
		button.icon = ItemLook.badge(FILTERS[label])
		button.pressed.connect(set_filter.bind(FILTERS[label]))
	for button: Node in find_children("*", "Button", true, false):
		(button as Button).focus_mode = Control.FOCUS_NONE
	_confirm.visible = false
	rebuild()


func _process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_message.text = ""


## A fresh sorter over the stash (after the stash changed elsewhere); drops
## the pick and empties the recycler back into the stash.
func rebuild() -> void:
	sort = PodSort.of_stash(screen.profile.stash, screen.catalog, screen.pod_def)
	sort.freed = QuestRules.freed_items(screen.profile, screen.content.quests)


func is_modal_open() -> bool:
	return _confirm.visible


func grid() -> PodGridView:
	return _grid


func recycler_grid() -> PodGridView:
	return _rec_grid


func message_text() -> String:
	return _message.text


func say(text: String) -> void:
	_message.text = text
	_message_left = MESSAGE_SECONDS


func move_selected(from: PodSlot.Place) -> void:
	var moving: Array[PodSlot] = sort.selected_in(from)
	if from == PodSort.RECYCLER and moving.is_empty():
		moving = sort.in_place(PodSort.RECYCLER)
	if moving.is_empty():
		say("Click items in the stash first" if from == PodSort.POD else "The recycler is empty")
		return
	_moved(
		moving.size(),
		sort.move(moving, PodSort.RECYCLER if from == PodSort.POD else PodSort.POD),
	)


func clear_selection() -> void:
	sort.clear_selection()
	refresh()


func set_filter(kind: String) -> void:
	_filter = kind
	refresh()


func ask_recycle() -> void:
	var count: int = sort.in_place(PodSort.RECYCLER).size()
	if count == 0:
		say("The recycler is empty")
		screen.play(&"kit_deny")
		return
	_confirm_text.text = (
		"Recycle %d slot%s for %d bits?\nThis can't be undone."
		% [count, "" if count == 1 else "s", sort.recycle_value()]
	)
	_confirm.visible = true


## Recycles: the slots leave the stash, the bits go to the pool, claims move
## into the room made, and the profile is saved (one write).
func confirm_yes() -> void:
	_confirm.visible = false
	var leaving: Array[PodSlot] = sort.in_place(PodSort.RECYCLER)
	var uids: Array[int] = []
	for slot: PodSlot in leaving:
		uids.append(slot.uid)
	if not ModRules.strip(screen.profile, uids, leaving.size()):
		say("No room for the mods on those guns: free some slots first")
		screen.play(&"kit_deny")
		return
	var gained: int = sort.recycle()
	sort.remove_recycled(screen.profile.stash)
	screen.profile.bit_pool.add(gained)
	screen.play(&"pod_recycle")
	say("Recycled for %d bits" % gained)
	rebuild()
	screen.settle_claims()
	screen.changed()


func confirm_no() -> void:
	_confirm.visible = false


func refresh() -> void:
	var stash: Stash = screen.profile.stash
	var shown: Array[PodSlot] = sort.in_place(PodSort.POD)
	var none: Array[int] = []
	_grid.show_slots(shown, maxi(stash.capacity, shown.size()), none, sort.selected, _faded(shown))
	var recycler: Array[PodSlot] = sort.in_place(PodSort.RECYCLER)
	var no_fade: Dictionary[int, bool] = { }
	_rec_grid.show_slots(recycler, _rec_grid.columns * _rec_grid.rows, none, sort.selected, no_fade)
	_head.text = "STASH %d/%d" % [shown.size(), stash.capacity]
	if shown.size() > _grid.columns * _grid.rows:
		_head.text += "  ·  scroll for more"
	_worth.text = (
		"%d slot%s · %d bits"
		% [recycler.size(), "" if recycler.size() == 1 else "s", sort.recycle_value()]
		if not recycler.is_empty()
		else "empty"
	)
	var picked: int = sort.selected_in(PodSort.POD).size()
	($Left/Buttons/ToRecycler as Button).text = (
		"Recycle selected (%d) >" % picked if picked > 0 else "Recycle selected >"
	)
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


func _on_slot_clicked(uid: int, shift: bool) -> void:
	if shift:
		_moved(1, sort.send(uid))
		return
	sort.toggle(uid)
	refresh()


func _on_dragged(uids: Array[int]) -> void:
	for uid: int in uids:
		sort.selected[uid] = true
	refresh()


func _moved(tried: int, refused: int) -> void:
	if refused > 0:
		say("Hand it in on COMMS first: story items can't be recycled while their quest is open")
		screen.play(&"kit_deny")
	if tried > refused:
		screen.play(&"pod_move")
	refresh()


## The hover text (BBCode) under the grids.
func info_text() -> String:
	return _info.text


func _on_hovered(index: int, place: PodSlot.Place) -> void:
	var grid_view: PodGridView = _grid if place == PodSort.POD else _rec_grid
	var uid: int = grid_view.uid_at(index)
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
		return head + "\nStory item: hand it in on COMMS. It can't be recycled while its quest is open."
	if def.kind == "quest_story":
		return head + "\nIts quest is done: a spare recycles for 0 bits."
	return head + "\nRecycles for %d each (%d for this slot)" % [
		def.recycle_bits,
		sort.value_of(found),
	]


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if _confirm.visible:
		if event.is_action_pressed("pod_launch") or event.is_action_pressed("pod_recycle"):
			confirm_yes()
		elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			confirm_no()
		else:
			return
	elif event.is_action_pressed("pod_recycle"):
		ask_recycle()
	elif event.is_action_pressed("pod_select_all"):
		sort.select_all(PodSort.POD)
		refresh()
	elif event.is_action_pressed("ui_cancel") and not sort.selected.is_empty():
		clear_selection()
	else:
		return
	get_viewport().set_input_as_handled()


func _effects(found: PodSlot) -> String:
	return GearText.hover_line(found, screen.catalog) + ModText.hover_line(found, screen.catalog)
