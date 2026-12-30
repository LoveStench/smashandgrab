extends SceneTree
## Builds the UI fonts (godot/assets/fonts/*.res, from tools/fonts/*.ttf) and
## godot/resources/ui/brethren_theme.tres from UiStyle. Run after changing
## either; never edit the theme by hand:
##   godot --headless --path godot -s ../tools/gen_ui_theme.gd

const FONTS: Array[String] = ["bungee", "jersey_10", "jersey_15", "permanent_marker", "jacquard_24"]
const OUT := "res://resources/ui/brethren_theme.tres"

var _fonts: Dictionary = { }
var _theme := Theme.new()


func _init() -> void:
	for font_name: String in FONTS:
		_fonts[font_name] = _font(font_name)
	_theme.default_font = _fonts["jersey_10"]
	_theme.default_font_size = UiStyle.SMALL
	_labels()
	_buttons()
	_panels()
	_text_boxes()
	_bars()
	_tooltip()
	var failed: int = ResourceSaver.save(_theme, OUT)
	print("Wrote %s (%s)" % [OUT, error_string(failed)])
	quit(failed)


## Hard pixels: no smoothing, hinting or sub-pixel steps. No system fallback,
## so a missing glyph shows here and not only on someone else's PC.
func _font(font_name: String) -> FontFile:
	var source: String = ProjectSettings.globalize_path("res://").path_join(
		"../tools/fonts/%s.ttf" % font_name
	)
	var font := FontFile.new()
	font.data = FileAccess.get_file_as_bytes(source)
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	font.force_autohinter = false
	font.allow_system_fallback = false
	var path: String = "res://assets/fonts/%s.res" % font_name
	ResourceSaver.save(font, path)
	font.take_over_path(path)
	return font


func _labels() -> void:
	_theme.set_color(&"font_color", &"Label", UiStyle.PAPER)
	_label(&"MuteText", "jersey_10", UiStyle.SMALL, UiStyle.MUTE)
	_label(&"WarnText", "jersey_10", UiStyle.SMALL, UiStyle.WARN_TEXT)
	_label(&"PaperText", "jersey_10", UiStyle.SMALL, UiStyle.INK)
	_label(&"PaperMuteText", "jersey_10", UiStyle.SMALL, UiStyle.PAPER_MUTE)
	_label(&"LargeText", "jersey_15", UiStyle.LARGE, UiStyle.PAPER)
	_label(&"TapeText", "permanent_marker", UiStyle.NOTE, UiStyle.INK)
	_label(&"AltarTitle", "jacquard_24", UiStyle.ALTAR, UiStyle.WAX)
	_label(&"TitleS", "bungee", UiStyle.TITLE_S, UiStyle.PAPER)
	_label(&"TitleM", "bungee", UiStyle.TITLE_M, UiStyle.PAPER)
	_label(&"TitleL", "bungee", UiStyle.TITLE_L, UiStyle.PAPER)
	_label(&"TitleXL", "bungee", UiStyle.TITLE_XL, UiStyle.PAPER)
	_label(&"PaperTitleS", "bungee", UiStyle.TITLE_S, UiStyle.INK)
	_label(&"PaperTitleM", "bungee", UiStyle.TITLE_M, UiStyle.INK)
	_label(&"PaperTitleL", "bungee", UiStyle.TITLE_L, UiStyle.INK)
	_label(&"QuestTitle", "bungee", UiStyle.TITLE_S, UiStyle.QUEST)
	_label(&"BitsTitle", "bungee", UiStyle.TITLE_M, UiStyle.BITS)
	_hud_label(&"HudText", "jersey_10", UiStyle.SMALL, UiStyle.PAPER)
	_hud_label(&"HudMute", "jersey_10", UiStyle.SMALL, UiStyle.MUTE)
	_hud_label(&"HudTitle", "jersey_10", UiStyle.SMALL * 2, UiStyle.PAPER)
	_hud_label(&"HudCount", "jersey_10", UiStyle.SMALL * 3, RaidPalette.OXYGEN)
	_label(&"HudBits", "jersey_10", UiStyle.SMALL * 2, UiStyle.BITS)
	_label(&"StoneText", "jersey_10", UiStyle.SMALL, UiStyle.WAX)
	_label(&"StoneLarge", "jersey_15", UiStyle.LARGE, UiStyle.WAX)


func _label(kind: StringName, font_name: String, size: int, colour: Color) -> void:
	_theme.set_type_variation(kind, &"Label")
	_theme.set_font(&"font", kind, _fonts[font_name])
	_theme.set_font_size(&"font_size", kind, size)
	_theme.set_color(&"font_color", kind, colour)


