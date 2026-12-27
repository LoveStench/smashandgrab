class_name LaunchTab
extends Control
## The LAUNCH tab (Stage 7a, Draft 44): ENTER SHIP takes you into the cannon
## (Enter does too), RITUAL opens the altar (Draft 59), and two
## countdowns say when the small hulks change and when the event hulk
## leaves. The receipt says what you are taking and what it costs.

const ORDER_FOOT := "Unused supplies are refunded. You are not."

var screen: MothershipScreen
var _shown_second: int = -1
var _summary: String = ""

@onready var _enter: ActionButton = $Panel/Enter
@onready var _ritual: Button = $Panel/Ritual
@onready var _small_clock: Label = $Panel/Clocks/SmallClock
@onready var _event_clock: Label = $Panel/Clocks/EventClock
@onready var _order: Receipt = $Order
@onready var _note: Label = $Panel/Note


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	_enter.pressed.connect(screen.enter_cannon)
	_ritual.pressed.connect(screen.open_altar)
	for button: Button in [_enter, _ritual]:
		button.focus_mode = Control.FOCUS_NONE


## Kept for callers that redraw after a quest changes (the cannon reads
## quests when it opens).
func rebuild() -> void:
	refresh()


func is_modal_open() -> bool:
	return false


func summary_text() -> String:
	return _summary


func enter_button() -> Button:
	return _enter


func ritual_button() -> Button:
	return _ritual


func clock_texts() -> PackedStringArray:
	return PackedStringArray([_small_clock.text, _event_clock.text])


func refresh() -> void:
	_summary = summary(screen.loadout, screen)
	var cost: int = screen.loadout.cost()
	var total: String = "FREE" if screen.loadout.freebie else MothershipScreen.group(cost)
	_order.show_sum(order_rows(screen.loadout, screen), total, ORDER_FOOT)
	var short: int = cost - screen.profile.bit_pool.bits
	if short > 0:
		_enter.block("You need %d more bits" % short)
	else:
		_enter.unblock()
	var open: bool = RitualRules.can_do_minor(screen.profile, screen.ritual_def, screen.progression)
	_ritual.text = ritual_text(screen.ritual_def, screen.profile.ritual_level, open)
	_note.text = note(screen.offer_def)
	_ritual.disabled = not open
	_update_clocks(true)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_update_clocks(false)


func _update_clocks(force: bool) -> void:
	if screen == null:
		return
	var now: int = screen.now()
	if now == _shown_second and not force:
		return
	_shown_second = now
	OfferRules.advance(screen.profile, screen.offer_def, now)
	var small: int = OfferRules.small_seconds_left(screen.profile, screen.offer_def, now)
	var event: int = OfferRules.event_seconds_left(screen.profile, screen.offer_def, now)
	_small_clock.text = "New hulks in %s" % HulkReadout.clock(small)
	_event_clock.text = "Event hulk leaves in %s" % HulkReadout.clock(event)


## "RITUAL · LEVEL 2", "RITUAL · THE THIRD DEEPENING", or who to see first.
static func ritual_text(def: RitualDef, level: int, open: bool) -> String:
	if not open:
		return "RITUAL · see Mother Umbra on COMMS"
	return "RITUAL · " + def.title(level).trim_prefix("RITUAL ")


## How the offer works, with its periods from data/offer.json.
static func note(def: OfferDef) -> String:
	return (
		"Small hulks change every %s, or when a ritual replaces them; each launch "
		+ "finds a new part of a hulk. "
		+ "The event hulk stays for %s. A death loses your guns, gear, supplies "
		+ "and everything you carried."
	) % [period(def.small_window_seconds), period(def.event_window_seconds)]


## 1800 -> "30 minutes", 7200 -> "2 hours", 3600 -> "1 hour", 90 -> "90 seconds".
static func period(seconds: int) -> String:
	if seconds >= 3600 and seconds % 3600 == 0:
		var hours: int = seconds / 3600
		return "%d hour%s" % [hours, "" if hours == 1 else "s"]
	if seconds >= 60 and seconds % 60 == 0:
		var minutes: int = seconds / 60
		return "%d minute%s" % [minutes, "" if minutes == 1 else "s"]
	return "%d seconds" % seconds


## "RIFLE · SHOTGUN · 2 STIMS · 1 GRENADE · 120 b".
static func summary(loadout: Loadout, owner_screen: MothershipScreen) -> String:
	var def: MothershipDef = owner_screen.mothership_def
	if loadout.freebie:
		return "FREEBIE KIT: %s · %s · free" % [
			" · ".join(Array(def.freebie_guns()).map(owner_screen.item_name)),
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


## The receipt's lines: each gun, what is worn, and the supplies with prices.
static func order_rows(
	loadout: Loadout,
	owner_screen: MothershipScreen,
) -> Array[PackedStringArray]:
	var def: MothershipDef = owner_screen.mothership_def
	var cart: Quartermaster = loadout.cart
	var rows: Array[PackedStringArray] = []
	var stims: int = def.freebie_stims if loadout.freebie else cart.stims
	var grenades: int = def.freebie_grenades if loadout.freebie else cart.grenades
	if loadout.freebie:
		for id: String in def.freebie_guns():
			rows.append(PackedStringArray([owner_screen.item_name(id).capitalize(), "free"]))
	else:
		for gun: PodSlot in owner_screen.profile.guns:
			if gun != null:
				var pair: String = " x2" if gun.off_hand != null else ""
				var words: String = owner_screen.item_name(gun.item_id).capitalize() + pair
				rows.append(PackedStringArray([words, "yours"]))
		var worn: int = Wardrobe.worn_count(owner_screen.profile.gear)
		if worn > 0:
			rows.append(PackedStringArray(["Gear x%d" % worn, "yours"]))
	for line: Array in [
		["Stims", stims, Quartermaster.Supply.STIM],
		["Grenades", grenades, Quartermaster.Supply.GRENADE],
	]:
		if int(line[1]) > 0:
			var price: int = 0 if loadout.freebie else int(line[1]) * cart.price(line[2])
			rows.append(PackedStringArray(["%s x%d" % [line[0], line[1]], str(price)]))
	if loadout.start_buffs.cost() > 0:
		var buffs: String = "Run-start buffs x%d" % loadout.start_buffs.picked.size()
		rows.append(PackedStringArray([buffs, str(loadout.start_buffs.cost())]))
	return rows


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or screen.is_modal_open():
		return
	if event.is_action_pressed("ui_accept"):
		screen.enter_cannon()
		get_viewport().set_input_as_handled()
