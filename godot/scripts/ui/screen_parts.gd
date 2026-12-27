class_name ScreenParts
extends RefCounted
## Small labels, buttons and panels for the screens built in code (COMMS lists,
## the cannon's buff rack). Looks come from the theme (docs/ui-style.md).


static func label(
	parent: Node,
	text: String,
	colour: Color = UiStyle.PAPER,
	wrap: bool = false,
) -> Label:
	var made := Label.new()
	made.text = text
	made.add_theme_color_override("font_color", colour)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(made)
	return made


## A label in one of the theme's own types (TitleS, PaperText, QuestTitle...).
static func styled(parent: Node, text: String, kind: StringName, wrap: bool = false) -> Label:
	var made := Label.new()
	made.text = text
	made.theme_type_variation = kind
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(made)
	return made


## A word on a block of colour: a rarity, a difficulty, QUEST. The colour says
## it at a glance and the word says it for sure.
static func chip(parent: Node, text: String, colour: Color) -> Label:
	var made: Label = styled(parent, text, &"PaperText")
	paint_chip(made, colour)
	made.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return made


## Dark words on a light block and light words on a dark one.
static func paint_chip(made: Label, colour: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.anti_aliasing = false
	box.content_margin_left = 5.0
	box.content_margin_right = 5.0
	made.add_theme_stylebox_override("normal", box)
	var dark: float = UiStyle.contrast(UiStyle.INK, colour)
	var light: float = UiStyle.contrast(Color.WHITE, colour)
	made.add_theme_color_override("font_color", UiStyle.INK if dark >= light else Color.WHITE)


static func button(
	parent: Node,
	text: String,
	pressed: Callable,
	kind: StringName = &"",
) -> Button:
	var made := Button.new()
	made.text = text
	made.theme_type_variation = kind
	made.focus_mode = Control.FOCUS_NONE
	made.pressed.connect(pressed)
	parent.add_child(made)
	return made


## A plate with a coloured strip down its left edge, holding a VBoxContainer;
## returns the container.
static func card(parent: Node, edge: Color, fill: Color = UiStyle.PLATE) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", strip_box(edge, fill))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", UiStyle.GAP_S)
	panel.add_child(box)
	return box


static func strip_box(edge: Color, fill: Color = UiStyle.PLATE) -> StyleBoxFlat:
	var back := StyleBoxFlat.new()
	back.bg_color = fill
	back.border_color = edge
	back.border_width_left = 4
	back.anti_aliasing = false
	back.set_content_margin_all(UiStyle.GAP_M)
	back.content_margin_left = 14.0
	return back


## A keyboard-driven button: the one the keys are on is the bright one, with a
## ">" in front so it never rests on colour alone. `danger` gets the stripes.
static func paint_choice(made: Button, text: String, lit: bool, danger: bool) -> void:
	made.text = ("> " if lit else "") + text
	if danger:
		made.theme_type_variation = &"DangerButton"
	else:
		made.theme_type_variation = &"PrimarySmall" if lit else &""


static func row(parent: Node, gap: int = UiStyle.GAP_M) -> HBoxContainer:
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