func _buttons() -> void:
	_button(&"Button", UiStyle.TITLE_S, UiStyle.PAPER)
	_faces(
		&"Button",
		_raised(UiStyle.BUTTON, Color.BLACK),
		_raised(UiStyle.BUTTON_HOVER, Color.BLACK),
		_sunk(UiStyle.BUTTON),
	)
	_variation(&"PrimaryButton", UiStyle.TITLE_M, UiStyle.INK)
	_faces(
		&"PrimaryButton",
		_raised(UiStyle.BRAND, UiStyle.BRAND_LEDGE),
		_raised(UiStyle.BRAND_HOVER, UiStyle.BRAND_LEDGE),
		_sunk(UiStyle.BRAND),
	)
	_variation(&"PrimarySmall", UiStyle.TITLE_S, UiStyle.INK)
	_faces(
		&"PrimarySmall",
		_raised(UiStyle.BRAND, UiStyle.BRAND_LEDGE),
		_raised(UiStyle.BRAND_HOVER, UiStyle.BRAND_LEDGE),
		_sunk(UiStyle.BRAND),
	)
	_variation(&"BlockedButton", UiStyle.TITLE_M, UiStyle.BLOCKED_TEXT)
	_noted(&"PrimaryNote", UiStyle.TITLE_M)
	_noted(&"PrimaryLaunch", UiStyle.TITLE_L)
	_quiet_note()
	var blocked: StyleBoxFlat = _raised(UiStyle.BLOCKED, Color.BLACK)
	blocked.content_margin_bottom = 26.0
	_faces(&"BlockedButton", blocked, blocked, blocked)
	_variation(&"DangerButton", UiStyle.TITLE_S, Color.WHITE)
	_faces(
		&"DangerButton",
		_striped(UiStyle.INK),
		_striped(UiStyle.PLATE_HOVER),
		_striped(UiStyle.INK),
	)
	_tabs()
	_stone()
	_face()


## The bright button with room under its words for a second line.
func _noted(kind: StringName, size: int) -> void:
	_variation(kind, size, UiStyle.INK)
	var faces: Array[StyleBoxFlat] = [
		_raised(UiStyle.BRAND, UiStyle.BRAND_LEDGE),
		_raised(UiStyle.BRAND_HOVER, UiStyle.BRAND_LEDGE),
		_sunk(UiStyle.BRAND),
	]
	for face: StyleBoxFlat in faces:
		face.content_margin_bottom = 26.0
	_faces(kind, faces[0], faces[1], faces[2])


## A tab stays down while it is the open one: bone, ink letters. TabSmall is
## the same in the body font with no room round the words, for steppers and rows.
func _tabs() -> void:
	_tab(&"TabButton", "bungee", UiStyle.TITLE_S, 12.0, 6.0)
	_tab(&"TabSmall", "jersey_10", UiStyle.SMALL, 4.0, 0.0)
	_theme.set_stylebox(&"disabled", &"TabSmall", _flat(UiStyle.BLOCKED, 4.0, 0.0))


func _tab(kind: StringName, font: String, size: int, side: float, top: float) -> void:
	_variation(kind, size, UiStyle.PAPER)
	_theme.set_font(&"font", kind, _fonts[font])
	var on: StyleBoxFlat = _flat(UiStyle.BONE, side, top)
	_faces(kind, _flat(UiStyle.BUTTON, side, top), _flat(UiStyle.BUTTON_HOVER, side, top), on)
	_theme.set_stylebox(&"hover_pressed", kind, on)
	for state: String in [
		"font_pressed",
		"font_hover_pressed",
		"icon_pressed",
		"icon_hover_pressed",
	]:
		_theme.set_color(StringName(state + "_color"), kind, UiStyle.INK)


## The altar's buttons: cut stone, and dried blood for the one picked. No
## yellow; the company never went in there.
func _stone() -> void:
	for kind: StringName in [&"StoneButton", &"StoneTab"]:
		_variation(kind, UiStyle.SMALL, UiStyle.WAX)
		_theme.set_font(&"font", kind, _fonts["jersey_10"])
		var face: StyleBoxFlat = _cut(UiStyle.STONE, UiStyle.STONE_EDGE)
		var lit: StyleBoxFlat = _cut(UiStyle.STONE, UiStyle.WAX)
		var on: StyleBoxFlat = _cut(UiStyle.BLOOD, UiStyle.WAX)
		_faces(kind, face, lit, on)
		_theme.set_stylebox(&"hover_pressed", kind, on)
		_theme.set_stylebox(&"disabled", kind, _cut(UiStyle.VAULT, UiStyle.STONE))
		_theme.set_color(&"font_pressed_color", kind, UiStyle.PAPER)
		_theme.set_color(&"font_hover_pressed_color", kind, UiStyle.PAPER)
	# The one that does the ritual is the brightest thing in there.
	var deed: StyleBoxFlat = _cut(UiStyle.BLOOD, UiStyle.WAX)
	_faces(&"StoneButton", deed, _cut(UiStyle.BLOOD.lightened(0.12), UiStyle.PAPER), deed)
	_theme.set_stylebox(&"disabled", &"StoneButton", _cut(UiStyle.VAULT, UiStyle.STONE))
	_theme.set_color(&"font_color", &"StoneButton", UiStyle.PAPER)
	_theme.set_font(&"font", &"StoneButton", _fonts["jersey_15"])
	_theme.set_font_size(&"font_size", &"StoneButton", UiStyle.LARGE)


