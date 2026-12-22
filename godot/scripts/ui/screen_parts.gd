class_name ScreenParts
extends RefCounted
## Small labels, buttons and panels for the screens built in code (COMMS lists,
## the cannon's buff rack).

const CARD := Color("12141a")


static func label(
	parent: Node,
	text: String,
	colour: Color,
	font_size: int = 12,
	wrap: bool = false,
) -> Label:
	var made := Label.new()
	made.text = text
	made.add_theme_color_override("font_color", colour)
	made.add_theme_font_size_override("font_size", font_size)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(made)
	return made


static func button(parent: Node, text: String, pressed: Callable) -> Button:
	var made := Button.new()
	made.text = text
	made.focus_mode = Control.FOCUS_NONE
	made.pressed.connect(pressed)
	parent.add_child(made)
	return made


## A bordered card holding a VBoxContainer; returns the container.
static func card(parent: Node, edge: Color) -> VBoxContainer:
	var panel := PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = CARD
	back.border_color = edge
	back.set_border_width_all(1)
	back.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", back)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	return box


static func row(parent: Node, gap: int = 6) -> HBoxContainer:
	var made := HBoxContainer.new()
	made.add_theme_constant_override("separation", gap)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(made)
	return made


## Frees every child now, so a rebuilt list never shows both.
static func clear(parent: Node) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
