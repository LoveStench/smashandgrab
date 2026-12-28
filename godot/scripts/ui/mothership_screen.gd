class_name MothershipScreen
extends Control
## The mothership (DESIGN §7, Draft 67; docs/plans/menu-rebuild.html): two
## places, LOAD UP (where to, your kit, the stash, LAUNCH) and CREW (their work,
## upgrades, bench and shops), with your bits along the top. After a run HOME
## AGAIN comes first. Each place is its own scene.
## Keys: 1 and 2 switch places, the arrows move a frame over anything that can be
## pressed, Enter presses it (or the yellow button), Esc goes one step back and
## then to the title. Everything is already saved: every change to the profile
## emits profile_changed, and Main autosaves (S1). Opening it settles the claim
## queue (D6). The supply cart is not part of the profile and is filled again
## from the last kit every time the screen opens (Draft 64).
## LAUNCH pushes in and opens the cannon over the screen, facing the hulk picked;
## the cannon firing at a hulk emits launch_requested with it, and Esc in the
## cannon comes back here. The altar opens the same way (Draft 59).

signal profile_changed
signal launch_requested(loadout: Loadout, hulk: HulkDef)
signal back_requested

enum Place {
	LOAD_UP,
	CREW,
	HOME,
}

const PLACE_ACTIONS: Array[StringName] = [&"mothership_tab_1", &"mothership_tab_2"]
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
var place: Place = Place.LOAD_UP
## The run that just ended, for HOME AGAIN; null when there was none.
var report: RunReport
var deeds: ShipDeeds

var _cannon: CannonScreen
var _altar: AltarScreen
var _pushing: bool = false
var _hulks: Array[HulkDef] = []
## The defs as Main gave them, before upgrades.
var _base_mothership: MothershipDef
var _base_player: PlayerDef
var _base_pod: PodDef

@onready var _panes: Array[Control] = [$LoadUp, $Crew, $HomeAgain]
@onready var _buttons: Array[Button] = [$Top/LoadUpButton, $Top/CrewButton]
@onready var _count: Label = NpcRow.count_chip($Top/CrewButton)
@onready var _focus: KeyFocus = $Focus
@onready var _bits: Label = $Top/Bits
@onready var _sign: CompanySign = $Top/Sign
@onready var _altar_name: Label = $Top/Altar
@onready var _backdrop: HullBackdrop = $Backdrop


func _ready() -> void:
	_base_mothership = mothership_def
	_base_player = player_def
	_base_pod = pod_def
	loadout = Loadout.default_for(profile, mothership_def, player_def)
	_apply_upgrades()
	deeds = ShipDeeds.new(self)
	for k: int in _buttons.size():
		_buttons[k].pressed.connect(show_place.bind(k))
	_count.position = Vector2(94, 3)
	_focus.root = self
	loadout.cart.refill(profile.last_kit)
	var tidied: bool = profile.stash.tidy(catalog)
	var moved: Array[PodSlot] = ClaimRules.settle(profile, catalog)
	hulks_moved_on()
	for pane: Control in _panes:
		pane.call("setup", self)
	if not moved.is_empty():
		crew().note_claims(moved)
	if _stock_shops() or tidied or not moved.is_empty():
		profile_changed.emit()
	show_place(Place.HOME if report != null else Place.LOAD_UP, false)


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
	return _panes[Place.LOAD_UP] as LoadUp


func crew() -> Crew:
	return _panes[Place.CREW] as Crew


func home_again() -> HomeAgain:
	return _panes[Place.HOME] as HomeAgain


func place_button(index: int) -> Button:
	return _buttons[index]


## How many things can be finished on CREW now.
func crew_count() -> int:
	return int(_count.text) if _count.visible else 0


func focus() -> KeyFocus:
	return _focus


## Shows a place; `cue` plays the click.
func show_place(index: int, cue: bool = true) -> void:
	place = index as Place
	_focus.clear()
	for k: int in _panes.size():
		_panes[k].visible = k == index
	for k: int in _buttons.size():
		_buttons[k].set_pressed_no_signal(k == index)
		_buttons[k].visible = place != Place.HOME
	if cue:
		play(&"ui_select")
	refresh()
	show_sign(crew().npc_id if place == Place.CREW else "")


## The sign and backdrop of an NPC's department, or this place's own ("").
## Mother Umbra has no sign: the company never went in there.
func show_sign(npc_id: String) -> void:
	_backdrop.show_department(npc_id)
	var own: String = "LOAD UP"
	if place == Place.HOME and report != null:
		own = report.sign_text()
	var about: Array = UiStyle.SIGNS.get(npc_id, [0, own, ""])
	var unsigned: bool = npc_id == RitualDef.KEEPER
	_sign.visible = not unsigned
	_altar_name.visible = unsigned
	if unsigned or (_sign.title == about[1] and _sign.aisle == about[0]):
		return
	_sign.aisle = about[0]
	_sign.title = about[1]
	_sign.accent = UiStyle.BRAND if npc_id.is_empty() else UiStyle.department(npc_id)
	_sign.size = _sign.get_combined_minimum_size()
	UiMotion.slap(_sign, Vector2(-12, 0))


