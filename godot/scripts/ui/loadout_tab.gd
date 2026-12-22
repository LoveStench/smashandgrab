class_name LoadoutTab
extends Control
## The LOADOUT tab (Stage 5 step 5, Draft 32): the YOUR GEAR / FREEBIE KIT
## switch, the two weapons (Draft 40; click one for the chooser, D2; the
## second may stay empty) and the quartermaster: +/- per supply with prices and the
## total, paid at launch. With the freebie kit the quartermaster is locked
## and shows the kit. Equipping swaps guns with the stash and autosaves.
## The gear worn sits under the guns (Draft 53, GearPanel) and uses the same
## chooser. LAUNCH goes to the LAUNCH tab (D3). Rules: Loadout, Quartermaster, Armory,
## Wardrobe.

const SUPPLIES: Array[Quartermaster.Supply] = [
	Quartermaster.Supply.STIM,
	Quartermaster.Supply.GRENADE,
]
const MESSAGE_SECONDS := 2.4
const NO_PLACE := -1
## The chooser scrolls past this height.
const LIST_HEIGHT := 288.0
const ROW_HEIGHT := 46.0

var screen: MothershipScreen
## The guns listed in the open chooser: the one in this slot, the other
## slot's, the stash's, then null for "leave empty" (second slot only).
var choices: Array[PodSlot] = []
var choice_focus: int = 0
## The weapon slot the chooser fills.
var choosing: int = 0
## The gear place the chooser fills, or NO_PLACE while it lists guns.
var choosing_place: int = NO_PLACE
var _message_left: float = 0.0

@onready var _your_gear: Button = $Left/Kit/YourGear
@onready var _freebie: Button = $Left/Kit/Freebie
@onready var _guns: Array[Button] = [$Left/First, $Left/Second]
@onready var _notes: Array[Label] = [$Left/FirstNote, $Left/SecondNote]
@onready var gear_panel: GearPanel = $Left/Gear
@onready var _qm_head: Label = $Right/Head
@onready var _rows: Array[Control] = [$Right/Box/Rows/Stims, $Right/Box/Rows/Grenades]
@onready var _total: Label = $Right/Box/Rows/Total/Cost
@onready var _note: Label = $Right/Note
@onready var _message: Label = $Right/Message
@onready var _chooser: Control = $Chooser
@onready var _chooser_title: Label = $Chooser/Panel/Box/Title
@onready var _chooser_scroll: ScrollContainer = $Chooser/Panel/Box/Scroll
@onready var _chooser_hint: Label = $Chooser/Panel/Box/Hint
@onready var _chooser_list: VBoxContainer = $Chooser/Panel/Box/Scroll/List


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	_your_gear.pressed.connect(set_freebie.bind(false))
	_freebie.pressed.connect(set_freebie.bind(true))
	for slot: int in _guns.size():
		_guns[slot].pressed.connect(open_chooser.bind(slot))
	$Right/Launch.pressed.connect(screen.show_tab.bind(MothershipScreen.Tab.LAUNCH))
	$Chooser/Panel/Box/Back.pressed.connect(close_chooser)
	for k: int in SUPPLIES.size():
		_rows[k].get_node("Minus").pressed.connect(sell.bind(SUPPLIES[k]))
		_rows[k].get_node("Plus").pressed.connect(buy.bind(SUPPLIES[k]))
	gear_panel.setup(screen)
	gear_panel.place_pressed.connect(open_gear_chooser)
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
	if not on and screen.profile.guns[0] == null:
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


## Opens the gun list for weapon `slot` (0 or 1).
func open_chooser(slot: int = 0) -> void:
	choices = _choices_for(slot)
	if choices.is_empty():
		say(
			(
				"No guns yet: extract with the freebie SMG to keep it"
				if screen.profile.guns[0] == null
				else "No other guns: find or craft one"
			)
		)
		screen.play(&"kit_deny")
		return
	choosing = slot
	choosing_place = NO_PLACE
	_show_chooser("The gun you swap out goes back to the stash.")


## Opens the gear list for worn `place` (GearRules).
func open_gear_chooser(place: int) -> void:
	if place >= gear_panel.open_places():
		screen.play(&"kit_deny")
		return
	choices = Wardrobe.choices(screen.profile, place, screen.catalog)
	if screen.profile.gear[place] != null:
		choices.push_front(screen.profile.gear[place])
		choices.append(null)
	if choices.is_empty():
		say("No %s in the stash: find or craft one" % GearRules.slot_of(place))
		screen.play(&"kit_deny")
		return
	choosing_place = place
	_show_chooser("What you take off goes back to the stash. No two implants of one kind.")