## A button drawn by its owner (FaceButton): no box, no margins.
func _face() -> void:
	_variation(&"FaceButton", UiStyle.TITLE_S, UiStyle.PAPER)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		_theme.set_stylebox(StringName(state), &"FaceButton", StyleBoxEmpty.new())


func _cut(fill: Color, edge: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = _flat(fill, 10.0, 5.0)
	box.border_color = edge
	box.set_border_width_all(1)
	return box


func _variation(kind: StringName, size: int, colour: Color) -> void:
	_theme.set_type_variation(kind, &"Button")
	_button(kind, size, colour)


func _button(kind: StringName, size: int, colour: Color) -> void:
	_theme.set_font(&"font", kind, _fonts["bungee"])
	_theme.set_font_size(&"font_size", kind, size)
	for state: String in ["", "_hover", "_pressed", "_hover_pressed", "_focus"]:
		_theme.set_color(StringName("font%s_color" % state), kind, colour)
	_theme.set_color(&"font_disabled_color", kind, UiStyle.BLOCKED_TEXT)


func _faces(kind: StringName, normal: StyleBox, hover: StyleBox, pressed: StyleBox) -> void:
	_theme.set_stylebox(&"normal", kind, normal)
	_theme.set_stylebox(&"hover", kind, hover)
	_theme.set_stylebox(&"pressed", kind, pressed)
	_theme.set_stylebox(&"disabled", kind, _raised(UiStyle.BLOCKED, Color.BLACK))
	_theme.set_stylebox(&"focus", kind, StyleBoxEmpty.new())
	if kind == &"BlockedButton":
		_theme.set_stylebox(&"disabled", kind, normal)


func _flat(fill: Color, side: float = 12.0, top: float = 6.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.anti_aliasing = false
	box.content_margin_left = side
	box.content_margin_right = side
	box.content_margin_top = top
	box.content_margin_bottom = top
	return box


## A face standing LEDGE px off the screen; its lower edge shows.
## A plain button with room under its words for a second line.
func _quiet_note() -> void:
	var kind := &"QuietNote"
	_variation(kind, UiStyle.TITLE_S, UiStyle.PAPER)
	var faces: Array[StyleBoxFlat] = [
		_raised(UiStyle.BUTTON, Color.BLACK),
		_raised(UiStyle.BUTTON_HOVER, Color.BLACK),
		_sunk(UiStyle.BUTTON),
	]
	for face: StyleBoxFlat in faces:
		face.content_margin_bottom = 26.0
	_faces(kind, faces[0], faces[1], faces[2])


func _raised(fill: Color, ledge: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = _flat(fill)
	box.border_color = ledge
	box.border_width_bottom = UiStyle.LEDGE
	box.content_margin_bottom += UiStyle.LEDGE
	return box


## The same face pushed down by LEDGE px.
func _sunk(fill: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = _flat(fill)
	box.expand_margin_top = -UiStyle.LEDGE
	box.content_margin_top += UiStyle.LEDGE
	return box


## Black with a yellow edge and hazard stripes on top: this destroys something.
func _striped(fill: Color) -> StyleBoxTexture:
	var image: Image = Image.create_empty(20, 16, false, Image.FORMAT_RGBA8)
	image.fill(UiStyle.BRAND)
	image.fill_rect(Rect2i(2, 8, 16, 6), fill)
	for y: int in range(2, 8):
		for x: int in range(2, 18):
			image.set_pixel(x, y, UiStyle.BRAND if posmod(x - 2 + y, 16) < 8 else UiStyle.INK)
	var box := StyleBoxTexture.new()
	box.texture = ImageTexture.create_from_image(image)
	box.texture_margin_left = 2.0
	box.texture_margin_right = 2.0
	box.texture_margin_top = 8.0
	box.texture_margin_bottom = 2.0
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.content_margin_left = 12.0
	box.content_margin_right = 12.0
	box.content_margin_top = 11.0
	box.content_margin_bottom = 5.0
	return box


## Text over the raid itself, with no plate behind it: a black outline.
func _hud_label(kind: StringName, font: String, size: int, colour: Color) -> void:
	_label(kind, font, size, colour)
	_theme.set_constant(&"outline_size", kind, 6)
	_theme.set_color(&"font_outline_color", kind, UiStyle.INK)


func _panels() -> void:
	var plate: StyleBoxFlat = _flat(UiStyle.PLATE, 8.0, 8.0)
	plate.border_color = UiStyle.SEAM
	plate.border_width_top = 1
	_theme.set_stylebox(&"panel", &"PanelContainer", plate)
	_theme.set_stylebox(&"panel", &"Panel", plate)
	_panel(&"HullPanel", _flat(UiStyle.HULL, 12.0, 12.0))
	var dialog: StyleBoxFlat = _flat(UiStyle.HULL, 16.0, 14.0)
	dialog.border_color = UiStyle.PAPER
	dialog.set_border_width_all(2)
	_panel(&"DialogPanel", dialog)
	_panel(&"WellPanel", _flat(UiStyle.WELL, 4.0, 4.0))
	var ticket: StyleBoxFlat = _paper()
	ticket.corner_radius_top_left = 10
	ticket.corner_radius_top_right = 10
	ticket.corner_detail = 1
	_panel(&"TicketPanel", ticket)
	_panel(&"ReceiptPanel", _paper())
	_theme.set_type_variation(&"HudPlate", &"Panel")
	_theme.set_stylebox(&"panel", &"HudPlate", _hud_plate())
	_panel(&"StonePanel", _cut(UiStyle.STONE, UiStyle.STONE_EDGE))


## The raid's plate: dark, in a black edge and a thin steel frame, lit from the
## top left.
func _hud_plate() -> StyleBoxTexture:
	var image: Image = Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	image.fill(UiStyle.INK)
	image.fill_rect(Rect2i(1, 1, 6, 6), HudParts.STEEL_DARK)
	image.fill_rect(Rect2i(1, 1, 6, 1), HudParts.STEEL_LIGHT)
	image.fill_rect(Rect2i(1, 1, 1, 6), HudParts.STEEL_LIGHT)
	image.fill_rect(Rect2i(2, 2, 4, 4), Color("141218"))
	var box := StyleBoxTexture.new()
	box.texture = ImageTexture.create_from_image(image)
	box.set_texture_margin_all(2.0)
	return box


func _paper() -> StyleBoxFlat:
	var box: StyleBoxFlat = _flat(UiStyle.PAPER, 12.0, 12.0)
	box.shadow_color = UiStyle.SHADOW
	box.shadow_size = 1
	box.shadow_offset = Vector2(3, 3)
	return box


func _panel(kind: StringName, box: StyleBox) -> void:
	_theme.set_type_variation(kind, &"PanelContainer")
	_theme.set_stylebox(&"panel", kind, box)


func _text_boxes() -> void:
	_theme.set_color(&"default_color", &"RichTextLabel", UiStyle.PAPER)
	_theme.set_font_size(&"normal_font_size", &"RichTextLabel", UiStyle.SMALL)
	_theme.set_type_variation(&"PaperRich", &"RichTextLabel")
	_theme.set_color(&"default_color", &"PaperRich", UiStyle.INK)


## Progress is only ever a quest's, so it is filled in the quest colour.
func _bars() -> void:
	_theme.set_stylebox(&"background", &"ProgressBar", _flat(UiStyle.WELL, 0.0, 0.0))
	_theme.set_stylebox(&"fill", &"ProgressBar", _flat(UiStyle.QUEST, 0.0, 0.0))
	_theme.set_stylebox(&"scroll", &"VScrollBar", _flat(UiStyle.WELL, 4.0, 0.0))
	_theme.set_stylebox(&"grabber", &"VScrollBar", _flat(UiStyle.SEAM, 4.0, 0.0))
	_theme.set_stylebox(&"grabber_highlight", &"VScrollBar", _flat(UiStyle.MUTE, 4.0, 0.0))
	_theme.set_stylebox(&"grabber_pressed", &"VScrollBar", _flat(UiStyle.PAPER, 4.0, 0.0))


func _tooltip() -> void:
	_theme.set_stylebox(&"panel", &"TooltipPanel", _flat(UiStyle.PAPER, 8.0, 4.0))
	_theme.set_color(&"font_color", &"TooltipLabel", UiStyle.INK)
	_theme.set_color(&"font_shadow_color", &"TooltipLabel", Color.TRANSPARENT)
