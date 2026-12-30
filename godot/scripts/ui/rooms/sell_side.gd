class_name SellSide
extends Control
## The SELL tab of the shop (Draft 70): the whole stash, best first. Each click
## picks a thing or puts it back, a drag picks a block, and the yellow button says
## what it all brings. A story item stays while its bounty is open.
## Rules: PodSort, ShopRules.

const GRID := Vector2(52, 108)
const COLUMNS := 12
const ROWS := 5
const APART := 12
const SELL := Rect2(712, 474, 232, 48)

var room: ShopRoom
var sort: PodSort
var _grid := PodGridView.new()
var _sell: Button


func setup(owner_room: ShopRoom) -> void:
	room = owner_room
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.catalog = room.screen.catalog
	_grid.columns = COLUMNS
	_grid.rows = ROWS
	_grid.gap = APART
	_grid.position = GRID
	_grid.size = Vector2(COLUMNS, ROWS) * (PodGridView.CELL + APART)
	_grid.slot_clicked.connect(_on_clicked)
	_grid.slots_dragged.connect(_on_dragged)
	_grid.cell_hovered.connect(_on_hovered)
	_grid.mouse_exited.connect(_on_hovered.bind(-1))
	add_child(_grid)
	_sell = ScreenParts.button(self, "SELL", sell, &"PrimaryButton")
	_sell.position = SELL.position
	_sell.size = SELL.size


func grid() -> PodGridView:
	return _grid


func sell_button() -> Button:
	return _sell


## The stash laid out again. What was picked and is still there stays picked.
func refresh() -> void:
	var was: Dictionary[int, bool] = { }
	if sort != null:
		was = sort.selected
	var screen: MothershipScreen = room.screen
	sort = PodSort.of_stash(
		screen.profile.stash,
		screen.catalog,
		screen.pod_def,
		screen.shop_def.sell_rate,
	)
	sort.freed = QuestRules.freed_items(screen.profile, screen.content.quests)
	for uid: int in was:
		if sort.slot(uid) != null:
			sort.selected[uid] = true
	_grid.tracked = screen.deeds.tracked().short_of(screen.profile.stash)
	_show()


func _show() -> void:
	var shown: Array[PodSlot] = sort.in_place(PodSort.POD)
	var none: Array[int] = []
	var bright: Dictionary[int, bool] = { }
	var cells: int = maxi(room.screen.profile.stash.capacity, shown.size())
	_grid.show_slots(shown, cells, none, sort.selected, bright)
	var worth: int = 0
	for thing: PodSlot in picked():
		worth += sort.value_of(thing)
	_sell.disabled = picked().is_empty()
	_sell.text = "SELL"
	if not picked().is_empty():
		_sell.text = "SELL +%s" % MothershipScreen.group(worth) if worth > 0 else "THROW OUT"


func picked() -> Array[PodSlot]:
	return sort.selected_in(PodSort.POD)


## The same as a click on it.
func pick(uid: int) -> void:
	_on_clicked(uid, false)


func clear_pick() -> void:
	sort.clear_selection()
	_show()


func sell() -> void:
	room.screen.deeds.sell_picked(sort)


func _on_clicked(uid: int, _more: bool) -> void:
	if sort.is_quest(sort.slot(uid)):
		room.screen.say("That one is for a bounty")
		room.screen.play(&"shop_refuse")
		return
	sort.toggle(uid)
	room.screen.play(&"pod_move")
	_show()


func _on_dragged(uids: Array[int]) -> void:
	for uid: int in uids:
		if not sort.is_quest(sort.slot(uid)):
			sort.selected[uid] = true
	_show()


func _on_hovered(index: int) -> void:
	var uid: int = _grid.uid_at(index)
	room.show_card(sort.slot(uid) if uid >= 0 else null)
