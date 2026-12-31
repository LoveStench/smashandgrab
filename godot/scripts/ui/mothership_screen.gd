class_name MothershipScreen
extends Control
## The mothership (DESIGN §7, Draft 70). You are on the deck, and each machine on it
## is a place: the shop, the mess hall, the bench, the upgrades, the altar and
## the launch bay. In a place, the header has the way back and an icon for each
## of the others. The rooms are scripts/ui/rooms; the launch bay is LoadUp.
## Keys: 1 to 6 open a place from anywhere, the arrows move a frame over anything
## that can be pressed, Enter presses it (or the yellow button), Esc goes one step
## back, then to the deck and then to the title. Everything is already saved: every
## change to the profile emits profile_changed, and Main autosaves (S1). Opening it
## settles the claim queue (D6). The supply cart is not part of the profile and is
## filled again from the last kit every time the screen opens (Draft 64).
## LAUNCH pushes in and opens the cannon over the screen, facing the hulk flown to
## last; the cannon is the only place a hulk is picked. Firing at one emits
## launch_requested with it, and Esc in the cannon comes back here. The altar opens
## over the screen too, under the same header (Draft 59).

signal profile_changed
signal launch_requested(loadout: Loadout, hulk: HulkDef)
## The view is black, about to be the cannon's: a slow thing done now is not seen.
signal cannon_opening
signal back_requested

## The deck's own id among the rooms.
const DECK := ""
const ROOM_ACTION := &"mothership_room_%d"
const NO_GUN := "No gun"
const WAYS := {
	&"ui_left": Vector2.LEFT,
	&"ui_right": Vector2.RIGHT,
	&"ui_up": Vector2.UP,
	&"ui_down": Vector2.DOWN,
}
## Loaded when opened: the cannon's scripts use this one, so a preload would loop.
const CANNON_SCENE := "res://scenes/cannon/cannon_screen.tscn"
const ALTAR_SCENE := "res://scenes/ui/altar_screen.tscn"
## Share of the cannon's open time spent pushing in on this screen.
const PUSH_SHARE := 0.6
const PUSH_SCALE := 1.12

var profile: Profile
var catalog: ItemCatalog
var content: LevelContent
var mothership_def: MothershipDef
var player_def: PlayerDef
var pod_def: PodDef
var offer_def := OfferDef.new()
var cannon_def := CannonDef.new()
var ritual_def := RitualDef.new()
var shop_def := ShopDef.new()
## Trees and side quests (Stage 8). The defs above are the data's; the owned
## upgrades change them here, and again after each purchase.
var progression := ProgressionContent.new()
var upgrades := Upgrades.new()
## The hulks on offer now (Session.offer in the game) and the clock (Unix seconds).
var offer_source: Callable = func() -> Array[HulkDef]:
	return []
var now_source: Callable = func() -> int:
	return int(Time.get_unix_time_from_system())
## Off in tests: the cannon then leaves the mouse alone.
var capture_cannon_mouse: bool = true
var cue_at := Vector2.ZERO
## What the next launch takes; new each time the screen opens (D4).
var loadout: Loadout
## The room shown (RoomList), or DECK. The altar is over the one it was opened from.
var room: String = DECK
var deeds: ShipDeeds

var _cannon: CannonScreen
var _altar: AltarScreen
var _pushing: bool = false
var _guide: ShipGuide
## What claims moved in, until a room with a header is open.
var _waiting: String = ""
## The last click changed what is on screen (is_stray_click).
var _just_moved: bool = false
var _hulks: Array[HulkDef] = []
## The defs as Main gave them, before upgrades.
var _base_mothership: MothershipDef
var _base_player: PlayerDef
var _base_pod: PodDef

@onready var _panes: Dictionary[String, Control] = {
	DECK: $Deck,
	"shop": $Shop,
	"quests": $Quests,
	"bench": $Bench,
	"upgrades": $Upgrades,
	"launch": $LoadUp,
}
@onready var _header: RoomHeader = $Header
@onready var _how: HowTo = $HowTo
@onready var _focus: KeyFocus = $Focus


