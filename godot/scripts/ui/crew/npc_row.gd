class_name NpcRow
extends Button
## One of the crew in the list on CREW: a strip in their department's colour,
## their name, what they have for you, and a teal count of what can be finished
## with them now.

const SIZE := Vector2(232, 56)

var _status: Label
var _count: Label


func setup(npc: NpcDef, npc_id: String) -> void:
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = SIZE
	size = SIZE
	_style(UiStyle.WAX if npc_id == RitualDef.KEEPER else UiStyle.department(npc_id))
	var title: String = npc.name.to_upper().trim_prefix("CHIEF ")
	ScreenParts.styled(self, title, &"TitleS").position = Vector2(14, 7)
	_status = ScreenParts.label(self, "", UiStyle.MUTE)
	_status.position = Vector2(14, 30)
	_count = count_chip(self)
	_count.position = Vector2(SIZE.x - 26, 6)


## The teal number: how many things can be finished now.
static func count_chip(parent: Node) -> Label:
	var made: Label = ScreenParts.chip(parent, "", UiStyle.QUEST)
	made.custom_minimum_size = Vector2(20, 20)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.hide()
	return made


## A plate with the department's accent down its edge; the one picked has a
## yellow edge all round.
func _style(accent: Color) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var picked: bool = state.contains("pressed")
		var box: StyleBoxFlat = HulkCard._face(state)
		if not picked:
			box.border_color = accent
			box.border_width_left = 5
		add_theme_stylebox_override(state, box)


func show_status(words: String, colour: Color, count: int) -> void:
	_status.text = words
	_status.add_theme_color_override("font_color", colour)
	_count.visible = count > 0
	_count.text = str(count)


func status() -> String:
	return _status.text


func count() -> int:
	return int(_count.text) if _count.visible else 0
