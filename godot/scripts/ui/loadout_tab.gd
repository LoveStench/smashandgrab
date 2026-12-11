class_name LoadoutTab
extends Control
## The LOADOUT tab (Stage 5 step 5, Draft 32): the YOUR GEAR / FREEBIE KIT
## switch, the primary gun (click it for the chooser, D2), the sidearm
## (always carried) and the quartermaster: +/- per supply with prices and the
## total, paid at launch. With the freebie kit the quartermaster is locked
## and shows the kit. Equipping swaps guns with the stash and autosaves.
## LAUNCH goes to the LAUNCH tab (D3). Rules: Loadout, Quartermaster, Armory.

const SUPPLIES: Array[Quartermaster.Supply] = [
	Quartermaster.Supply.AMMO,
	Quartermaster.Supply.STIM,
	Quartermaster.Supply.GRENADE,
]
const MESSAGE_SECONDS := 2.4

var screen: MothershipScreen
## The guns listed in the open chooser (the equipped one first, if any).
var choices: Array[PodSlot] = []
var choice_focus: int = 0
var _message_left: float = 0.0
var _sidearm_label: String = ""

@onready var _your_gear: Button = $Left/Kit/YourGear
@onready var _freebie: Button = $Left/Kit/Freebie
@onready var _primary: Button = $Left/Primary
@onready var _primary_note: Label = $Left/PrimaryNote
@onready var _sidearm: Label = $Left/Sidearm/Text
@onready var _qm_head: Label = $Right/Head
@onready var _rows: Array[Control] = [
	$Right/Box/Rows/Ammo,
	$Right/Box/Rows/Stims,
	$Right/Box/Rows/Grenades,
]
@onready var _total: Label = $Right/Box/Rows/Total/Cost
@onready var _note: Label = $Right/Note
@onready var _message: Label = $Right/Message
@onready var _chooser: Control = $Chooser
@onready var _chooser_list: VBoxContainer = $Chooser/Panel/Box/List


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	_your_gear.pressed.connect(set_freebie.bind(false))
	_freebie.pressed.connect(set_freebie.bind(true))
	_primary.pressed.connect(open_chooser)
	$Right/Launch.pressed.connect(screen.show_tab.bind(MothershipScreen.Tab.LAUNCH))
	$Chooser/Panel/Box/Back.pressed.connect(close_chooser)
	for k: int in SUPPLIES.size():
		_rows[k].get_node("Minus").pressed.connect(sell.bind(SUPPLIES[k]))
		_rows[k].get_node("Plus").pressed.connect(buy.bind(SUPPLIES[k]))
	for button: Node in find_children("*", "Button", true, false):
		(button as Button).focus_mode = Control.FOCUS_NONE
	_chooser.visible = false


func _process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_message.text = ""


func is_modal_open() -> bool:
	return _chooser.visible


## Switches the kit. YOUR GEAR needs a gun of your own.
func set_freebie(on: bool) -> void:
	if not on and screen.profile.loadout_primary == null:
		say("No gun of your own yet: extract with the freebie SMG to keep it")
		screen.play(&"kit_deny")
		refresh()
		return
	screen.loadout.set_freebie(on)
	screen.play(&"ui_select")
	refresh()


func buy(kind: Quartermaster.Supply) -> void:
	var cart: Quartermaster = screen.loadout.cart
	if cart.buy(kind):
		screen.play(&"vend_buy")
	else:
		say(_refusal(cart, kind))
		screen.play(&"kit_deny")
	refresh()


func sell(kind: Quartermaster.Supply) -> void:
	if screen.loadout.cart.sell(kind):
		screen.play(&"ui_select")
	else:
		screen.play(&"kit_deny")
	refresh()


func _refusal(cart: Quartermaster, kind: Quartermaster.Supply) -> String:
	if cart.locked:
		return "The freebie kit is locked: switch to YOUR GEAR to buy"
	if cart.cost() + cart.price(kind) > cart.bits:
		return "Not enough bits"
	return "That's as many as you can carry"


## Opens the gun list: the equipped gun, then the stash's guns.
func open_chooser() -> void:
	choices.clear()
	if screen.profile.loadout_primary != null:
		choices.append(screen.profile.loadout_primary)
	choices.append_array(Armory.guns_in(screen.profile.stash, screen.catalog))
	if choices.is_empty():
		say("No guns yet: extract with the freebie SMG to keep it")
		screen.play(&"kit_deny")
		return
	choice_focus = 0
	screen.play(&"ui_select")
	_chooser.visible = true
	_fill_chooser()


func close_chooser() -> void:
	_chooser.visible = false


## Picks choice `index`: a stash gun is equipped (swapped), the equipped one
## just closes the list. Equipping switches the kit to YOUR GEAR.
func choose(index: int) -> void:
	if index < 0 or index >= choices.size():
		return
	var picked: PodSlot = choices[index]
	_chooser.visible = false
	if picked == screen.profile.loadout_primary:
		screen.play(&"ui_select")
		return
	if not Armory.equip(screen.profile, picked.uid, screen.catalog):
		screen.play(&"kit_deny")
		return
	screen.loadout.set_freebie(false)
	screen.play(&"equip")
	say("%s equipped; the old gun went to the stash" % screen.item_name(picked.item_id))
	screen.changed(true)


