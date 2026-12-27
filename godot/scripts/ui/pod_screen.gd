class_name PodScreen
extends Control
## The pod screen after extraction (DESIGN §9, Stage 3b plan, mockup in
## docs/plans/stage-03b-plan.html): the take-home grid with its red slots
## past the limit, the recycler, RECYCLE with a confirm, and LAUNCH once what
## is left fits. Click picks several slots, the move buttons send them across,
## Shift+click sends one, a drag picks a group. Quest items never leave the
## pod. Rules live in PodSort; this shows them, plays the cues and reports
## the launch. Placeholder UI.

signal launched(kept_slots: int, recycled_bits: int)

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
const OK_COLOR := Color("5ee05e")
const OVER_COLOR := RaidPalette.VIGNETTE
const MESSAGE_SECONDS := 2.2
const BITS_COUNT_SECONDS := 0.6

var sort: PodSort
var stash: Stash
var pool: BitPool
## Where the pod's cues play (the camera, so they are heard at full volume).
var cue_at := Vector2.ZERO
var _filter: String = ""
var _message_left: float = 0.0
var _launch_after_recycle: bool = false
var _shown_bits: float = 0.0

## The gun and refund lines (set by Main before the screen opens).
var homecoming_line: String = ""
var refund_line: String = ""

@onready var _count: Label = $Count
@onready var _limits: Label = $Limits
@onready var _bits: Label = $Bits
@onready var _pod_grid: PodGridView = $PodPanel/Grid
@onready var _rec_grid: PodGridView = $RecPanel/Grid
@onready var _filters: Container = $PodPanel/Filters
@onready var _worth: Label = $RecPanel/Worth
@onready var _what: RichTextLabel = $Info/What
@onready var _message: Label = $Info/Message
@onready var _launch: Button = $Info/Launch
@onready var _confirm: Control = $Confirm
@onready var _confirm_text: Label = $Confirm/Box/Text


func open(
	haul: RaidHaul,
	catalog: ItemCatalog,
	def: PodDef,
	home_stash: Stash,
	home_pool: BitPool,
) -> void:
	stash = home_stash
	pool = home_pool
	sort = PodSort.new(haul, catalog, def, stash.free_slots())
	_shown_bits = sort.bits_home()


func _ready() -> void:
	($Homecoming as Label).text = homecoming_line
	($Refund as Label).text = refund_line
	_pod_grid.catalog = sort.catalog
	_rec_grid.catalog = sort.catalog
	_pod_grid.slot_clicked.connect(_on_slot_clicked)
	_rec_grid.slot_clicked.connect(_on_slot_clicked)
	_pod_grid.slots_dragged.connect(_on_dragged)
	_rec_grid.slots_dragged.connect(_on_dragged)
	_pod_grid.cell_hovered.connect(_on_hovered.bind(PodSort.POD))
	_rec_grid.cell_hovered.connect(_on_hovered.bind(PodSort.RECYCLER))
	_connect_buttons()
	_confirm.visible = false
	refresh()


func _connect_buttons() -> void:
	$PodPanel/RecycleSelected.pressed.connect(move_selected.bind(PodSort.POD))
	$PodPanel/Clear.pressed.connect(clear_selection)
	$RecPanel/BackToPod.pressed.connect(move_selected.bind(PodSort.RECYCLER))
	$RecPanel/Recycle.pressed.connect(ask_recycle)
	_launch.pressed.connect(try_launch)
	$Confirm/Box/Yes.pressed.connect(confirm_yes)
	$Confirm/Box/No.pressed.connect(confirm_no)
	for label: String in FILTERS:
		var button := _filters.get_node(label) as Button
		button.icon = ItemLook.badge(FILTERS[label])
		button.pressed.connect(set_filter.bind(FILTERS[label]))
	for button: Node in find_children("*", "Button", true, false):
		(button as Button).focus_mode = Control.FOCUS_NONE


func _process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_message.text = ""
	var target: float = sort.bits_home()
	if _shown_bits < target:
		var step: float = maxf(target - _shown_bits, 1.0) * delta / BITS_COUNT_SECONDS * 4.0
		_shown_bits = minf(_shown_bits + step, target)
		_bits.text = "BITS %d  to the bit pool" % int(_shown_bits)