func _show_chooser(hint: String) -> void:
	choice_focus = 0
	screen.play(&"ui_select")
	_chooser_hint.text = hint + " Up/Down and Enter pick, Esc goes back."
	_chooser.visible = true
	_fill_chooser()
	_chooser_scroll.scroll_vertical = 0


func _choices_for(slot: int) -> Array[PodSlot]:
	var guns: Array[PodSlot] = screen.profile.guns
	var found: Array[PodSlot] = []
	if guns[slot] != null:
		found.append(guns[slot])
		if guns[1 - slot] != null:
			found.append(guns[1 - slot])
	found.append_array(Armory.guns_in(screen.profile.stash, screen.catalog))
	if slot == 1 and guns[1] != null:
		found.append(null)
	return found


func close_chooser() -> void:
	_chooser.visible = false


## Picks choice `index`: a gun is equipped (swapped with the one it replaces),
## the one already there just closes the list, and "leave empty" sends the
## second gun to the stash. Equipping switches the kit to YOUR GEAR.
func choose(index: int) -> void:
	if index < 0 or index >= choices.size():
		return
	var picked: PodSlot = choices[index]
	_chooser.visible = false
	if choosing_place != NO_PLACE:
		_choose_gear(picked)
		return
	if picked == null:
		_leave_empty()
		return
	if picked == screen.profile.guns[choosing]:
		screen.play(&"ui_select")
		return
	if not Armory.equip(screen.profile, choosing, picked.uid, screen.catalog):
		screen.play(&"kit_deny")
		return
	screen.loadout.set_freebie(false)
	screen.play(&"equip")
	say("%s equipped as weapon %d" % [screen.item_name(picked.item_id), choosing + 1])
	screen.changed(true)


## Wears `picked`, or takes off what is worn there for null.
func _choose_gear(picked: PodSlot) -> void:
	var profile: Profile = screen.profile
	if picked != null and picked == profile.gear[choosing_place]:
		screen.play(&"ui_select")
		return
	if picked == null and not Wardrobe.take_off(profile, choosing_place):
		say("The stash is full")
		screen.play(&"kit_deny")
		return
	if picked != null and not Wardrobe.wear(profile, choosing_place, picked.uid, screen.catalog):
		screen.play(&"kit_deny")
		return
	screen.play(&"equip")
	if picked != null:
		say("%s put on" % screen.item_name(picked.item_id))
	screen.changed(true)


func _leave_empty() -> void:
	if not Armory.unequip(screen.profile, choosing):
		say("The stash is full")
		screen.play(&"kit_deny")
		return
	screen.play(&"equip")
	say("Weapon %d left empty; its gun went to the stash" % (choosing + 1))
	screen.changed(true)


func say(text: String) -> void:
	_message.text = text
	_message_left = MESSAGE_SECONDS


func gun_text(slot: int) -> String:
	return _guns[slot].text


func gun_note_text(slot: int) -> String:
	return _notes[slot].text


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
	for slot: int in _guns.size():
		_refresh_gun(slot, freebie)
	gear_panel.refresh()
	_refresh_quartermaster(freebie)


func _refresh_gun(slot: int, freebie: bool) -> void:
	var own: PodSlot = screen.profile.guns[slot]
	var spare: int = Armory.guns_in(screen.profile.stash, screen.catalog).size()
	var button: Button = _guns[slot]
	var issued: PackedStringArray = screen.mothership_def.freebie_guns()
	if freebie and slot < issued.size():
		var gun: String = screen.item_name(issued[slot])
		button.text = "%s  freebie" % gun
		button.icon = GunLooks.picture(screen.catalog.item(issued[slot]))
		set_edge(button, MothershipScreen.MUTE)
		_notes[slot].text = "If you extract you keep the %s" % gun
		return
	if freebie or own == null:
		button.text = "EMPTY"
		button.icon = null
		set_edge(button, MothershipScreen.MUTE)
		_notes[slot].text = (
			"The freebie kit has one weapon" if freebie else _spare_text(spare, "fill it")
		)
		return
	var def: ItemDef = screen.catalog.item(own.item_id)
	button.icon = GunLooks.picture(def)
	button.text = "%s  %s" % [screen.item_name(own.item_id), def.rarity.to_upper()]
	set_edge(button, screen.rarity_color(own.item_id))
	_notes[slot].text = _spare_text(spare, "choose")


