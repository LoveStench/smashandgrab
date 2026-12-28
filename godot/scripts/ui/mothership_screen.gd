class_name MothershipScreen
extends Control
## The mothership (Stage 5 steps 5-6; DESIGN §6, §7, §9; mockup in
## docs/plans/stage-05-steps5-7-plan.html; look: docs/ui-style.md): the sign,
## four tabs (LOADOUT, STASH, COMMS and LAUNCH, each its own scene) and your
## bits along the top; slot, stash and runs at the foot. On COMMS the sign and
## the backdrop are those of the department shown.
## Keys (Draft 32, D1): 1-4 switch tabs, Esc goes to the title (everything is
## already saved). Opening it settles the claim queue (D6). Every change a tab
## makes to the profile (equip, buy, sell, hand-in, claims) emits
## profile_changed, and Main autosaves (S1). The supply cart is not part of
## the profile and resets every time the screen opens (D4).
## Stage 7a: LAUNCH's ENTER SHIP pushes in and opens the cannon over the
## screen; the cannon firing at a hulk emits launch_requested with it, and
## Esc in the cannon comes back here. RITUAL opens the altar the same way
## (Draft 59).

signal profile_changed
signal launch_requested(loadout: Loadout, hulk: HulkDef)
signal back_requested

enum Tab {
	LOADOUT,
	STASH,
	COMMS,
	LAUNCH,
}

const TAB_ACTIONS: Array[StringName] = [
	&"mothership_tab_1",
	&"mothership_tab_2",
	&"mothership_tab_3",
	&"mothership_tab_4",
]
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
var tab: Tab = Tab.LOADOUT

var _cannon: CannonScreen
var _altar: AltarScreen
var _pushing: bool = false
## The defs as Main gave them, before upgrades.
var _base_mothership: MothershipDef
var _base_player: PlayerDef
var _base_pod: PodDef

@onready var _tab_buttons: Array[Button] = [
	$Tabs/List/Loadout,
	$Tabs/List/Stash,
	$Tabs/List/Comms,
	$Tabs/List/Launch,
]
@onready var _panes: Array[Control] = [
	$Panes/LoadoutTab,
	$Panes/StashTab,
	$Panes/CommsTab,
	$Panes/LaunchTab,
]
@onready var _slot: Label = $Foot/Slot
@onready var _bits: Label = $Top/Bits
@onready var _stash: Label = $Foot/Stash
@onready var _runs: Label = $Foot/Runs
@onready var _sign: CompanySign = $Top/Sign
@onready var _altar_name: Label = $Top/Altar
@onready var _backdrop: HullBackdrop = $Backdrop
@onready var _comms_dot: Control = $Tabs/List/Comms/Dot


func _ready() -> void:
	_base_mothership = mothership_def
	_base_player = player_def
	_base_pod = pod_def
	loadout = Loadout.default_for(profile, mothership_def, player_def)
	_apply_upgrades()
	for k: int in _tab_buttons.size():
		_tab_buttons[k].pressed.connect(show_tab.bind(k))
		_tab_buttons[k].focus_mode = Control.FOCUS_NONE
	loadout.cart.refill(profile.last_kit)
	var tidied: bool = profile.stash.tidy(catalog)
	var moved: Array[PodSlot] = ClaimRules.settle(profile, catalog)
	for pane: Control in _panes:
		pane.call("setup", self)
	if not moved.is_empty():
		comms_tab().note_claims(moved)
	if _stock_shops() or tidied or not moved.is_empty():
		profile_changed.emit()
	show_tab(Tab.LOADOUT, false)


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


func loadout_tab() -> LoadoutTab:
	return _panes[Tab.LOADOUT] as LoadoutTab


func stash_tab() -> StashTab:
	return _panes[Tab.STASH] as StashTab


func comms_tab() -> CommsTab:
	return _panes[Tab.COMMS] as CommsTab


func launch_tab() -> LaunchTab:
	return _panes[Tab.LAUNCH] as LaunchTab


func tab_button(index: int) -> Button:
	return _tab_buttons[index]