func _unhandled_input(event: InputEvent) -> void:
	if _confirm.visible:
		if event.is_action_pressed("pod_launch") or event.is_action_pressed("pod_recycle"):
			confirm_yes()
		elif event.is_action_pressed("ui_cancel"):
			confirm_no()
		else:
			return
	elif event.is_action_pressed("pod_recycle"):
		ask_recycle()
	elif event.is_action_pressed("pod_launch"):
		try_launch()
	elif event.is_action_pressed("pod_select_all"):
		sort.select_all(PodSort.POD)
		refresh()
	elif event.is_action_pressed("ui_cancel"):
		clear_selection()
	else:
		return
	get_viewport().set_input_as_handled()


## Moves the selected slots of `from` across (with nothing picked in the
## recycler, Back to pod brings everything back).
func move_selected(from: PodSlot.Place) -> void:
	var moving: Array[PodSlot] = sort.selected_in(from)
	if from == PodSort.RECYCLER and moving.is_empty():
		moving = sort.in_place(PodSort.RECYCLER)
	if moving.is_empty():
		say("Click items in the pod first" if from == PodSort.POD else "The recycler is empty")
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
		_play(&"kit_deny")
		return
	_open_confirm(
		"Recycle %d slot%s for %d bits?\nThis can't be undone."
		% [count, "" if count == 1 else "s", sort.recycle_value()]
	)


func try_launch() -> void:
	if not sort.can_launch():
		say("Remove %d more to launch" % sort.over_by())
		_play(&"kit_deny")
		return
	var count: int = sort.in_place(PodSort.RECYCLER).size()
	if count > 0:
		_launch_after_recycle = true
		_open_confirm(
			"Recycle %d slot%s for %d bits and launch?"
			% [count, "" if count == 1 else "s", sort.recycle_value()]
		)
		return
	_launch_now()


func confirm_yes() -> void:
	_confirm.visible = false
	sort.recycle()
	_play(&"pod_recycle")
	refresh()
	if _launch_after_recycle:
		_launch_after_recycle = false
		_launch_now()


func confirm_no() -> void:
	_confirm.visible = false
	_launch_after_recycle = false


func is_confirm_open() -> bool:
	return _confirm.visible


func say(text: String) -> void:
	_message.text = text
	_message_left = MESSAGE_SECONDS


func homecoming_text() -> String:
	return ($Homecoming as Label).text


func refund_text() -> String:
	return ($Refund as Label).text


func message_text() -> String:
	return _message.text


func pod_grid() -> PodGridView:
	return _pod_grid


func recycler_grid() -> PodGridView:
	return _rec_grid


func refresh() -> void:
	var pod: Array[PodSlot] = sort.in_place(PodSort.POD)
	var total: int = maxi(sort.def.pod_capacity, pod.size())
	var states: Array[int] = []
	for i: int in total:
		states.append(sort.state_at(i))
	_pod_grid.show_slots(pod, total, states, sort.selected, _faded(pod))
	var recycler: Array[PodSlot] = sort.in_place(PodSort.RECYCLER)
	var no_states: Array[int] = []
	var none: Dictionary[int, bool] = { }
	_rec_grid.show_slots(
		recycler,
		_rec_grid.columns * _rec_grid.rows,
		no_states,
		sort.selected,
		none,
	)
	_refresh_labels(pod.size(), recycler.size())