func say(text: String) -> void:
	_message.text = text
	_message_left = MESSAGE_SECONDS


func primary_text() -> String:
	return _primary.text


func primary_note_text() -> String:
	return _primary_note.text


func message_text() -> String:
	return _message.text


func chooser_rows() -> Array[Button]:
	var rows: Array[Button] = []
	for child: Node in _chooser_list.get_children():
		if child is Button and not child.is_queued_for_deletion():
			rows.append(child as Button)
	return rows


func refresh() -> void:
	var freebie: bool = screen.loadout.freebie
	_your_gear.set_pressed_no_signal(not freebie)
	_freebie.set_pressed_no_signal(freebie)
	_refresh_primary(freebie)
	_sidearm.text = "%s  ·  always carried, never lost" % _sidearm_name()
	_refresh_quartermaster(freebie)


func _refresh_primary(freebie: bool) -> void:
	var own: PodSlot = screen.profile.loadout_primary
	var guns: int = Armory.guns_in(screen.profile.stash, screen.catalog).size()
	if freebie:
		var smg: String = screen.item_name(screen.mothership_def.freebie_weapon)
		_primary.text = "%s  freebie" % smg
		_set_edge(_primary, MothershipScreen.MUTE)
		_primary_note.text = "If you extract you keep the %s" % smg
		return
	var def: ItemDef = screen.catalog.item(own.item_id)
	_primary.text = "%s  %s" % [screen.item_name(own.item_id), def.rarity.to_upper()]
	_set_edge(_primary, screen.rarity_color(own.item_id))
	_primary_note.text = (
		"click to choose (%d gun%s in the stash)" % [guns, "" if guns == 1 else "s"]
		if guns > 0
		else "no other guns in the stash"
	)


func _refresh_quartermaster(freebie: bool) -> void:
	var cart: Quartermaster = screen.loadout.cart
	var def: MothershipDef = screen.mothership_def
	_qm_head.text = "QUARTERMASTER" + ("  ·  locked: freebie kit" if freebie else "")
	_qm_head.add_theme_color_override(
		"font_color",
		MothershipScreen.AMBER if freebie else MothershipScreen.MUTE,
	)
	var counts: Array[int] = [cart.ammo(), cart.stims, cart.grenades]
	if freebie:
		counts = [def.freebie_ammo, def.freebie_stims, def.freebie_grenades]
	for k: int in SUPPLIES.size():
		var row: Control = _rows[k]
		(row.get_node("Count") as Label).text = str(counts[k])
		var cost: int = cart.count(SUPPLIES[k]) * cart.price(SUPPLIES[k])
		(row.get_node("Cost") as Label).text = "free" if freebie else "%d b" % cost
		(row.get_node("Minus") as Button).disabled = freebie or cart.count(SUPPLIES[k]) == 0
		(row.get_node("Plus") as Button).disabled = freebie or not cart.can_buy(SUPPLIES[k])
	_total.text = "free" if freebie else "%d b" % cart.cost()
	_note.text = (
		"Free. Nothing can be added. Extract and the %s becomes yours."
		% screen.item_name(def.freebie_weapon)
		if freebie
		else (
			"%d ammo free. Paid at launch; unused bought supplies refund at the buy price if you extract."
			% def.free_ammo
		)
	)


func _sidearm_name() -> String:
	if _sidearm_label.is_empty():
		_sidearm_label = GameData.weapon(screen.player_def.sidearm).display_name.to_upper()
	return _sidearm_label


func _set_edge(button: Button, color: Color) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var box := (button.get_theme_stylebox(state, "Button") as StyleBoxFlat).duplicate() as StyleBoxFlat
		box.border_color = color
		if state.contains("pressed"):
			box.bg_color = Color("161a22")
		button.add_theme_stylebox_override(state, box)
	for name: String in [
		"font_color",
		"font_hover_color",
		"font_pressed_color",
		"font_hover_pressed_color",
	]:
		button.add_theme_color_override(name, MothershipScreen.INK)


func _fill_chooser() -> void:
	for child: Node in _chooser_list.get_children():
		child.queue_free()
	for k: int in choices.size():
		var slot: PodSlot = choices[k]
		var row := Button.new()
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.focus_mode = Control.FOCUS_NONE
		var def: ItemDef = screen.catalog.item(slot.item_id)
		var where: String = "equipped" if slot == screen.profile.loadout_primary else "in stash"
		row.text = "%s%s  %s  ·  %s" % [
			"> " if k == choice_focus else "",
			screen.item_name(slot.item_id),
			def.rarity.to_upper(),
			where,
		]
		row.pressed.connect(choose.bind(k))
		_chooser_list.add_child(row)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not _chooser.visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		close_chooser()
	elif event.is_action_pressed("ui_up"):
		choice_focus = maxi(choice_focus - 1, 0)
		_fill_chooser()
	elif event.is_action_pressed("ui_down"):
		choice_focus = mini(choice_focus + 1, choices.size() - 1)
		_fill_chooser()
	elif event.is_action_pressed("ui_accept"):
		choose(choice_focus)
	else:
		return
	get_viewport().set_input_as_handled()
