class_name ShipHub
extends Control
## The MOTHERSHIP, where you always start (Draft 69; docs/plans/mothership-hub.html):
## the ship from the side, with a room for each of the crew and the LAUNCH BAY as
## its nose. Under it, the receipt of the run that just ended, up to four things
## that can be finished now, each with its button, what you track, and the quick
## way back out. Rules: RunReport, HomeTodo, LastKit.

const COLOURS := {
	HomeTodo.Kind.SEE: UiStyle.QUEST,
	HomeTodo.Kind.TAKE: UiStyle.QUEST,
	HomeTodo.Kind.TAKEN: UiStyle.QUEST,
	HomeTodo.Kind.HAND_IN: UiStyle.QUEST,
	HomeTodo.Kind.CRAFT: UiStyle.BRAND,
	HomeTodo.Kind.PUT_ON: UiStyle.BRAND,
	HomeTodo.Kind.BUY: UiStyle.BRAND,
	HomeTodo.Kind.SELL: UiStyle.MUTE,
}
const ROW_TALL := 52.0
const STEP := 56.0
const NOTHING := "Nothing else is ready."
## Where each room is, in the order of MothershipScreen.rooms().
const ROOMS: Array[Rect2] = [
	Rect2(30, 64, 212, 92),
	Rect2(250, 64, 212, 92),
	Rect2(470, 64, 212, 92),
	Rect2(30, 164, 322, 92),
	Rect2(360, 164, 322, 92),
]
## Where the list starts beside a receipt, and without one.
const LIST_X: Array[float] = [274.0, 12.0]
const LIST_END := 648.0

var screen: MothershipScreen
var report: RunReport
var todo: HomeTodo
var _printed: bool = false
var _rooms: Dictionary[String, ShipRoom] = { }

@onready var _slip: Receipt = $Slip
@onready var _head: Label = $Head
@onready var _list: Control = $List
@onready var _news: Label = $News
@onready var _tracking: TrackingBox = $Tracking
@onready var _nose: LaunchNose = $LaunchBay
@onready var _freebie: ActionButton = $Freebie
@onready var _again: ActionButton = $Again
@onready var _sale: SaleBox = $Sale


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	report = screen.report
	_add_rooms()
	_nose.pressed.connect(screen.show_place.bind(MothershipScreen.Place.LOAD_UP))
	_freebie.pressed.connect(go_freebie)
	_again.pressed.connect(go_again)
	_sale.confirmed.connect(_sell)
	_sale.refused.connect(_close_sale)
	todo = HomeTodo.new(
		screen.profile,
		screen.catalog,
		screen.progression,
		screen.content.quests,
		screen.shop_def,
	)
	todo.died = report != null and not report.extracted
	var left: float = LIST_X[0 if report != null else 1]
	for part: Control in [_head, _list, _news]:
		part.position.x = left
	_list.size.x = LIST_END - left


func _add_rooms() -> void:
	var ids: PackedStringArray = screen.rooms()
	for k: int in ids.size():
		var made := ShipRoom.new()
		made.setup(GameData.npc(ids[k]), ids[k], k + 1, ROOMS[k])
		made.pressed.connect(screen.open_room.bind(ids[k]))
		$Rooms.add_child(made)
		_rooms[ids[k]] = made


func room(id: String) -> ShipRoom:
	return _rooms.get(id)


func launch_bay_button() -> LaunchNose:
	return _nose


func is_modal_open() -> bool:
	return _sale.visible


func rows() -> Array[HomeTodo.Row]:
	return todo.rows()


## The button of row `index` (tests).
func row_button(index: int) -> Button:
	return _list.get_child(index).get_node("Do") as Button


func receipt() -> Receipt:
	return _slip


func again_button() -> ActionButton:
	return _again


func freebie_button() -> ActionButton:
	return _freebie


func refresh() -> void:
	_refresh_rooms()
	_refresh_receipt()
	ScreenParts.clear(_list)
	var found: Array[HomeTodo.Row] = todo.rows()
	for k: int in found.size():
		_add_row(found[k], k)
	_news.visible = found.size() < 2
	_news.text = NOTHING
	_news.position.y = _list.position.y + STEP * found.size() + 4.0
	_tracking.show_tracked(screen.deeds.tracked(), screen.profile, screen.catalog)
	_refresh_ways_out()


func _refresh_rooms() -> void:
	var news: CrewNews = screen.deeds.crew_news()
	var is_new: bool = screen.profile.runs == 0
	for id: String in _rooms:
		var first_stop: bool = is_new and id == CrewNews.GIDEON and news.has_offer(id)
		_rooms[id].show_news(news, id, screen.crew().has_epic(id), first_stop)


func _refresh_receipt() -> void:
	_slip.visible = report != null
	if report == null or _printed:
		return
	_printed = true
	_slip.big = report.head()
	_slip.print_sum(report.rows(), report.total_text(), report.foot())


