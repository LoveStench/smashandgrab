class_name TrackingBox
extends Panel
## What you track, always in the corner of CREW: its parts, how many you have of
## each, and what is short in red.

const HELP := "Press TRACK on a recipe or an upgrade. One at a time."

var _box: VBoxContainer


func _ready() -> void:
	_box = VBoxContainer.new()
	_box.position = Vector2(12, 8)
	_box.size = size - Vector2(24, 16)
	_box.add_theme_constant_override("separation", 0)
	add_child(_box)


func show_tracked(tracked: Tracking, profile: Profile, catalog: ItemCatalog) -> void:
	ScreenParts.clear(_box)
	if tracked == null:
		ScreenParts.label(_box, HELP, UiStyle.MUTE, true)
		return
	ScreenParts.label(_box, "TRACKING", UiStyle.BRAND)
	var title: Label = ScreenParts.styled(_box, tracked.title.to_upper(), &"TitleS")
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for part: String in tracked.parts:
		_line(catalog.item(part).name, profile.stash.count_of(part), int(tracked.parts[part]))
	if tracked.bits > 0:
		_line("Bits", profile.bit_pool.bits, tracked.bits)


func _line(what: String, have: int, wanted: int) -> void:
	var line: HBoxContainer = ScreenParts.row(_box)
	var colour: Color = UiStyle.PAPER if have >= wanted else UiStyle.WARN_TEXT
	var name: Label = ScreenParts.label(line, what, colour)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ScreenParts.label(line, "%d/%d" % [mini(have, wanted), wanted], colour)


func text() -> String:
	var words := PackedStringArray()
	for label: Node in _box.find_children("*", "Label", true, false):
		words.append((label as Label).text)
	return "\n".join(words)
