class_name PodScreen
extends Control
## The pod screen after extraction (DESIGN §9, Stage 3b plan; look:
## docs/ui-style.md): the take-home grid with its red slots
## past the limit, the recycler, RECYCLE with a confirm, and LAUNCH once what
## is left fits. Click picks several slots, the move buttons send them across,
## Shift+click sends one, a drag picks a group. Quest items never leave the
## pod. Rules live in PodSort; this shows them, plays the cues and reports
## the launch.

signal launched(kept_slots: int, recycled_bits: int)

const MESSAGE_SECONDS := 2.2
const BITS_COUNT_SECONDS := 0.6
const HELP := "Point at an item to see what it is and what it is worth."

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
## What parts are for (set by Main); null shows nothing about it.
var needs: PartNeeds
## What the player tracks (set by Main): its parts have a yellow corner.
var tracked: Tracking

@onready var _count: Label = $Count
@onready var _over: Label = $Over
@onready var _limits: Label = $Limits
@onready var _bits: Label = $Bits
@onready var _pod_grid: PodGridView = $PodPanel/Grid
@onready var _rec_grid: PodGridView = $RecPanel/Grid
@onready var _filters: KindFilter = $PodPanel/Filters
@onready var _head: Label = $PodPanel/Header
@onready var _send: Button = $PodPanel/RecycleSelected
@onready var _clear: Button = $PodPanel/Clear
@onready var _worth: Label = $RecPanel/Worth
@onready var _receipt: Receipt = $Receipt
@onready var _recycle: ActionButton = $RecPanel/Recycle
@onready var _ticket: ItemTicket = $Ticket
@onready var _message: Label = $Message
@onready var _launch: ActionButton = $Launch
@onready var _confirm: ConfirmBox = $Confirm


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
	sort.join_to(stash)
	_shown_bits = sort.bits_home()


func _ready() -> void:
	($Homecoming as Label).text = homecoming_line
	($Refund as Label).text = refund_line
	_pod_grid.catalog = sort.catalog
	_rec_grid.catalog = sort.catalog
	if tracked != null:
		_pod_grid.tracked = tracked.parts
		_rec_grid.tracked = tracked.parts
	_pod_grid.slot_clicked.connect(_on_slot_clicked)
	_rec_grid.slot_clicked.connect(_on_slot_clicked)
	_pod_grid.slots_dragged.connect(_on_dragged)
	_rec_grid.slots_dragged.connect(_on_dragged)
	_pod_grid.cell_hovered.connect(_on_hovered.bind(PodSort.POD))
	_rec_grid.cell_hovered.connect(_on_hovered.bind(PodSort.RECYCLER))
	_connect_buttons()
	_confirm.visible = false
	_ticket.show_words(HELP)
	refresh()


func _connect_buttons() -> void:
	_send.pressed.connect(move_selected.bind(PodSort.POD))
	_clear.pressed.connect(clear_selection)
	$RecPanel/BackToPod.pressed.connect(move_selected.bind(PodSort.RECYCLER))
	_recycle.pressed.connect(ask_recycle)
	_launch.pressed.connect(try_launch)
	_confirm.confirmed.connect(confirm_yes)
	_confirm.refused.connect(confirm_no)
	_filters.picked.connect(set_filter)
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
		_bits.text = MothershipScreen.group(int(_shown_bits))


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
	_confirm.ask(
		"RECYCLE?",
		"Recycle %d slot%s for %d bits?\nThis can't be undone."
		% [count, "" if count == 1 else "s", sort.recycle_value()],
	)


func try_launch() -> void:
	if not sort.can_launch():
		say("Remove %d more to launch" % sort.over_by())
		_play(&"kit_deny")
		return
	var count: int = sort.in_place(PodSort.RECYCLER).size()
	if count > 0:
		_launch_after_recycle = true
		_confirm.ask(
			"RECYCLE AND LAUNCH?",
			"Recycle %d slot%s for %d bits and launch?"
			% [count, "" if count == 1 else "s", sort.recycle_value()],
		)
		return
	_launch_now()


