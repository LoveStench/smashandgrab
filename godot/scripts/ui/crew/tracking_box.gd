class_name TrackingBox
extends Panel
## What you track: its parts, how many you have of each, and what is short in red.
## A box on the MOTHERSHIP, and one line along the foot of a room (`across`).

const HELP := "Press TRACK on a recipe or an upgrade. One at a time."

@export var across: bool = false

var _box: BoxContainer


func _ready() -> void:
	_box = BoxContainer.new()
	_box.vertical = not across
	_box.position = Vector2(12, 8)
	_box.size = size - Vector2(24, 16)
	_box.add_theme_constant_override("separation", 20 if across else 0)
	add_child(_box)


func show_tracked(tracked: Tracking, profile: Profile, catalog: ItemCatalog) -> void:
	ScreenParts.clear(_box)
	if tracked == null:
		ScreenParts.label(_box, HELP, UiStyle.MUTE, true)
		return
	var head: HBoxContainer = ScreenParts.row(_box)
	ScreenParts.label(head, "TRACKING", UiStyle.BRAND)
	var title: Label = ScreenParts.styled(head, tracked.title.to_upper(), &"TitleS")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for part: String in tracked.parts:
		_line(catalog.item(part).name, profile.stash.count_of(part), int(tracked.parts[part]))
	if tracked.bits > 0:
		_line("Bits", profile.bit_pool.bits, tracked.bits)


func _line(what: String, have: int, wanted: int) -> void:
	var line: HBoxContainer = ScreenParts.row(_box)
	if across:
		line.size_flags_horizontal = Control.SIZE_SHRINK_END
	var colour: Color = UiStyle.PAPER if have >= wanted else UiStyle.WARN_TEXT
	var name: Label = ScreenParts.label(line, what, colour)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL if not across else Control.SIZE_FILL
	ScreenParts.label(line, "%d/%d" % [mini(have, wanted), wanted], colour)


func text() -> String:
	var words := PackedStringArray()
	for label: Node in _box.find_children("*", "Label", true, false):
		words.append((label as Label).text)
	return "\n".join(words)
