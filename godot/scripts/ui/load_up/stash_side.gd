class_name StashSide
extends Control
## The stash on the LAUNCH BAY (Draft 67): all 60 slots in view, best first. Click picks
## one, Ctrl or Shift adds more, a drag over empty cells picks a block, and a
## double-click puts a thing on. Drag a thing on to its box, or off a box to
## here. This is the only place that sells. Parts of what you track have a
## yellow corner. Rules: PodSort, PartNeeds, ShopRules.

## The right edge of the stash, which the button keeps to as its sum grows.
const RIGHT := 948.0

var desk: LoadUp
var sort: PodSort

@onready var _head: Label = $Head
@onready var _grid: PodGridView = $Plate/Grid
@onready var _empty: Label = $Empty
@onready var _spares: Button = $Spares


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
	_spares.pressed.connect(desk.ask_spares)
	rebuild()


func grid() -> PodGridView:
	return _grid


func spares_button() -> Button:
	return _spares


func head_text() -> String:
	return _head.text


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
	var tracked: Tracking = desk.screen.deeds.tracked()
	_grid.tracked = tracked.parts if tracked != null else { }
	_grid.show_slots(shown, maxi(stash.capacity, shown.size()), none, sort.selected, bright)
	_head.text = "STASH %d/%d" % [shown.size(), stash.capacity]
	var over: bool = not desk.screen.stash_warning().is_empty()
	_head.add_theme_color_override("font_color", UiStyle.WARN_TEXT if over else UiStyle.PAPER)
	_empty.visible = shown.is_empty()
	var worth: int = desk.screen.deeds.spares_worth()
	_spares.visible = worth > 0
	_spares.text = "SELL SPARES +%s" % MothershipScreen.group(worth)
	_spares.size.x = _spares.get_minimum_size().x
	_spares.position.x = RIGHT - _spares.size.x


func picked() -> Array[PodSlot]:
	return sort.selected_in(PodSort.POD)


func clear_pick() -> void:
	sort.clear_selection()


func _on_clicked(uid: int, more: bool) -> void:
	var was: bool = sort.selected.has(uid)
	var alone: bool = picked().size() == 1
	if more and sort.is_quest(sort.slot(uid)):
		desk.say("Story items are not for sale while their quest is open.")
		desk.screen.play(&"shop_refuse")
		return
	if not more:
		sort.clear_selection()
	if more or not was or not alone:
		sort.toggle(uid)
	desk.screen.play(&"pod_move")
	desk.quiet()
	desk.refresh()


func _on_dragged(uids: Array[int]) -> void:
	for uid: int in uids:
		if not sort.is_quest(sort.slot(uid)):
			sort.selected[uid] = true
	desk.quiet()
	desk.refresh()


func _on_hovered(index: int) -> void:
	var uid: int = _grid.uid_at(index)
	desk.point_at(sort.slot(uid) if uid >= 0 else null)


func _lift(at: Vector2) -> Variant:
	var uid: int = _grid.uid_at(_grid.cell_at(at))
	if uid < 0:
		return null
	var thing: PodSlot = sort.slot(uid)
	var ghost := TextureRect.new()
	ghost.texture = GunLooks.picture(desk.screen.catalog.item(thing.item_id))
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ghost.size = Vector2.ONE * LoadoutCell.PREVIEW
	ghost.position = -ghost.size * 0.5
	var holder := Control.new()
	holder.add_child(ghost)
	_grid.set_drag_preview(holder)
	return { "thing": thing }


func _can_take(_at: Vector2, data: Variant) -> bool:
	return desk.kit.can_drop(null, data)


func _take(_at: Vector2, data: Variant) -> void:
	desk.kit.drop(null, data)
