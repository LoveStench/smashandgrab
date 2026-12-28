class_name LoadoutTab
extends Control
## The LOADOUT tab (Draft 58): your character with a box over each part, your
## two guns with their mods, and what fits whichever box is picked. Click a box
## then a row, or drag; both swap with the stash and autosave. Along the bottom,
## the quartermaster's stims and grenades (paid at launch) and LAUNCH, which goes
## to the LAUNCH tab. LAST KIT puts on what you last launched with. The freebie kit takes none of your things. Rules:
## Loadout, Quartermaster, LoadoutEdit.

const SUPPLIES: Array[Quartermaster.Supply] = [
	Quartermaster.Supply.STIM,
	Quartermaster.Supply.GRENADE,
]
const MESSAGE_SECONDS := 2.8
const NO_ROW := -1
const RISK := "Everything here is lost on death"
const FREE := "Free, and nothing can be added. Extract and the guns are yours"

var screen: MothershipScreen
## The place picked, or null; and what could go there instead.
var selected: LoadoutPlace
var choices: Array[PodSlot] = []
## The row the keys are on, or NO_ROW until one is pressed (with something on,
## they start there).
var focus_row: int = NO_ROW
var _message_left: float = 0.0

@onready var _your_gear: Button = $Kit/YourGear
@onready var _freebie: Button = $Kit/Freebie
@onready var _last_kit: Button = $LastKit
@onready var _message: Label = $Message
@onready var body: BodyPanel = $Body
@onready var guns: Array[GunPanel] = [$First, $Second]
@onready var fits: FitPanel = $Fits
@onready var _rows: Array[Control] = [$Supplies/Stims, $Supplies/Grenades]
@onready var _total: Label = $Supplies/Cost
@onready var _refund: Label = $Supplies/Refund


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	_your_gear.pressed.connect(set_freebie.bind(false))
	_freebie.pressed.connect(set_freebie.bind(true))
	_last_kit.pressed.connect(rebuild_last)
	$Launch.pressed.connect(screen.show_tab.bind(MothershipScreen.Tab.LAUNCH))
	for k: int in SUPPLIES.size():
		_rows[k].get_node("Minus").pressed.connect(sell.bind(SUPPLIES[k]))
		_rows[k].get_node("Plus").pressed.connect(buy.bind(SUPPLIES[k]))
		var icon: String = ["stim", "grenade"][k]
		(_rows[k].get_node("Icon") as TextureRect).texture = GunLooks.picture(
			screen.catalog.item(icon)
		)
	body.setup(self)
	for k: int in guns.size():
		guns[k].setup(self, k)
	fits.setup(self)
	for button: Node in find_children("*", "Button", true, false):
		(button as Button).focus_mode = Control.FOCUS_NONE


func _process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_rest_message()


## Nothing here covers the screen, so the tab keys always work.
func is_modal_open() -> bool:
	return false


## Listens to one of the boxes.
func watch(cell: LoadoutCell) -> void:
	cell.pressed.connect(
		func() -> void:
			pick(cell.place),
	)
	cell.mouse_entered.connect(
		func() -> void:
			describe(cell.place),
	)
	cell.mouse_exited.connect(_rest_message)


func is_selected(place: LoadoutPlace) -> bool:
	return selected != null and selected.same_as(place)


func why_shut(place: LoadoutPlace) -> String:
	return LoadoutEdit.why_shut(screen.profile, place, screen.catalog, screen.upgrades)


## Picks a box and lists what fits it; the same box again puts it down.
func pick(place: LoadoutPlace) -> void:
	if is_selected(place):
		screen.play(&"ui_select")
		clear_selection()
		return
	var why: String = why_shut(place)
	if screen.loadout.freebie and place.kind in [LoadoutPlace.Kind.MOD, LoadoutPlace.Kind.OFF_HAND]:
		why = "The freebie guns come as they are"
	if not why.is_empty():
		say(why)
		screen.play(&"kit_deny")
		return
	# A copy: a mod box changes hand when the pair's other gun is shown.
	selected = place.copy()
	focus_row = NO_ROW
	screen.play(&"ui_select")
	refresh()


func clear_selection() -> void:
	selected = null
	refresh()


## Picks row `index` of the list: what is on comes off, anything else goes on.
func choose(index: int) -> void:
	if selected == null or index < 0 or index >= fits.rows().size():
		return
	var worn: PodSlot = LoadoutEdit.held(screen.profile, selected)
	if worn != null and index == 0:
		take_off(selected)
		return
	put_on(selected, choices[index - (1 if worn != null else 0)])


func put_on(place: LoadoutPlace, thing: PodSlot) -> void:
	var name: String = screen.item_name(thing.item_id)
	if not LoadoutEdit.put(screen.profile, place, thing.uid, screen.catalog):
		say("No room in the stash for what it replaces")
		screen.play(&"kit_deny")
		return
	say("%s fitted" % name if place.kind == LoadoutPlace.Kind.MOD else "%s on" % name)
	_done(place)