## Shows tab `index`; `cue` plays the click.
func show_tab(index: int, cue: bool = true) -> void:
	tab = index as Tab
	for k: int in _panes.size():
		_panes[k].visible = k == index
		_tab_buttons[k].set_pressed_no_signal(k == index)
	if cue:
		play(&"ui_select")
	refresh()
	show_sign(comms_tab().npc_id if tab == Tab.COMMS else "")


## The sign and backdrop of an NPC's department, or the mothership's own ("").
## Mother Umbra has no sign: the company never went in there.
func show_sign(npc_id: String) -> void:
	_backdrop.show_department(npc_id)
	var about: Array = UiStyle.SIGNS.get(npc_id, [0, "MOTHERSHIP", ""])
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


## Redraws the top bar, the COMMS dot and the open tab.
func refresh() -> void:
	if _stock_shops():
		profile_changed.emit()
	loadout.set_pool(profile.bit_pool.bits)
	_slot.text = "SLOT %d" % profile.slot
	_bits.text = group(profile.bit_pool.bits)
	_stash.text = "STASH %d/%d" % [profile.stash.used(), profile.stash.capacity]
	_stash.theme_type_variation = (&"WarnText" if profile.stash.is_over_capacity() else &"MuteText")
	_runs.text = "RUNS %d · HOME %d" % [profile.runs, profile.extracted]
	_comms_dot.visible = comms_tab().has_news()
	_panes[tab].call("refresh")


## A tab changed the profile: autosave (Main) and redraw. `stash_moved` when
## stash slots came or went, so the stash grid is rebuilt.
func changed(stash_moved: bool = false) -> void:
	if stash_moved:
		stash_tab().rebuild()
	_stock_shops()
	profile_changed.emit()
	_apply_upgrades()
	refresh()


## After a sale freed stash room: claims move in (D6).
func settle_claims() -> void:
	var moved: Array[PodSlot] = ClaimRules.settle(profile, catalog)
	if not moved.is_empty():
		comms_tab().note_claims(moved)
		stash_tab().rebuild()


func now() -> int:
	return int(now_source.call())


func cannon() -> CannonScreen:
	return _cannon


## ENTER SHIP: refused (kit_deny) if the cart costs more than the pool, so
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
	_cannon.progression = progression
	_cannon.upgrades = upgrades
	_cannon.loadout = loadout
	_cannon.bits = profile.bit_pool.bits
	_cannon.event_seconds_left = OfferRules.event_seconds_left(profile, offer_def, now())
	_cannon.fired.connect(_on_cannon_fired)
	_cannon.closed.connect(close_cannon)
	_set_mothership_shown(false)
	add_child(_cannon)


## Esc in the cannon: back to the LAUNCH tab.
func close_cannon() -> void:
	if _cannon == null:
		return
	_cannon.queue_free()
	_cannon = null
	_set_mothership_shown(true)
	refresh()


func _set_mothership_shown(shown: bool) -> void:
	for path: String in ["Top", "Tabs", "Panes", "Foot"]:
		(get_node(path) as CanvasItem).visible = shown


func _on_cannon_fired(hulk: HulkDef) -> void:
	play(&"ship_launch")
	launch_requested.emit(loadout, hulk)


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
	refresh()


func is_modal_open() -> bool:
	if _cannon != null or _altar != null or _pushing:
		return true
	return bool(_panes[tab].call("is_modal_open"))


func play(id: StringName) -> void:
	CueBus.play(id, cue_at)


## The shown name of an item (its id upper-cased if unknown).
func item_name(item_id: String) -> String:
	var def: ItemDef = catalog.item(item_id)
	return (def.name if def != null else item_id).to_upper()


func rarity_color(item_id: String) -> Color:
	var def: ItemDef = catalog.item(item_id)
	return Rarity.color(def.tier) if def != null else UiStyle.MUTE


## 1240 -> "1,240".
static func group(value: int) -> String:
	var digits: String = str(absi(value))
	var out: String = ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out


func _unhandled_input(event: InputEvent) -> void:
	if is_modal_open():
		return
	for k: int in TAB_ACTIONS.size():
		if event.is_action_pressed(TAB_ACTIONS[k]):
			show_tab(k)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		play(&"ui_select")
		back_requested.emit()
		get_viewport().set_input_as_handled()
