class_name NpcRow
extends Button
## One NPC in the COMMS list: portrait, name and role, a teal badge while they
## have something for you, and an EPIC chip while their shop has one.

const HEIGHT := 50.0
const PORTRAIT := 36.0

var _badge: ColorRect
var _epic: Label


func setup(npc: NpcDef, npc_id: String) -> void:
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(0, HEIGHT)
	_style(UiStyle.department(npc_id))
	var portrait := NpcPortrait.new()
	portrait.initials = CommsTab.initials_of(npc.name)
	portrait.accent = UiStyle.department(npc_id)
	if npc_id == RitualDef.KEEPER:
		portrait.accent = UiStyle.WAX
	portrait.position = Vector2(10, (HEIGHT - PORTRAIT) * 0.5)
	portrait.size = Vector2(PORTRAIT, PORTRAIT)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait)
	_line(npc.name.to_upper(), UiStyle.PAPER, 6.0)
	_line(npc.title.get_slice(" · ", 0), UiStyle.MUTE, 24.0)
	_badge = ColorRect.new()
	_badge.color = UiStyle.QUEST
	_badge.size = Vector2(8, 8)
	_badge.position = Vector2(206, 6)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_badge)
	_badge.hide()
	_epic = ScreenParts.chip(self, "EPIC", Rarity.color(Rarity.EPIC))
	_epic.position = Vector2(176, 26)
	_epic.hide()


## A plate with the department's accent down its edge; the one picked has a
## yellow edge all round.
func _style(accent: Color) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var picked: bool = state.contains("pressed")
		var fill: Color = UiStyle.PLATE_HOVER if picked or state == "hover" else UiStyle.PLATE
		var box: StyleBoxFlat = ScreenParts.strip_box(accent, fill)
		if picked:
			box.border_color = UiStyle.BRAND
			box.set_border_width_all(2)
		add_theme_stylebox_override(state, box)


func set_badge(on: bool) -> void:
	_badge.visible = on


## Marks an NPC whose shop has an epic in it (Draft 60).
func set_epic(on: bool) -> void:
	_epic.visible = on


func has_epic() -> bool:
	return _epic.visible


func has_badge() -> bool:
	return _badge.visible


func _line(text_shown: String, colour: Color, top: float) -> void:
	var label: Label = ScreenParts.label(self, text_shown, colour)
	label.position = Vector2(PORTRAIT + 18.0, top)