## Redraws the top bar and the open place.
func refresh() -> void:
	if _stock_shops():
		profile_changed.emit()
	loadout.set_pool(profile.bit_pool.bits)
	_bits.text = group(profile.bit_pool.bits)
	var count: int = deeds.crew_news().total()
	_count.visible = count > 0
	_count.text = str(count)
	_panes[place].call("refresh")


## Something changed the profile: autosave (Main) and redraw. `stash_moved` when
## stash slots came or went, so the stash grid is laid out again.
func changed(stash_moved: bool = false) -> void:
	if stash_moved:
		load_up().rebuild()
	_stock_shops()
	profile_changed.emit()
	_apply_upgrades()
	refresh()


## After a sale freed stash room: claims move in (D6).
func settle_claims() -> void:
	var moved: Array[PodSlot] = ClaimRules.settle(profile, catalog)
	if not moved.is_empty():
		crew().note_claims(moved)
		load_up().rebuild()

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


## Where LAUNCH goes: the hulk picked or flown to last while it is on offer,
## else the easiest one.
func hulk() -> HulkDef:
	var easiest: HulkDef = null
	for each: HulkDef in _hulks:
		if each.level_seed == profile.last_hulk:
			return each
		if easiest == null or each.danger < easiest.danger:
			easiest = each
	return easiest


## The hulk picked or flown to last is no longer on offer.
func hulk_left() -> bool:
	return profile.last_hulk != 0 and (hulk() == null or hulk().level_seed != profile.last_hulk)


func pick_hulk(to: HulkDef) -> void:
	profile.last_hulk = to.level_seed


func now() -> int:
	return int(now_source.call())


func cannon() -> CannonScreen:
	return _cannon


## LAUNCH: refused (kit_deny) if the cart costs more than the pool, so
## you never charge the cannon for nothing; otherwise push in and open it.
func enter_cannon() -> void:
	if _cannon != null or _altar != null or _pushing:
		return
	if loadout.cost() > profile.bit_pool.bits:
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
	scale = Vector2.ONE
	modulate = Color.WHITE
	_cannon = (load(CANNON_SCENE) as PackedScene).instantiate()
	_cannon.capture_mouse = capture_cannon_mouse
	_cannon.cue_at = cue_at
	_cannon.open(cannon_def, content, offer_source.call())
	_cannon.face(hulk())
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


func _set_mothership_shown(shown: bool) -> void:
	_focus.clear()
	($Top as CanvasItem).visible = shown
	for k: int in _panes.size():
		_panes[k].visible = shown and k == place


func _on_cannon_fired(at: HulkDef) -> void:
	play(&"ship_launch")
	pick_hulk(at)
	launch_requested.emit(loadout, at)


## RITUAL: the altar over the mothership, or kit_deny before Mother Umbra has
## opened it.
func open_altar() -> void:
	if is_modal_open():
		return
	if not RitualRules.can_do_minor(profile, ritual_def, progression):
		play(&"kit_deny")
		return
	play(&"altar_open")
	_altar = (load(ALTAR_SCENE) as PackedScene).instantiate()
	_altar.open(self)
	_altar.closed.connect(close_altar)
	_set_mothership_shown(false)
	add_child(_altar)


func altar() -> AltarScreen:
	return _altar


func close_altar() -> void:
	if _altar == null:
		return
	_altar.queue_free()
	_altar = null
	play(&"ui_select")
	_set_mothership_shown(true)
	hulks_moved_on()
	refresh()


func is_modal_open() -> bool:
	if _cannon != null or _altar != null or _pushing:
		return true
	return bool(_panes[place].call("is_modal_open"))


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
func _unhandled_input(event: InputEvent) -> void:
	if _cannon != null or _altar != null or _pushing:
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
		if is_modal_open() or not _focus.press():
			_panes[place].call("confirm")
		return true
	if is_modal_open():
		return false
	for way: StringName in WAYS:
		if event.is_action_pressed(way, true):
			_focus.step(WAYS[way])
			return true
	for k: int in PLACE_ACTIONS.size():
		if event.is_action_pressed(PLACE_ACTIONS[k]) and place != Place.HOME:
			show_place(k)
			return true
	return false


## Esc: the frame, then what is open or picked, then LOAD UP, then the title.
func _step_back() -> void:
	if _focus.is_on():
		_focus.clear()
	elif bool(_panes[place].call("step_back")):
		return
	elif place != Place.LOAD_UP:
		show_place(Place.LOAD_UP)
	else:
		play(&"ui_select")
		back_requested.emit()
