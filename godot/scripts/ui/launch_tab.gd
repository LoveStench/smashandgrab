class_name LaunchTab
extends Control
## The LAUNCH tab (Stage 7a, Draft 44): ENTER SHIP takes you into the cannon
## (Enter does too), RITUAL opens the altar (Draft 59), and two
## countdowns say when the small hulks change and when the event hulk
## leaves. The line below says what you are taking. Placeholder look; the
## owner settles it later.

var screen: MothershipScreen
var _shown_second: int = -1

@onready var _enter: Button = $Panel/Enter
@onready var _ritual: Button = $Panel/Ritual
@onready var _small_clock: Label = $Panel/SmallClock
@onready var _event_clock: Label = $Panel/EventClock
@onready var _summary: Label = $Bottom/Summary
@onready var _note: Label = $Note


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
	return _summary.text


func enter_button() -> Button:
	return _enter


func ritual_button() -> Button:
	return _ritual


func clock_texts() -> PackedStringArray:
	return PackedStringArray([_small_clock.text, _event_clock.text])


func refresh() -> void:
	_summary.text = summary(screen.loadout, screen)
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


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or screen.is_modal_open():
		return
	if event.is_action_pressed("ui_accept"):
		screen.enter_cannon()
		get_viewport().set_input_as_handled()