func _refresh_labels(in_pod: int, in_recycler: int) -> void:
	_count.text = "%d / %d slots" % [in_pod, sort.limit()]
	_count.add_theme_color_override("font_color", OVER_COLOR if sort.over_by() > 0 else OK_COLOR)
	_limits.text = "pod %d   stash free %d" % [sort.def.pod_capacity, sort.stash_free]
	_bits.text = "BITS %d  to the bit pool" % int(_shown_bits)
	_worth.text = "%d slots, %d bits" % [in_recycler, sort.recycle_value()] if in_recycler > 0 else "empty"
	_launch.disabled = not sort.can_launch()
	var picked_pod: int = sort.selected_in(PodSort.POD).size()
	var picked_rec: int = sort.selected_in(PodSort.RECYCLER).size()
	($PodPanel/RecycleSelected as Button).text = "Recycle selected (%d) >" % picked_pod if picked_pod > 0 else "Recycle selected >"
	($RecPanel/BackToPod as Button).text = "< Back to pod (%d)" % picked_rec if picked_rec > 0 else "< Back to pod (all)"
	for label: String in FILTERS:
		(_filters.get_node(label) as Button).button_pressed = FILTERS[label] == _filter


func _faded(pod: Array[PodSlot]) -> Dictionary[int, bool]:
	var faded: Dictionary[int, bool] = { }
	if _filter == "":
		return faded
	for found: PodSlot in pod:
		if ItemLook.category(sort.catalog.item(found.item_id)) != _filter:
			faded[found.uid] = true
	return faded


func _on_slot_clicked(uid: int, shift: bool) -> void:
	if shift:
		var refused: int = sort.send(uid)
		_moved(1, refused)
		return
	sort.toggle(uid)
	refresh()


func _on_dragged(uids: Array[int]) -> void:
	for uid: int in uids:
		sort.selected[uid] = true
	refresh()


func _moved(tried: int, refused: int) -> void:
	if refused > 0:
		say("Quest items can't be recycled")
		_play(&"kit_deny")
	if tried > refused:
		_play(&"pod_move")
	refresh()


func _on_hovered(index: int, place: PodSlot.Place) -> void:
	var grid: PodGridView = _pod_grid if place == PodSort.POD else _rec_grid
	var uid: int = grid.uid_at(index)
	if uid >= 0:
		_what.text = _describe(sort.slot(uid), index if place == PodSort.POD else -1)
	elif index >= 0 and place == PodSort.POD:
		_what.text = _state_text(sort.state_at(index))
	else:
		_what.text = ""


func _describe(found: PodSlot, index: int) -> String:
	var def: ItemDef = sort.catalog.item(found.item_id)
	var colour: String = Rarity.color(def.tier).to_html(false)
	var head: String = "[color=#%s]%s[/color] x%d  %s %s" % [
		colour,
		def.name,
		found.count,
		def.rarity,
		ItemLook.word(def),
	]
	# Gear's effects take the third line, so its worth goes up here.
	if def.kind == "gear" or def.kind == "mod":
		head += "  ·  recycles for %d, sells for %d" % [sort.value_of(found), def.recycle_bits]
	if index >= 0 and sort.state_at(index) != PodRules.SlotState.OK:
		head += "  " + _state_text(sort.state_at(index))
	head += "\n" + ItemText.flavour_line(def) + _effects(found)
	if sort.is_quest(found):
		return head + "\nStory item: hand it in at the mothership. It always goes home."
	if def.kind == "gear" or def.kind == "mod":
		return head
	return head + "\nRecycles for %d here. A shop at home pays %d." % [
		sort.value_of(found),
		def.recycle_bits * found.count,
	]


func _state_text(state: PodRules.SlotState) -> String:
	var red: String = OVER_COLOR.to_html(false)
	match state:
		PodRules.SlotState.STASH_FULL:
			return "[color=#%s]Stash full[/color]: the stash has room for %d more" % [
				red,
				sort.stash_free,
			]
		PodRules.SlotState.POD_FULL:
			return "[color=#%s]Pod full[/color]: the pod holds %d" % [red, sort.def.pod_capacity]
	return "Empty slot"


func _open_confirm(text: String) -> void:
	_confirm_text.text = text
	_confirm.visible = true


func _launch_now() -> void:
	var kept: int = sort.in_place(PodSort.POD).size()
	if not sort.launch(stash, pool):
		return
	_play(&"pod_launch")
	launched.emit(kept, sort.bits_recycled)


func _play(id: StringName) -> void:
	CueBus.play(id, cue_at)


func _effects(found: PodSlot) -> String:
	return GearText.hover_line(found, sort.catalog) + ModText.hover_line(found, sort.catalog)
