class_name KeyBinds
extends RefCounted
## Which key or mouse button does what (Draft 67). A binding is a short code:
## "K81" for a key (its place on the keyboard, so other layouts keep the shape)
## and "M1" for a mouse button. Two things can never share one: binding a key
## that is in use swaps the two. Pure; `apply` is the only part that touches
## the input map.

## What the player can change, in the order SETTINGS lists it. Move takes four.
const ROWS: Array[Array] = [
	["Move", "move_up", "move_left", "move_down", "move_right"],
	["Shoot", "fire"],
	["Slash", "melee"],
	["Dash", "dash"],
	["Weapon 1", "weapon_1"],
	["Weapon 2", "weapon_2"],
	["Next weapon", "weapon_next"],
	["Stim", "stim"],
	["Grenade", "grenade"],
	["Use", "interact"],
	["Map", "map"],
	["Pause", "pause"],
]
const MOUSE := {
	MOUSE_BUTTON_LEFT: "LEFT CLICK",
	MOUSE_BUTTON_RIGHT: "RIGHT CLICK",
	MOUSE_BUTTON_MIDDLE: "MIDDLE CLICK",
	MOUSE_BUTTON_WHEEL_UP: "WHEEL UP",
	MOUSE_BUTTON_WHEEL_DOWN: "WHEEL DOWN",
	MOUSE_BUTTON_XBUTTON1: "MOUSE 4",
	MOUSE_BUTTON_XBUTTON2: "MOUSE 5",
}

## Action -> code.
var codes: Dictionary[String, String] = { }


func _init() -> void:
	reset()


static func actions() -> PackedStringArray:
	var all := PackedStringArray()
	for row: Array in ROWS:
		for k: int in range(1, row.size()):
			all.append(row[k])
	return all


## The keys the project ships with.
func reset() -> void:
	for action: String in actions():
		codes[action] = _shipped(action)


static func _shipped(action: String) -> String:
	var found: Variant = ProjectSettings.get_setting("input/" + action)
	if found is Dictionary and not (found["events"] as Array).is_empty():
		return code_of(found["events"][0])
	return ""


## The code of a key or a mouse button, "" for anything else.
static func code_of(event: InputEvent) -> String:
	var key := event as InputEventKey
	if key != null:
		var place: int = key.physical_keycode if key.physical_keycode != 0 else key.keycode
		return "K%d" % place
	var click := event as InputEventMouseButton
	return "M%d" % click.button_index if click != null else ""


static func is_code(code: String) -> bool:
	return code.length() > 1 and code[0] in ["K", "M"] and code.substr(1).is_valid_int()


## Gives `action` the key `code`; whatever had it takes the old one.
func bind(action: String, code: String) -> void:
	if not is_code(code) or not codes.has(action):
		return
	for other: String in codes:
		if other != action and codes[other] == code:
			codes[other] = codes[action]
	codes[action] = code


## "Q", "SPACE", "LEFT CLICK".
static func name_of(code: String) -> String:
	if not is_code(code):
		return "NONE"
	var number: int = int(code.substr(1))
	if code[0] == "M":
		return MOUSE.get(number, "MOUSE %d" % number)
	var here: Key = number as Key
	if DisplayServer.get_name() != "headless":
		here = DisplayServer.keyboard_get_keycode_from_physical(number as Key)
	var words: String = OS.get_keycode_string(here if here != KEY_NONE else number as Key)
	return "ESC" if words == "Escape" else words.to_upper()


## What row `index` of ROWS shows: "W A S D", "SPACE".
func row_text(index: int) -> String:
	var names := PackedStringArray()
	for k: int in range(1, ROWS[index].size()):
		names.append(name_of(codes[ROWS[index][k]]))
	return " ".join(names)


## Puts the keys in the input map. What an action shipped with and is not
## listed here (the stick, the wheel up) is left alone.
func apply() -> void:
	for action: String in codes:
		if not InputMap.has_action(action):
			continue
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey or event is InputEventMouseButton:
				InputMap.action_erase_event(action, event)
		if is_code(codes[action]):
			InputMap.action_add_event(action, event_for(codes[action]))


static func event_for(code: String) -> InputEvent:
	if code[0] == "M":
		var click := InputEventMouseButton.new()
		click.button_index = int(code.substr(1)) as MouseButton
		return click
	var key := InputEventKey.new()
	key.physical_keycode = int(code.substr(1)) as Key
	return key