func _ready() -> void:
	_base_mothership = mothership_def
	_base_player = player_def
	_base_pod = pod_def
	var welcomed: bool = _welcome()
	loadout = Loadout.default_for(profile, mothership_def, player_def)
	_apply_upgrades()
	deeds = ShipDeeds.new(self)
	_header.went.connect(go)
	_header.went_back.connect(go.bind(DECK))
	_header.asked.connect(ask_how)
	_how.closed.connect(close_how)
	_focus.root = self
	loadout.cart.refill(profile.last_kit)
	var tidied: bool = profile.stash.tidy(catalog)
	var moved: Array[PodSlot] = ClaimRules.settle(profile, catalog)
	hulks_moved_on()
	for pane: Control in _panes.values():
		pane.call("setup", self)
	_note_claims(moved)
	var counted: bool = SideQuestRules.count_home(profile, progression, catalog)
	if _stock_shops() or welcomed or tidied or counted or not moved.is_empty():
		profile_changed.emit()
	show_room(DECK)
	if profile.lessons_on:
		_guide = ShipGuide.new()
		add_child(_guide)
		_guide.setup(self, GameData.first_run())


## Who came aboard, and Gideon's grey gear after a first run that went wrong
## (Draft 94). True if anything changed.
func _welcome() -> bool:
	var came: bool = Arrivals.settle(profile, catalog, progression, content.quests)
	if not FirstRun.holds_easy(profile):
		return came
	return FirstRun.start_again(profile, GameData.first_run(), catalog) or came


## New shop stock if its time has come (Draft 60). True if so.
func _stock_shops() -> bool:
	return ShopRules.advance(profile, shop_def, catalog, progression, now())


func _apply_upgrades() -> void:
	upgrades = Upgrades.of(profile, progression)
	mothership_def = upgrades.mothership(_base_mothership)
	player_def = upgrades.player(_base_player)
	pod_def = upgrades.pod(_base_pod)
	loadout.cart.set_caps(player_def)
	loadout.start_buffs.slots = upgrades.count("buff_slots")
	loadout.start_buffs.price = progression.def.start_buff_bits
	loadout.start_buffs.stock = progression.def.stock(loadout.start_buffs.slots)


func load_up() -> LoadUp:
	return _panes["launch"] as LoadUp


func deck() -> Deck:
	return _panes[DECK] as Deck


func shop() -> ShopRoom:
	return _panes["shop"] as ShopRoom


func quests() -> MessHall:
	return _panes["quests"] as MessHall


func bench() -> BenchRoom:
	return _panes["bench"] as BenchRoom


func upgrade_room() -> UpgradeRoom:
	return _panes["upgrades"] as UpgradeRoom


func header() -> RoomHeader:
	return _header


## The first run's lessons, or null when this save has none.
func guide() -> ShipGuide:
	return _guide


func how_to() -> HowTo:
	return _how


func focus() -> KeyFocus:
	return _focus


## The numbers an upgrade moves, before any.
func upgrade_base() -> UpgradeBase:
	var made := UpgradeBase.new()
	made.pod_slots = _base_pod.pod_capacity
	made.implants = catalog.gear.implant_slots
	made.minor_parts = ritual_def.minor_cost
	made.dash_seconds = _base_player.dash_cooldown
	made.upgrades = upgrades
	for group: Array in progression.def.start_buffs:
		var names := PackedStringArray()
		for id: String in group:
			names.append(load_up().buff(id).name)
		made.buffs.append(", ".join(names))
	return made


## Goes to a room or the deck, from anywhere. The altar opens over where you are,
## and refuses until you have done Mother Umbra's first quest.
func go(to: String) -> void:
	if to == "altar":
		if _altar == null:
			open_altar()
		return
	_just_moved = true
	if _altar != null:
		_drop_altar()
	play(&"ui_select")
	show_room(to)


## Shows a room or the deck, without the click.
func show_room(to: String) -> void:
	room = to
	Reminders.tend(profile, to)
	_focus.clear()
	_how.hide()
	_set_mothership_shown(true)
	refresh()
	if not _waiting.is_empty() and room != DECK:
		say(_waiting)
		_waiting = ""


## A few words in the header: what just happened, or why not.
func say(words: String) -> void:
	_header.say(words)


## The pictures behind the "i".
func ask_how() -> void:
	play(&"ui_select")
	_focus.clear()
	var about: String = bench().how() if room == "bench" else room
	_how.open("altar" if _altar != null else about)


func close_how() -> void:
	play(&"ui_select")
	_how.hide()


## Redraws the header and the open room.
func refresh() -> void:
	if _stock_shops():
		profile_changed.emit()
	loadout.set_pool(profile.bit_pool.bits)
	_refresh_header()
	_panes[room].call("refresh")


func _refresh_header() -> void:
	var shown: String = "altar" if _altar != null else room
	_header.show_room(shown, profile.bit_pool.bits, deeds.news_of_deck(), altar_is_open())


