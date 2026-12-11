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


## "RIFLE · REVOLVER · 250 AMMO · 2 STIMS · 1 GRENADE · 165 b".
static func summary(loadout: Loadout, owner_screen: MothershipScreen) -> String:
	var def: MothershipDef = owner_screen.mothership_def
	var sidearm: String = GameData.weapon(owner_screen.player_def.sidearm).display_name.to_upper()
	if loadout.freebie:
		return "FREEBIE KIT: %s · %s · %s · free" % [
			owner_screen.item_name(def.freebie_weapon),
			sidearm,
			_supplies(def.freebie_ammo, def.freebie_stims, def.freebie_grenades),
		]
	var cart: Quartermaster = loadout.cart
	var gun: PodSlot = owner_screen.profile.loadout_primary
	return "%s · %s · %s · %s" % [
		owner_screen.item_name(gun.item_id) if gun != null else "NO GUN",
		sidearm,
		_supplies(cart.ammo(), cart.stims, cart.grenades, _gun_weapon(gun, owner_screen)),
		"%d b" % cart.cost() if cart.cost() > 0 else "free ration",
	]


## The weapon file of a loadout gun, or null.
static func _gun_weapon(gun: PodSlot, owner_screen: MothershipScreen) -> WeaponDef:
	var item: ItemDef = owner_screen.catalog.item(gun.item_id) if gun != null else null
	if item == null or item.weapon.is_empty():
		return null
	return GameData.weapon(item.weapon)


## "250 AMMO · 2 STIMS · 1 GRENADE"; a gun that counts shots adds them:
## "100 AMMO (25 SHELLS) · ...".
static func _supplies(ammo: int, stims: int, grenades: int, gun: WeaponDef = null) -> String:
	var rounds: String = "%d AMMO" % ammo
	if gun != null and not gun.ammo_unit.is_empty():
		var shots: int = gun.shown_ammo(ammo)
		rounds += " (%d %s)" % [shots, gun.ammo_word(shots)]
	return "%s · %d STIM%s · %d GRENADE%s" % [
		rounds,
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
