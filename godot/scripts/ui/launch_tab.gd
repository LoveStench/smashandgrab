class_name LaunchTab
extends Control
## The LAUNCH tab (Stage 5 step 5, Draft 32 D3): the three hulk cards, a
## line saying what you are taking, and LAUNCH. Left/Right or a click only
## selects a hulk (cue hulk_select); LAUNCH or Enter sends you (the screen
## plays ship_launch and Main applies the launch write, S2).

var screen: MothershipScreen

@onready var _cards: HulkCards = $Cards
@onready var _summary: Label = $Bottom/Summary
@onready var _launch: Button = $Bottom/Launch


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	_launch.pressed.connect(screen.request_launch)
	_launch.focus_mode = Control.FOCUS_NONE
	_cards.selected_changed.connect(
		func(_index: int) -> void:
			screen.play(&"hulk_select")
			refresh(),
	)
	rebuild()


## Redraws the cards' maps (after a hand-in removes a quest room).
func rebuild() -> void:
	_cards.open(screen.offer, screen.content)


func cards() -> HulkCards:
	return _cards


func is_modal_open() -> bool:
	return false


func summary_text() -> String:
	return _summary.text


func refresh() -> void:
	_summary.text = summary(screen.loadout, screen)


## "RIFLE · SHOTGUN · 2 STIMS · 1 GRENADE · 120 b".
static func summary(loadout: Loadout, owner_screen: MothershipScreen) -> String:
	var def: MothershipDef = owner_screen.mothership_def
	if loadout.freebie:
		return "FREEBIE KIT: %s · %s · free" % [
			owner_screen.item_name(def.freebie_weapon),
			_supplies(def.freebie_stims, def.freebie_grenades),
		]
	var cart: Quartermaster = loadout.cart
	var guns := PackedStringArray()
	for gun: PodSlot in owner_screen.profile.guns:
		if gun != null:
			guns.append(owner_screen.item_name(gun.item_id))
	return "%s · %s · %d b" % [
		"NO GUN" if guns.is_empty() else " · ".join(guns),
		_supplies(cart.stims, cart.grenades),
		cart.cost(),
	]


## "2 STIMS · 1 GRENADE".
static func _supplies(stims: int, grenades: int) -> String:
	return "%d STIM%s · %d GRENADE%s" % [
		stims,
		"" if stims == 1 else "S",
		grenades,
		"" if grenades == 1 else "S",
	]


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_left"):
		_cards.select(_cards.selected - 1)
	elif event.is_action_pressed("ui_right"):
		_cards.select(_cards.selected + 1)
	elif event.is_action_pressed("ui_accept"):
		screen.request_launch()
	else:
		return
	get_viewport().set_input_as_handled()
