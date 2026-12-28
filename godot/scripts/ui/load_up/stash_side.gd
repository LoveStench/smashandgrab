class_name StashSide
extends Control
## The stash on the LAUNCH BAY (Drafts 67 and 70): how full it is, and all of it in
## view, best first. Click picks one, Ctrl or Shift adds more, a drag over empty
## cells picks a block, and a double-click puts a thing on. Drag a thing on to its
## box, or off a box to here. With something picked, the bar makes way for PUT ON
## and SELL. Parts you are still short of have a yellow corner.
## Rules: PodSort, ShopRules.

const BAR := Rect2(288, 70, 330, 12)
const BAR_TEXT := Rect2(622, 62, 74, 28)

var desk: LoadUp
var sort: PodSort

@onready var _grid: PodGridView = $Grid
@onready var _put_on: Button = $PutOn
@onready var _sell: Button = $Sell


func setup(owner_desk: LoadUp) -> void:
	desk = owner_desk
	_grid.catalog = desk.screen.catalog
	_grid.carries = true
	_grid.slot_clicked.connect(_on_clicked)
	_grid.slots_dragged.connect(_on_dragged)
	_grid.slot_opened.connect(desk.put_on_uid)
	_grid.cell_hovered.connect(_on_hovered)
	_grid.mouse_exited.connect(desk.point_at.bind(null))
	_grid.set_drag_forwarding(_lift, _can_take, _take)
	_put_on.pressed.connect(desk.put_on_picked)
	_sell.pressed.connect(desk.sell_picked)
	rebuild()


func grid() -> PodGridView:
	return _grid


func put_on_button() -> Button:
	return _put_on


func sell_button() -> Button:
	return _sell


## "27/60".
func head_text() -> String:
	var stash: Stash = desk.screen.profile.stash
	return "%d/%d" % [stash.used(), stash.capacity]


## A fresh sorter over the stash (after the stash changed). What was picked and
## is still there stays picked.
func rebuild() -> void:
	var was: Dictionary[int, bool] = { }
	if sort != null:
		was = sort.selected
	var screen: MothershipScreen = desk.screen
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


func refresh() -> void:
	var stash: Stash = desk.screen.profile.stash
	var shown: Array[PodSlot] = sort.in_place(PodSort.POD)
	var none: Array[int] = []
	var bright: Dictionary[int, bool] = { }
	_grid.tracked = desk.screen.deeds.tracked().short_of(stash)
	_grid.show_slots(shown, maxi(stash.capacity, shown.size()), none, sort.selected, bright)
	_refresh_buttons()
	queue_redraw()


func _refresh_buttons() -> void:
	var chosen: Array[PodSlot] = picked()
	var worth: int = 0
	for thing: PodSlot in chosen:
		worth += sort.value_of(thing)
	var story: bool = chosen.size() == 1 and sort.is_quest(chosen[0])
	_put_on.visible = chosen.size() == 1 and desk.place_for(chosen[0].item_id) != null
	_sell.visible = not chosen.is_empty() and not story
	_sell.text = "SELL +%s" % MothershipScreen.group(worth) if worth > 0 else "THROW OUT"


func _draw() -> void:
	if desk == null or _sell.visible or _put_on.visible:
		return
	var stash: Stash = desk.screen.profile.stash
	var over: bool = not desk.screen.stash_warning().is_empty()
	var fill: Color = UiStyle.DANGER if over else UiStyle.PAPER
	Ink.bar(self, BAR, float(stash.used()) / stash.capacity, fill)
	Ink.say(self, head_text(), BAR_TEXT, &"LargeText", UiStyle.PAPER, Ink.RIGHT)


func picked() -> Array[PodSlot]:
	return sort.selected_in(PodSort.POD)


func clear_pick() -> void:
	sort.clear_selection()


func _on_clicked(uid: int, more: bool) -> void:
	var was: bool = sort.selected.has(uid)
	var alone: bool = picked().size() == 1
	if more and sort.is_quest(sort.slot(uid)):
		desk.say("That one is for a quest")
		desk.screen.play(&"shop_refuse")
		return
	if not more:
		sort.clear_selection()
	if more or not was or not alone:
		sort.toggle(uid)
	desk.screen.play(&"pod_move")
	desk.refresh()


func _on_dragged(uids: Array[int]) -> void:
	for uid: int in uids:
		if not sort.is_quest(sort.slot(uid)):
			sort.selected[uid] = true
	desk.refresh()


func _on_hovered(index: int) -> void:
	var uid: int = _grid.uid_at(index)
	desk.point_at(sort.slot(uid) if uid >= 0 else null)


func _lift(at: Vector2) -> Variant:
	var uid: int = _grid.uid_at(_grid.cell_at(at))
	if uid < 0:
		return null
	var thing: PodSlot = sort.slot(uid)
	_grid.set_drag_preview(LoadoutCell.ghost(desk.screen.catalog.item(thing.item_id)))
	return { "thing": thing }


func _can_take(_at: Vector2, data: Variant) -> bool:
	return desk.kit.can_drop(null, data)


func _take(_at: Vector2, data: Variant) -> void:
	desk.kit.drop(null, data)
