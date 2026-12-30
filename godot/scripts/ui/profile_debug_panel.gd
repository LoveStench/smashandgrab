class_name ProfileDebugPanel
extends CanvasLayer
## Dev panel (F9 on the mothership): ready-made profiles, one quick save and
## load of the whole profile, quest states, bits and items. Built in code;
## each button changes the profile and reports it, and Main saves and redraws
## the mothership.

signal profile_set(profile: Profile, note: String)

const STATE_PATH := "user://debug_profile.json"
const BIT_STEP := 1000
const COMPONENTS := 5
const PARTS := 3
## Room for the longest title of a line.
const TITLE_WIDE := 140.0

## Where the quick save goes (tests point it at a scratch folder).
var state_path: String = STATE_PATH

var _profile: Profile
var _catalog: ItemCatalog
var _quests: Dictionary[String, QuestDef] = { }
var _box: VBoxContainer
var _status: Label


func setup(profile: Profile, catalog: ItemCatalog, quests: Dictionary[String, QuestDef]) -> void:
	_profile = profile
	_catalog = catalog
	_quests = quests
	name = "ProfileDebug"
	layer = 20
	visible = false


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(100, 4)
	panel.custom_minimum_size = Vector2(760, 0)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.05, 0.055, 0.07, 0.97)
	back.border_color = Color("ffb04a")
	back.set_border_width_all(2)
	back.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", back)
	add_child(panel)
	_box = VBoxContainer.new()
	panel.add_child(_box)
	_label("DEBUG PROFILE  (F9 or Esc closes)")
	_build_profiles()
	_build_quests()
	_build_items()
	_build_rituals()
	_status = _label("Changes are saved to this slot at once")


## Opens the panel showing what was just done.
func open(note: String) -> void:
	visible = true
	_status.text = note


func status_text() -> String:
	return _status.text


## Presses the button called `text` (tests). False if there is none.
func press(text: String) -> bool:
	for found: Node in _box.find_children("*", "Button", true, false):
		if (found as Button).text == text:
			(found as Button).pressed.emit()
			return true
	return false


func _input(event: InputEvent) -> void:
	var closing: bool = visible and event.is_action_pressed("ui_cancel")
	if closing or (DevTools.on and event.is_action_pressed("debug_profile")):
		visible = not visible
		get_viewport().set_input_as_handled()


func _build_profiles() -> void:
	var row: HFlowContainer = _row("START FROM")
	for preset: DevProfileDef in GameData.dev_profiles():
		_button(
			row,
			preset.name,
			func() -> void:
				ProfileDebug.apply_preset(_profile, preset, _catalog, Session.progression())
				_done("Profile set to %s" % preset.name),
		)
	row = _row("SNAPSHOT")
	_button(row, "QUICK SAVE", _quick_save)
	_button(row, "QUICK LOAD", _quick_load)
	_build_first_run()


## The first run from the start (an empty new game), or its lessons off.
func _build_first_run() -> void:
	var row: HFlowContainer = _row("FIRST RUN")
	_button(
		row,
		"START IT",
		func() -> void:
			ProfileDebug.start_first_run(_profile, _catalog, Session.progression())
			_done("A new game with the lessons"),
	)
	_button(
		row,
		"LESSONS: %s" % ("ON" if _profile.lessons_on else "OFF"),
		func() -> void:
			_profile.lessons_on = not _profile.lessons_on
			_done("Lessons %s" % ("on" if _profile.lessons_on else "off")),
	)
	_button(
		row,
		"UMBRA: %s" % ("ABOARD" if _profile.umbra_here else "AWAY"),
		func() -> void:
			_profile.umbra_here = not _profile.umbra_here
			_done("Mother Umbra is %s" % ("aboard" if _profile.umbra_here else "away")),
	)
	var crew: String = "%d/5" % _profile.crew.size() if _profile.crew_round else "ALL"
	_button(
		row,
		"NEXT PERSON: %s" % crew,
		func() -> void:
			var came: bool = _profile.crew_round and Arrivals.bring_next(_profile, _catalog)
			_done("%s came aboard" % _profile.crew.back() if came else "Nobody can come now"),
	)