func altar_is_open() -> bool:
	return RitualRules.can_do_minor(profile, ritual_def, progression)


## Something changed the profile: autosave (Main) and redraw. `stash_moved` when
## stash slots came or went, so the stash grid is laid out again.
func changed(stash_moved: bool = false) -> void:
	if stash_moved:
		load_up().rebuild()
	_stock_shops()
	Arrivals.settle(profile, catalog, progression, content.quests)
	SideQuestRules.count_home(profile, progression, catalog)
	profile_changed.emit()
	_apply_upgrades()
	refresh()


## After a sale freed stash room: claims move in (D6).
func settle_claims() -> void:
	var moved: Array[PodSlot] = ClaimRules.settle(profile, catalog)
	if not moved.is_empty():
		_note_claims(moved)
		load_up().rebuild()


## Things that waited for stash room went in: said in the next room you open.
func _note_claims(moved: Array[PodSlot]) -> void:
	if moved.is_empty():
		return
	var names := PackedStringArray()
	for thing: PodSlot in moved:
		names.append(catalog.item(thing.item_id).name)
	_waiting = "In the stash now: %s" % ", ".join(names)

# --- Where to ---


## The hulks on offer, small ones first.
func hulks() -> Array[HulkDef]:
	return _hulks


## Looks at the offer again. True if it is not the one shown before.
func hulks_moved_on() -> bool:
	var offer: Array[HulkDef] = offer_source.call()
	var found: Array[HulkDef] = []
	for is_event: bool in [false, true]:
		for hulk: HulkDef in offer:
			if hulk.is_event == is_event:
				found.append(hulk)
	var same: bool = found == _hulks
	_hulks = found
	return not same


## Where the cannon faces when it opens: the hulk flown to last while it is on
## offer, else the easiest one.
func hulk() -> HulkDef:
	var easiest: HulkDef = null
	for each: HulkDef in _hulks:
		if each.level_seed == profile.last_hulk:
			return each
		if easiest == null or (each.danger < easiest.danger and not each.for_gear):
			easiest = each
	return easiest


## Why LAUNCH is refused now, or "".
func why_not_launch() -> String:
	if not loadout.freebie and profile.guns[0] == null:
		return NO_GUN
	var short: int = loadout.cost() - profile.bit_pool.bits
	return "%d bits short" % short if short > 0 else ""


## The stash has no room for a full pod, in words, or "". It never stops a launch.
func stash_warning() -> String:
	var stash: Stash = profile.stash
	return PodRules.room_warning(stash.used(), stash.capacity, pod_def.pod_capacity)


func now() -> int:
	return int(now_source.call())


func cannon() -> CannonScreen:
	return _cannon


## LAUNCH: refused (kit_deny) with no gun or a cart that costs more than the pool,
## so you never charge the cannon for nothing; otherwise push in and open it.
func enter_cannon() -> void:
	if _cannon != null or _altar != null or _pushing:
		return
	if not why_not_launch().is_empty():
		play(&"kit_deny")
		return
	play(&"cannon_enter")
	_pushing = true
	var push: float = cannon_def.open_seconds * PUSH_SHARE
	if push <= 0.0:
		_open_cannon()
		return
	pivot_offset = size * 0.5
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector2(PUSH_SCALE, PUSH_SCALE), push)
	tween.parallel().tween_property(self, "modulate", Color.BLACK, push)
	tween.tween_callback(_open_cannon)


func _open_cannon() -> void:
	_pushing = false
	cannon_opening.emit()
	scale = Vector2.ONE
	modulate = Color.WHITE
	hulks_moved_on()
	_cannon = (load(CANNON_SCENE) as PackedScene).instantiate()
	_cannon.capture_mouse = capture_cannon_mouse
	_cannon.cue_at = cue_at
	_cannon.open(cannon_def, content, offer_source.call())
	_cannon.face(hulk())
	if FirstRun.holds_easy(profile):
		_cannon.only = HulkOffer.EASY_AT
	if HulkOffer.has_easy(content, profile):
		_cannon.face(_cannon.hulks[HulkOffer.EASY_AT])
	var called: int = RitualMission.held(profile)
	if called >= 0:
		_cannon.only = called + 1
		_cannon.face(_cannon.hulks[called + 1])
	_cannon.progression = progression
	_cannon.upgrades = upgrades
	_cannon.event_seconds_left = OfferRules.event_seconds_left(profile, offer_def, now())
	_cannon.fired.connect(_on_cannon_fired)
	_cannon.closed.connect(close_cannon)
	_set_mothership_shown(false)
	add_child(_cannon)