func take_off(place: LoadoutPlace) -> void:
	if not LoadoutEdit.take_off(screen.profile, place):
		say("The stash is full")
		screen.play(&"kit_deny")
		return
	focus_row = NO_ROW
	_done(place)


## After any change: your own things are what you launch with, if there is a gun.
func _done(place: LoadoutPlace) -> void:
	var cues: Dictionary[int, StringName] = {
		LoadoutPlace.Kind.MOD: &"mod_fit",
		LoadoutPlace.Kind.OFF_HAND: &"gun_pair",
	}
	screen.play(cues.get(place.kind, &"equip"))
	var was_freebie: bool = screen.loadout.freebie
	screen.loadout.set_freebie(screen.profile.guns[0] == null)
	if was_freebie:
		screen.loadout.cart.refill(screen.profile.last_kit)
	if selected != null and not why_shut(selected).is_empty():
		selected = null
	screen.changed(true)


## What a drag from `cell` carries ({} for nothing).
func drag_from(cell: LoadoutCell) -> Dictionary:
	if cell.choice != null and cell.choice != LoadoutEdit.held(screen.profile, cell.place):
		return { "thing": cell.choice }
	if screen.loadout.freebie and cell.place.kind != LoadoutPlace.Kind.GEAR:
		return { }
	if LoadoutEdit.held(screen.profile, cell.place) == null or not why_shut(cell.place).is_empty():
		return { }
	return { "from": cell.place.copy() }