func _build_quests() -> void:
	for quest: QuestDef in _quests.values():
		var row: HFlowContainer = _row(quest.name.to_upper())
		var state: String = QuestRules.state_of(_profile, quest)
		_button(
			row,
			"STATE: %s" % state.to_upper(),
			func() -> void:
				_done("%s is now %s" % [quest.name, ProfileDebug.step_quest(_profile, quest)]),
		)
		_button(
			row,
			"GIVE BOUNTY ITEM",
			func() -> void:
				ProfileDebug.add_item(_profile, quest.item, 1, _catalog)
				_done("Bounty item in the stash"),
		)


func _build_items() -> void:
	_button(
		_row("SIDE BOUNTIES"),
		"MEET ACCEPTED",
		func() -> void:
			var met: int = ProfileDebug.meet_quests(_profile, Session.progression())
			_done("%d side bounties ready to hand in" % met),
	)
	var row: HFlowContainer = _row("BITS AND ITEMS")
	_button(
		row,
		"+%d BITS" % BIT_STEP,
		func() -> void:
			_profile.bit_pool.add(BIT_STEP)
			_done("%d bits" % _profile.bit_pool.bits),
	)
	_button(
		row,
		"ALL GUNS",
		func() -> void:
			ProfileDebug.add_kind(_profile, "weapon", 1, _catalog)
			_done("One of every gun in the stash"),
	)
	_button(
		row,
		"ALL GEAR",
		func() -> void:
			ProfileDebug.add_kind(_profile, "gear", 1, _catalog)
			_done("One of every piece of gear in the stash"),
	)
	_button(
		row,
		"ALL MODS",
		func() -> void:
			ProfileDebug.add_kind(_profile, "mod", 1, _catalog)
			_done("One of every mod in the stash"),
	)
	_button(
		row,
		"%d OF EACH COMPONENT" % COMPONENTS,
		func() -> void:
			ProfileDebug.add_kind(_profile, "component", COMPONENTS, _catalog)
			_done("Components in the stash"),
	)
	_button(
		row,
		"EMPTY STASH",
		func() -> void:
			_profile.stash.clear()
			_done("Stash emptied"),
	)


func _build_rituals() -> void:
	var row: HFlowContainer = _row("RITUALS")
	_button(
		row,
		"LEVEL: %d" % _profile.ritual_level,
		func() -> void:
			var top: int = Session.rituals().max_level()
			ProfileDebug.set_ritual_level(_profile, (_profile.ritual_level + 1) % (top + 1))
			_done("Ritual level %d" % _profile.ritual_level),
	)
	_button(
		row,
		"%d OF EACH PART" % PARTS,
		func() -> void:
			ProfileDebug.add_kind(_profile, "monster_part", PARTS, _catalog)
			_done("Monster parts in the stash"),
	)


func _quick_save() -> void:
	var saved: bool = ProfileDebug.save_state(_profile, state_path)
	_status.text = "Snapshot saved" if saved else "Snapshot could not be written"


func _quick_load() -> void:
	var loaded: Profile = ProfileDebug.load_state(state_path, _profile.slot, _catalog)
	if loaded == null:
		_status.text = "No snapshot to load"
		return
	_profile = loaded
	_done("Snapshot loaded")


func _done(note: String) -> void:
	profile_set.emit(_profile, note)


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	_box.add_child(label)
	return label


## A line of buttons with its title on the left, so every line fits the screen.
func _row(title: String) -> HFlowContainer:
	var line := HBoxContainer.new()
	_box.add_child(line)
	var label := Label.new()
	label.text = title
	label.modulate = Color("ffb04a")
	label.custom_minimum_size.x = TITLE_WIDE
	line.add_child(label)
	var row := HFlowContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(row)
	return row


func _button(row: HFlowContainer, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	row.add_child(button)
