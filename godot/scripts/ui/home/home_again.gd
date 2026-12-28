class_name HomeAgain
extends Control
## The first thing after a run (Draft 67): HOME AGAIN, or WRITTEN OFF after a
## death. Left, the receipt of the run. Right, up to four things that can be
## finished now, each with its button; doing one brings the next. At the foot,
## the way back out. Rules: RunReport, HomeTodo, LastKit.

const COLOURS := {
	HomeTodo.Kind.TAKE: UiStyle.QUEST,
	HomeTodo.Kind.TAKEN: UiStyle.QUEST,
	HomeTodo.Kind.HAND_IN: UiStyle.QUEST,
	HomeTodo.Kind.CRAFT: UiStyle.BRAND,
	HomeTodo.Kind.PUT_ON: UiStyle.BRAND,
	HomeTodo.Kind.BUY: UiStyle.BRAND,
	HomeTodo.Kind.SELL: UiStyle.MUTE,
}
const ROW := Vector2(598, 80)
const STEP := 88.0
const NOTHING := "All done. Nothing left to collect."

var screen: MothershipScreen
var report: RunReport
var todo: HomeTodo
var _printed: bool = false

@onready var _slip: Receipt = $Slip
@onready var _list: Control = $List
@onready var _news: Label = $News
@onready var _load_up: Button = $LoadUp
@onready var _freebie: ActionButton = $Freebie
@onready var _again: ActionButton = $Again
@onready var _sale: SaleBox = $Sale


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	report = screen.report
	_load_up.pressed.connect(screen.show_place.bind(MothershipScreen.Place.LOAD_UP))
	_freebie.pressed.connect(go_freebie)
	_again.pressed.connect(go_again)
	_sale.confirmed.connect(_sell)
	_sale.refused.connect(_close_sale)
	if report == null:
		return
	todo = HomeTodo.new(
		screen.profile,
		screen.catalog,
		screen.progression,
		screen.content.quests,
		screen.shop_def,
	)
	todo.died = not report.extracted
	if todo.died:
		_place_death_buttons()


## Three ways out after a death: look, go free, or put the kit back on.
func _place_death_buttons() -> void:
	_load_up.size.x = 150
	_freebie.position.x = 500
	_freebie.size.x = 170
	_again.position.x = 682
	_again.size.x = 254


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
	if report == null:
		return
	_slip.big = report.head()
	if not _printed:
		_printed = true
		_slip.print_sum(report.rows(), report.total_text(), report.foot())
	ScreenParts.clear(_list)
	var found: Array[HomeTodo.Row] = todo.rows()
	for k: int in found.size():
		_add_row(found[k], k)
	_news.visible = found.is_empty()
	_news.text = NOTHING
	_refresh_ways_out()


func _add_row(row: HomeTodo.Row, index: int) -> void:
	var plate := Panel.new()
	var box: StyleBoxFlat = ScreenParts.strip_box(COLOURS[row.kind])
	box.border_width_left = 6
	plate.add_theme_stylebox_override("panel", box)
	plate.position = Vector2(0, STEP * index)
	plate.size = ROW
	_list.add_child(plate)
	var title: Label = ScreenParts.styled(plate, row.title.to_upper(), &"TitleS")
	title.position = Vector2(20, 16)
	title.size.x = 420
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var why: Label = ScreenParts.label(plate, row.why, UiStyle.MUTE)
	why.position = Vector2(20, 42)
	why.size.x = 420
	why.clip_text = true
	why.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var made: Button = ScreenParts.button(plate, row.button, act.bind(row))
	made.name = "Do"
	made.position = Vector2(448, 21)
	made.size = Vector2(136, 38)
	made.disabled = row.kind == HomeTodo.Kind.TAKEN


## Does what a row offers.
func act(row: HomeTodo.Row) -> void:
	var deeds: ShipDeeds = screen.deeds
	match row.kind:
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


func _refresh_ways_out() -> void:
	_freebie.visible = todo.died
	if todo.died:
		_refresh_rebuild()
		return
	var hulk: HulkDef = screen.hulk() if not screen.hulk_left() else null
	_again.text = "SAME AGAIN" if hulk != null else "PICK A HULK"
	_again.note = "that one has left"
	if hulk != null:
		var cost: int = screen.loadout.cost()
		var pays: String = "%s bits of supplies" % MothershipScreen.group(cost)
		if screen.loadout.freebie:
			pays = "the free kit"
		elif cost == 0:
			pays = "no supplies"
		_again.note = "%s, %s" % [hulk.name, pays]


## REBUILD AND GO is the bright one while there is a gun to rebuild round.
func _refresh_rebuild() -> void:
	var kit: LastKit = screen.profile.last_kit
	var armed: bool = kit != null and kit.has_gun(screen.profile)
	_freebie.note = "it costs nothing"
	_again.text = "REBUILD AND GO"
	if not armed:
		_again.block("no gun in the stash")
		return
	_again.unblock()
	var short: int = kit.missing(screen.profile).size()
	_again.note = "everything is in the stash"
	if short > 0:
		_again.note = "%d piece%s no spare" % [short, " has" if short == 1 else "s have"]


func go_freebie() -> void:
	screen.loadout.set_freebie(true)
	_go()


func go_again() -> void:
	if _again.disabled:
		screen.play(&"kit_deny")
		return
	if todo.died:
		screen.load_up().kit.rebuild_last()
	_go()


## Straight to the cannon, or to WHERE TO if the hulk left meanwhile.
func _go() -> void:
	if screen.hulk_left():
		screen.show_place(MothershipScreen.Place.LOAD_UP)
		screen.load_up().say("That hulk has left. Pick where to go.")
		return
	screen.enter_cannon()


func step_back() -> bool:
	if not _sale.visible:
		return false
	_close_sale()
	return true


## Enter: the bright button.
func confirm() -> void:
	if _sale.visible:
		_sell()
	elif todo.died and _again.disabled:
		go_freebie()
	else:
		go_again()