func _add_row(row: HomeTodo.Row, index: int) -> void:
	var plate := Panel.new()
	plate.add_theme_stylebox_override("panel", ScreenParts.strip_box(COLOURS[row.kind]))
	plate.position = Vector2(0, STEP * index)
	plate.size = Vector2(_list.size.x, ROW_TALL)
	_list.add_child(plate)
	var made: Button = ScreenParts.button(plate, row.button, act.bind(row))
	made.name = "Do"
	made.size = Vector2(maxf(made.get_combined_minimum_size().x, 92.0), 34)
	made.position = Vector2(plate.size.x - made.size.x - 8.0, 7)
	made.disabled = row.kind == HomeTodo.Kind.TAKEN
	var title: Label = ScreenParts.styled(plate, row.title.to_upper(), &"TitleS")
	title.position = Vector2(14, 7)
	var why: Label = ScreenParts.label(plate, row.why, UiStyle.MUTE)
	why.position = Vector2(14, 27)
	for words: Label in [title, why]:
		# Clipped first: until then a label can't be made shorter than its words.
		words.clip_text = true
		words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.size.x = made.position.x - 14.0 - UiStyle.GAP_M


## Does what a row offers.
func act(row: HomeTodo.Row) -> void:
	var deeds: ShipDeeds = screen.deeds
	match row.kind:
		HomeTodo.Kind.SEE:
			screen.open_room(row.npc)
			return
		HomeTodo.Kind.HAND_IN:
			if deeds.hand_in(row.npc):
				todo.handed_to = row.npc
				todo.taken = ""
		HomeTodo.Kind.TAKE:
			if deeds.take_work(row.npc):
				todo.taken = row.id
		HomeTodo.Kind.CRAFT:
			if deeds.craft(row.id):
				todo.made = row.id
		HomeTodo.Kind.PUT_ON:
			_put_on(row.id)
		HomeTodo.Kind.BUY:
			deeds.buy_upgrade(row.npc)
		HomeTodo.Kind.SELL:
			ask_spares()
			return
	refresh()


func _put_on(item_id: String) -> void:
	for thing: PodSlot in screen.profile.stash.slots:
		if thing.item_id == item_id:
			screen.load_up().kit.put_on_uid(thing.uid)
			todo.made = ""
			return


func ask_spares() -> void:
	screen.play(&"ui_select")
	var worth: String = "+%s" % MothershipScreen.group(screen.deeds.spares_worth())
	_sale.ask(screen.deeds.spare_rows(), worth)


func sale() -> SaleBox:
	return _sale


func _close_sale() -> void:
	screen.play(&"ui_select")
	_sale.hide()


func _sell() -> void:
	_sale.hide()
	screen.deeds.sell_spares()
	refresh()

# --- The ways out ---


## Lost your gun and have not put another on: the freebie, or the last kit again.
func _is_bare() -> bool:
	return todo.died and screen.profile.guns[0] == null


## SAME AGAIN shows once there is a last time.
func _refresh_ways_out() -> void:
	var warning: String = screen.stash_warning()
	for way: ActionButton in [_freebie, _again]:
		way.warns = not warning.is_empty()
	_freebie.visible = _is_bare()
	_freebie.note = "it costs nothing" if warning.is_empty() else warning
	_again.visible = report != null or screen.profile.last_hulk != 0
	if _is_bare():
		_refresh_rebuild(warning)
		return
	_again.text = "SAME AGAIN"
	var why: String = screen.why_not_launch()
	if not why.is_empty():
		_again.block(why)
		return
	_again.unblock()
	if not warning.is_empty():
		_again.note = warning
		return
	var pays: String = "no supplies"
	if screen.loadout.freebie:
		pays = "the free kit"
	elif screen.loadout.cost() > 0:
		pays = "%s bits of supplies" % MothershipScreen.group(screen.loadout.cost())
	var to: String = "that hulk has left" if screen.hulk_left() else screen.hulk().name
	_again.note = "%s, %s" % [to, pays]


func _refresh_rebuild(warning: String) -> void:
	var kit: LastKit = screen.profile.last_kit
	_again.text = "REBUILD AND GO"
	if kit == null or not kit.has_gun(screen.profile):
		_again.block("no gun in the stash")
		return
	_again.unblock()
	if not warning.is_empty():
		_again.note = warning
		return
	var short: int = kit.missing(screen.profile).size()
	_again.note = "everything is in the stash"
	if short > 0:
		_again.note = "%d piece%s no spare" % [short, " has" if short == 1 else "s have"]


func go_freebie() -> void:
	screen.loadout.set_freebie(true)
	screen.enter_cannon()


func go_again() -> void:
	if _again.disabled:
		screen.play(&"kit_deny")
		return
	if _is_bare():
		screen.load_up().kit.rebuild_last()
	screen.enter_cannon()


func step_back() -> bool:
	if not _sale.visible:
		return false
	_close_sale()
	return true


## Enter: the launch bay, whatever happened last.
func confirm() -> void:
	if _sale.visible:
		_sell()
	else:
		_nose.pressed.emit()
