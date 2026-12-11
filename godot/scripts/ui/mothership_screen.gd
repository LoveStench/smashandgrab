class_name MothershipScreen
extends Control
## The mothership (Stage 5 steps 5-6; DESIGN §6, §7, §9; mockup in
## docs/plans/stage-05-steps5-7-plan.html): a top bar (slot, bit pool, stash,
## runs) and four tabs, LOADOUT, STASH, COMMS and LAUNCH, each its own scene.
## Keys (Draft 32, D1): 1-4 switch tabs, Esc goes to the title (everything is
## already saved). Opening it settles the claim queue (D6). Every change a tab
## makes to the profile (equip, recycle, hand-in, claims) emits
## profile_changed, and Main autosaves (S1). The supply cart is not part of
## the profile and resets every time the screen opens (D4). Placeholder UI.

signal profile_changed
signal launch_requested(loadout: Loadout, hulk_index: int)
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
const INK := Color("ebe7de")
const MUTE := Color("a29e95")
const FAINT := Color("6f6c66")
const TEAL := Color("35d6a9")
const VIOLET := Color("c9a7ff")
const GOLD := Rarity.QUEST_COLOR
const AMBER := Color("ffb04a")
const DANGER := Color("ff8f8f")

var profile: Profile
var catalog: ItemCatalog
var content: LevelContent
var mothership_def: MothershipDef
var player_def: PlayerDef
var pod_def: PodDef
var offer: Array[HulkDef] = []
var cue_at := Vector2.ZERO
## What the next launch takes; new each time the screen opens (D4).
var loadout: Loadout
var tab: Tab = Tab.LOADOUT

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
@onready var _slot: Label = $Top/Bar/Slot
@onready var _bits: Label = $Top/Bar/Bits
@onready var _stash: Label = $Top/Bar/Stash
@onready var _runs: Label = $Top/Bar/Runs
@onready var _comms_dot: Control = $Tabs/List/Comms/Dot


func _ready() -> void:
	loadout = Loadout.default_for(profile, mothership_def, player_def)
	for k: int in _tab_buttons.size():
		_tab_buttons[k].pressed.connect(show_tab.bind(k))
		_tab_buttons[k].focus_mode = Control.FOCUS_NONE
	var moved: Array[PodSlot] = ClaimRules.settle(profile)
	for pane: Control in _panes:
		pane.call("setup", self)
	if not moved.is_empty():
		comms_tab().note_claims(moved)
		profile_changed.emit()
	show_tab(Tab.LOADOUT, false)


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


## Redraws the top bar, the COMMS dot and the open tab.
func refresh() -> void:
	loadout.cart.bits = profile.bit_pool.bits
	_slot.text = "SLOT %d" % profile.slot
	_bits.text = "BIT POOL %s" % group(profile.bit_pool.bits)
	_stash.text = "STASH %d/%d" % [profile.stash.used(), profile.stash.capacity]
	_stash.add_theme_color_override(
		"font_color",
		DANGER if profile.stash.is_over_capacity() else MUTE,
	)
	_runs.text = "RUNS %d · HOME %d" % [profile.runs, profile.extracted]
	_comms_dot.visible = comms_tab().has_news()
	_panes[tab].call("refresh")


## A tab changed the profile: autosave (Main) and redraw. `stash_moved` when
## stash slots came or went, so the stash grid is rebuilt.
func changed(stash_moved: bool = false) -> void:
	if stash_moved:
		stash_tab().rebuild()
	profile_changed.emit()
	refresh()


## After a recycle freed stash room: claims move in (D6).
func settle_claims() -> void:
	var moved: Array[PodSlot] = ClaimRules.settle(profile)
	if not moved.is_empty():
		comms_tab().note_claims(moved)
		stash_tab().rebuild()


func request_launch() -> void:
	if loadout.cart.cost() > profile.bit_pool.bits:
		play(&"kit_deny")
		return
	play(&"ship_launch")
	launch_requested.emit(loadout, launch_tab().cards().selected)


func is_modal_open() -> bool:
	return bool(_panes[tab].call("is_modal_open"))


func play(id: StringName) -> void:
	CueBus.play(id, cue_at)


## The shown name of an item (its id upper-cased if unknown).
func item_name(item_id: String) -> String:
	var def: ItemDef = catalog.item(item_id)
	return (def.name if def != null else item_id).to_upper()


func rarity_color(item_id: String) -> Color:
	var def: ItemDef = catalog.item(item_id)
	return Rarity.color(def.tier) if def != null else MUTE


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