func _spare_text(spare: int, verb: String) -> String:
	if spare == 0:
		return "no other guns in the stash"
	return "click to %s (%d gun%s in the stash)" % [verb, spare, "" if spare == 1 else "s"]


func _refresh_quartermaster(freebie: bool) -> void:
	var cart: Quartermaster = screen.loadout.cart
	var def: MothershipDef = screen.mothership_def
	_qm_head.text = "QUARTERMASTER" + ("  ·  locked: freebie kit" if freebie else "")
	_qm_head.add_theme_color_override(
		"font_color",
		MothershipScreen.AMBER if freebie else MothershipScreen.MUTE,
	)
	var counts: Array[int] = [cart.stims, cart.grenades]
	if freebie:
		counts = [def.freebie_stims, def.freebie_grenades]
	for k: int in SUPPLIES.size():
		var row: Control = _rows[k]
		(row.get_node("Count") as Label).text = str(counts[k])
		var cost: int = cart.count(SUPPLIES[k]) * cart.price(SUPPLIES[k])
		(row.get_node("Cost") as Label).text = "free" if freebie else "%d b" % cost
		(row.get_node("Minus") as Button).disabled = freebie or cart.count(SUPPLIES[k]) == 0
		(row.get_node("Plus") as Button).disabled = freebie or not cart.can_buy(SUPPLIES[k])
	_total.text = "free" if freebie else "%d b" % cart.cost()
	_note.text = (
		(
			"Free. Nothing can be added. Extract and the %s %s yours."
			% [
				" and ".join(Array(def.freebie_guns()).map(screen.item_name)),
				"become" if def.second_issued else "becomes",
			]
		)
		if freebie
		else "Paid at launch; unused bought supplies refund at the buy price if you extract."
	)


static func set_edge(button: Button, color: Color) -> void:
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
	_chooser_title.text = "CHOOSE WEAPON %d" % (choosing + 1)
	if choosing_place != NO_PLACE:
		_chooser_title.text = "CHOOSE %s" % GearRules.place_name(choosing_place)
	_chooser_scroll.custom_minimum_size.y = minf(choices.size() * ROW_HEIGHT, LIST_HEIGHT)
	for k: int in choices.size():
		var row := Button.new()
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.focus_mode = Control.FOCUS_NONE
		row.custom_minimum_size.y = ROW_HEIGHT - 6.0
		row.text = ("> " if k == choice_focus else "") + _choice_text(choices[k])
		if choices[k] != null:
			row.icon = GunLooks.picture(screen.catalog.item(choices[k].item_id))
			row.add_theme_color_override("font_color", screen.rarity_color(choices[k].item_id))
		row.pressed.connect(choose.bind(k))
		_chooser_list.add_child(row)


func _choice_text(gun: PodSlot) -> String:
	if gun == null:
		return "LEAVE EMPTY"
	if choosing_place != NO_PLACE:
		return _gear_text(gun)
	var where: String = "in stash"
	var at: int = screen.profile.guns.find(gun)
	if at == choosing:
		where = "equipped"
	elif at >= 0:
		where = "weapon %d, swaps over" % (at + 1)
	var rarity: String = screen.catalog.item(gun.item_id).rarity.to_upper()
	return "%s  %s  ·  %s" % [screen.item_name(gun.item_id), rarity, where]


func _gear_text(piece: PodSlot) -> String:
	return "%s  %s%s\n%s" % [
		screen.item_name(piece.item_id),
		screen.catalog.item(piece.item_id).rarity.to_upper(),
		"  ·  worn" if piece == screen.profile.gear[choosing_place] else "",
		GearText.plain(piece, screen.catalog),
	]


## Keeps the picked row in view.
func _follow_focus() -> void:
	_fill_chooser()
	_chooser_scroll.scroll_vertical = int((choice_focus - 2) * ROW_HEIGHT)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not _chooser.visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		close_chooser()
	elif event.is_action_pressed("ui_up"):
		choice_focus = maxi(choice_focus - 1, 0)
		_follow_focus()
	elif event.is_action_pressed("ui_down"):
		choice_focus = mini(choice_focus + 1, choices.size() - 1)
		_follow_focus()
	elif event.is_action_pressed("ui_accept"):
		choose(choice_focus)
	else:
		return
	get_viewport().set_input_as_handled()