## Esc in the cannon: back to where LAUNCH was pressed.
func close_cannon() -> void:
	if _cannon == null:
		return
	_cannon.queue_free()
	_cannon = null
	_set_mothership_shown(true)
	hulks_moved_on()
	refresh()


## `with_header` keeps the header over the altar.
func _set_mothership_shown(shown: bool, with_header: bool = false) -> void:
	_focus.clear()
	_header.visible = with_header or (shown and room != DECK)
	for id: String in _panes:
		_panes[id].visible = shown and id == room


func _on_cannon_fired(at: HulkDef) -> void:
	play(&"ship_launch")
	profile.last_hulk = at.level_seed
	launch_requested.emit(loadout, at)


## THE ALTAR: over the mothership, or kit_deny before Mother Umbra has
## opened it; her bounty is on the board.
func open_altar() -> void:
	if is_modal_open():
		return
	if not altar_is_open():
		play(&"kit_deny")
		if not profile.umbra_here:
			say("Nothing happens")
			return
		# The deck has no header to say it in, and the board is where her bounty is.
		if room == DECK:
			show_room("quests")
		say("Mother Umbra has a bounty for you first")
		return
	play(&"altar_open")
	_altar = (load(ALTAR_SCENE) as PackedScene).instantiate()
	_altar.open(self)
	_altar.closed.connect(close_altar)
	_altar.called.connect(_go_to_the_called)
	_set_mothership_shown(false, true)
	add_child(_altar)
	move_child(_altar, _header.get_index())
	_refresh_header()


func altar() -> AltarScreen:
	return _altar


## Back to where the altar was opened from.
func close_altar() -> void:
	if _altar == null:
		return
	_drop_altar()
	play(&"ui_select")
	hulks_moved_on()
	show_room(room)


## The hulk a ritual called for Umbra's bounty: straight to the cannon, over the
## launch bay, so Esc is where you dress for it.
func _go_to_the_called() -> void:
	_drop_altar()
	show_room("launch")
	enter_cannon()


func _drop_altar() -> void:
	_altar.queue_free()
	_altar = null


func is_modal_open() -> bool:
	if _cannon != null or _altar != null or _pushing or _how.visible:
		return true
	return bool(_panes[room].call("is_modal_open"))


func play(id: StringName) -> void:
	CueBus.play(id, cue_at)


## 1240 -> "1,240".
static func group(value: int) -> String:
	var digits: String = str(absi(value))
	var out: String = ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out


## A question over a place owns Enter and Esc; the cannon and the altar have
## their own keys.
func _input(event: InputEvent) -> void:
	if is_stray_click(event):
		get_viewport().set_input_as_handled()


## The second half of a double-click whose first half opened another place: it
## would press whatever came up under the mouse, such as TAKE.
func is_stray_click(event: InputEvent) -> bool:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return false
	var stray: bool = click.double_click and _just_moved
	_just_moved = false
	return stray


func _unhandled_input(event: InputEvent) -> void:
	if _cannon != null or _pushing or (_altar != null and not _on_altar_key(event)):
		return
	if event is InputEventMouseButton:
		_focus.clear()
		return
	if _on_key(event):
		get_viewport().set_input_as_handled()


func _on_key(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		_step_back()
		return true
	if event.is_action_pressed("ui_accept"):
		if _how.visible:
			close_how()
		elif is_modal_open() or not _focus.press():
			_panes[room].call("confirm")
		return true
	if is_modal_open() and _altar == null:
		return false
	for way: StringName in WAYS:
		if event.is_action_pressed(way, true):
			_focus.step(WAYS[way])
			return true
	for k: int in RoomList.IDS.size():
		if event.is_action_pressed(ROOM_ACTION % (k + 1)):
			go(RoomList.IDS[k])
			return true
	return false


## Over the altar only the number keys, and Esc and Enter while its "i" is open,
## are the mothership's; the rest are the altar's.
func _on_altar_key(event: InputEvent) -> bool:
	if _how.visible:
		return event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept")
	for k: int in RoomList.IDS.size():
		if event.is_action_pressed(ROOM_ACTION % (k + 1)):
			return true
	return false


## Esc: the "i", the frame, then what is open or picked, then the deck, then the
## title.
func _step_back() -> void:
	if _how.visible:
		close_how()
	elif _focus.is_on():
		_focus.clear()
	elif bool(_panes[room].call("step_back")):
		return
	elif room != DECK:
		go(DECK)
	else:
		play(&"ui_select")
		back_requested.emit()