func confirm_yes() -> void:
	_confirm.visible = false
	var sold: Array[PackedStringArray] = SaleLines.rows(sort)
	var total: String = SaleLines.total(sort)
	sort.recycle()
	_play(&"pod_recycle")
	refresh()
	_receipt.print_sum(sold, total, "Paid. " + SaleLines.FOOT)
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
	var over: int = sort.over_by()
	_count.text = "%d/%d" % [in_pod, sort.limit()]
	_count.add_theme_color_override("font_color", UiStyle.WARN_TEXT if over > 0 else UiStyle.PAPER)
	_over.text = "%d TOO MANY" % over if over > 0 else "IT ALL FITS"
	_over.add_theme_color_override("font_color", UiStyle.WARN_TEXT if over > 0 else UiStyle.PAPER)
	_limits.text = "Pod %d.  Stash %d free." % [sort.def.pod_capacity, sort.stash_free]
	if sort.stash_free == 0:
		_limits.text = "Your stash is full, %d/%d." % [stash.used(), stash.capacity]
	var joining: int = sort.in_place(PodSort.POD).filter(sort.joins).size()
	if joining > 0:
		_limits.text += "  %d join stacks." % joining
	_bits.text = MothershipScreen.group(int(_shown_bits))
	_worth.text = "%d in" % in_recycler if in_recycler > 0 else "empty"
	_receipt.show_sum(SaleLines.rows(sort), SaleLines.total(sort), SaleLines.FOOT)
	var named: String = KindFilter.name_of(_filter).to_upper()
	_head.text = named if not named.is_empty() else "TAKE HOME"
	_filters.show_kind(_filter)
	_refresh_buttons(in_recycler, over)


## Only the button that does the next useful thing is yellow: RECYCLE while
## there is something in the recycler, LAUNCH otherwise.
func _refresh_buttons(in_recycler: int, over: int) -> void:
	if in_recycler > 0:
		_recycle.unblock()
	else:
		_recycle.block("Nothing in it")
	if over > 0:
		_launch.block("Recycle %d more" % over)
	else:
		_launch.unblock()
		if in_recycler > 0:
			_launch.theme_type_variation = &""
	var picked_pod: int = sort.selected_in(PodSort.POD).size()
	_send.visible = picked_pod > 0
	_send.text = "SEND %d >" % picked_pod
	_clear.visible = not sort.selected.is_empty()
	# They stand where the key hints are.
	($Hint as Label).visible = not _clear.visible
	var picked_rec: int = sort.selected_in(PodSort.RECYCLER).size()
	($RecPanel/BackToPod as Button).text = "BACK TO POD (%d)" % picked_rec if picked_rec > 0 else "BACK TO POD"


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
	if uid < 0:
		var empty_slot: bool = index >= 0 and place == PodSort.POD
		_ticket.show_words(_state_text(sort.state_at(index)) if empty_slot else HELP)
		return
	var found: PodSlot = sort.slot(uid)
	var note: String = ""
	if place == PodSort.POD and sort.state_at(index) != PodRules.SlotState.OK:
		note = _state_text(sort.state_at(index))
	var worth: int = sort.value_of(found)
	if sort.is_quest(found):
		worth = -1
		note = "Hand it in at the mothership. It always goes home."
	else:
		note = _notes(found, note)
	_ticket.show_item(found, sort.catalog, worth, note)


## What a thing is worth at home: where it goes, what needs it, what it sells for.
func _notes(found: PodSlot, state: String) -> String:
	var lines := PackedStringArray([state])
	if sort.joins(found):
		lines.append("Joins a stack at home.")
	if needs != null:
		lines.append(needs.quest_line(found.item_id))
		lines.append(needs.line(found.item_id, 1))
	var held: int = stash.count_of(found.item_id)
	if held > 0:
		lines.append("%d at home." % held)
	lines.append(
		"Sells for %d at home." % (sort.catalog.item(found.item_id).recycle_bits * found.count)
	)
	return " ".join(
		Array(lines).filter(
			func(line: String) -> bool:
				return not line.is_empty(),
		)
	)


func _state_text(state: PodRules.SlotState) -> String:
	match state:
		PodRules.SlotState.STASH_FULL:
			return "Stash full: the stash has room for %d more." % sort.stash_free
		PodRules.SlotState.POD_FULL:
			return "Pod full: the pod holds %d." % sort.def.pod_capacity
	return "Empty slot"


func _launch_now() -> void:
	var kept: int = sort.in_place(PodSort.POD).size()
	if not sort.launch(stash, pool):
		return
	_play(&"pod_launch")
	launched.emit(kept, sort.bits_recycled)


func _play(id: StringName) -> void:
	CueBus.play(id, cue_at)