## `cell` is null for the list, where dropping takes a thing off.
func can_drop(cell: LoadoutCell, data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if cell == null or cell.choice != null:
		return data.has("from")
	if not why_shut(cell.place).is_empty():
		return false
	if data.has("from"):
		return LoadoutEdit.can_move(screen.profile, data["from"], cell.place, screen.catalog)
	return (
		data.has("thing")
		and LoadoutEdit.accepts(screen.profile, cell.place, data["thing"], screen.catalog)
	)


func drop(cell: LoadoutCell, data: Dictionary) -> void:
	if cell == null or cell.choice != null:
		take_off(data["from"])
	elif data.has("thing"):
		put_on(cell.place, data["thing"])
	elif LoadoutEdit.move(screen.profile, data["from"], cell.place, screen.catalog):
		_done(cell.place)


## While something is dragged, the boxes it can go in light up.
func _notification(what: int) -> void:
	if screen == null or not is_node_ready():
		return
	if what == NOTIFICATION_DRAG_BEGIN:
		var data: Variant = get_viewport().gui_get_drag_data()
		for cell: LoadoutCell in cells():
			cell.modulate = Color(1.5, 1.5, 1.5) if can_drop(cell, data) else Color(1, 1, 1, 0.4)
	elif what == NOTIFICATION_DRAG_END:
		for cell: LoadoutCell in cells():
			cell.modulate = Color.WHITE
		refresh()


func cells() -> Array[LoadoutCell]:
	var all: Array[LoadoutCell] = body.cells().duplicate()
	for panel: GunPanel in guns:
		all.append_array(panel.cells())
	return all


## Switches the kit. YOUR GEAR needs a gun of your own.
func set_freebie(on: bool) -> void:
	if not on and screen.profile.guns[0] == null:
		say("No gun of your own yet: extract with the freebie SMG to keep it")
		screen.play(&"kit_deny")
		refresh()
		return
	screen.loadout.set_freebie(on)
	if not on:
		screen.loadout.cart.refill(screen.profile.last_kit)
	screen.play(&"ui_select")
	clear_selection()


## Puts on what you last launched with, from the stash, and fills the cart as it
## was. What is not there is named, and the rest still goes on.
func rebuild_last() -> void:
	var kit: LastKit = screen.profile.last_kit
	var missing: PackedStringArray = kit.rebuild(screen.profile, screen.catalog, screen.upgrades)
	var armed: bool = screen.profile.guns[0] != null
	screen.loadout.set_freebie(not armed)
	screen.loadout.cart.refill(kit)
	screen.play(&"equip" if armed else &"kit_deny")
	say(_rebuilt_text(missing, armed))
	selected = null
	screen.changed(true)


func _rebuilt_text(missing: PackedStringArray, armed: bool) -> String:
	if missing.is_empty():
		return "Your last kit is back on"
	var names := PackedStringArray()
	for id: String in missing:
		names.append(screen.item_name(id))
	return (
		("Not in your stash: %s" if armed else "No gun in your stash. Missing: %s")
		% ", ".join(names)
	)


func buy(kind: Quartermaster.Supply) -> void:
	var cart: Quartermaster = screen.loadout.cart
	if cart.buy(kind):
		screen.play(&"vend_buy")
	else:
		say(_refusal(cart, kind))
		screen.play(&"kit_deny")
	refresh()


func sell(kind: Quartermaster.Supply) -> void:
	screen.play(&"ui_select" if screen.loadout.cart.sell(kind) else &"kit_deny")
	refresh()


func _refusal(cart: Quartermaster, kind: Quartermaster.Supply) -> String:
	if cart.locked:
		return "The freebie kit is locked: switch to YOUR GEAR to buy"
	if cart.cost() + cart.price(kind) > cart.bits:
		return "Not enough bits"
	return "That's as many as you can carry"


func say(text: String) -> void:
	_message.text = text
	_message.theme_type_variation = &""
	_message_left = MESSAGE_SECONDS


func message_text() -> String:
	return _message.text


## A line about the box under the mouse.
func describe(place: LoadoutPlace) -> void:
	var held: PodSlot = LoadoutEdit.held(screen.profile, place)
	var why: String = why_shut(place)
	if not why.is_empty():
		say(why)
	elif held == null:
		say("%s: nothing yet. Click to see what fits" % _title_of(place).capitalize())
	else:
		var name: String = screen.catalog.item(held.item_id).name
		say("%s: %s" % [name, _plain(FitText.about(held, null, screen.catalog))])


static func _plain(text: String) -> String:
	return text.replace("\n", "  ·  ")


func _rest_message() -> void:
	_message_left = 0.0
	_message.text = FREE if screen.loadout.freebie else RISK
	_message.theme_type_variation = &"MuteText" if screen.loadout.freebie else &"WarnText"


func refresh() -> void:
	var freebie: bool = screen.loadout.freebie
	_your_gear.set_pressed_no_signal(not freebie)
	_freebie.set_pressed_no_signal(freebie)
	var last: LastKit = screen.profile.last_kit
	_last_kit.visible = last != null and last.differs(screen.profile)
	_message.size.x = (_last_kit.position.x if _last_kit.visible else size.x) - _message.position.x - 8.0
	if _message_left <= 0.0:
		_rest_message()
	body.refresh()
	for panel: GunPanel in guns:
		panel.refresh()
	_refresh_fits()
	_refresh_supplies(freebie)


func _refresh_fits() -> void:
	if selected == null:
		choices = []
		fits.show_totals()
		return
	choices = LoadoutEdit.choices(screen.profile, selected, screen.catalog)
	var worn: PodSlot = LoadoutEdit.held(screen.profile, selected)
	var last: int = choices.size() - (0 if worn != null else 1)
	focus_row = clampi(focus_row, NO_ROW if worn == null else 0, maxi(last, 0))
	fits.show_choices(_title_of(selected), selected, worn, choices, focus_row)


func _title_of(place: LoadoutPlace) -> String:
	match place.kind:
		LoadoutPlace.Kind.GEAR:
			return GearRules.place_name(place.index)
		LoadoutPlace.Kind.GUN:
			return "WEAPON %d" % (place.index + 1)
		LoadoutPlace.Kind.OFF_HAND:
			return "SECOND GUN"
	var gun: PodSlot = LoadoutEdit.gun_of(screen.profile, place)
	var item: ItemDef = screen.catalog.item(gun.item_id)
	var flesh: bool = screen.catalog.gun(item.weapon).flesh
	return "%s  ·  %s" % [ModDef.slot_name(place.slot, flesh), item.name.to_upper()]


func _refresh_supplies(freebie: bool) -> void:
	var cart: Quartermaster = screen.loadout.cart
	var def: MothershipDef = screen.mothership_def
	var counts: Array[int] = [cart.stims, cart.grenades]
	if freebie:
		counts = [def.freebie_stims, def.freebie_grenades]
	for k: int in SUPPLIES.size():
		var row: Control = _rows[k]
		(row.get_node("Count") as Label).text = str(counts[k])
		var price: String = "free" if freebie else "%d bits" % cart.price(SUPPLIES[k])
		(row.get_node("Cost") as Label).text = price
		(row.get_node("Minus") as Button).disabled = freebie or cart.count(SUPPLIES[k]) == 0
		(row.get_node("Plus") as Button).disabled = freebie or not cart.can_buy(SUPPLIES[k])
	_total.text = "FREE" if freebie else MothershipScreen.group(cart.cost())
	_refund.text = "" if freebie else "unused are refunded"


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or selected == null:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		screen.play(&"ui_select")
		clear_selection()
	elif event.is_action_pressed("ui_up"):
		_step_focus(-1)
	elif event.is_action_pressed("ui_down"):
		_step_focus(1)
	elif event.is_action_pressed("ui_accept"):
		choose(focus_row)
	else:
		return
	get_viewport().set_input_as_handled()


func _step_focus(step: int) -> void:
	focus_row = clampi(focus_row + step, 0, maxi(fits.rows().size() - 1, 0))
	_refresh_fits()
	fits.follow(focus_row)
