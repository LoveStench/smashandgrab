class_name Room
extends Control
## A place on the mothership (Draft 70), under the header. The screen calls
## setup() once and refresh() whenever something changed.

const TOP := 46.0

var screen: MothershipScreen


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	build()


## Makes the parts that stay.
func build() -> void:
	pass


func refresh() -> void:
	queue_redraw()


## Something is open over the room that owns the keys.
func is_modal_open() -> bool:
	return false


## Esc: puts down or closes something. False when there is nothing to.
func step_back() -> bool:
	return false


## Enter with no frame on anything: the yellow button.
func confirm() -> void:
	pass


## Draws every button of the room again.
func redraw_faces() -> void:
	queue_redraw()
	for child: Node in get_children():
		if child is FaceButton:
			(child as FaceButton).queue_redraw()


## A yellow button in the title font.
func yellow(words: String, box: Rect2, does: Callable, px: int = UiStyle.TITLE_M) -> Button:
	var made: Button = ScreenParts.button(self, words, does, &"PrimaryButton")
	made.position = box.position
	made.size = box.size
	if px != UiStyle.TITLE_M:
		made.add_theme_font_size_override("font_size", px)
	return made


## A plain button in the title font.
func grey_button(words: String, box: Rect2, does: Callable) -> FaceButton:
	return FaceButton.make(self, box, does, _draw_grey.bind(words))


func _draw_grey(it: FaceButton, words: String) -> void:
	it.draw_rect(it.area(), UiStyle.SHADOW)
	var face := Rect2(Vector2.ZERO, it.size - Vector2(0, 4))
	it.draw_rect(face, UiStyle.BUTTON_HOVER if it.is_hovered() else UiStyle.BUTTON)
	Ink.say(it, words, face, &"TitleS", UiStyle.PAPER, Ink.CENTRE)


## What a thing takes, side by side, centred on `y` in the panel at the right:
## each part with how many you have of how many it needs.
func draw_parts(parts: Dictionary, y: float) -> void:
	var step: float = 266.0 / maxi(parts.size(), 1)
	var x: float = 654.0
	for part: String in parts:
		var have: int = screen.profile.stash.count_of(part)
		var need: int = int(parts[part])
		var at := Vector2(x + step * 0.5, y)
		Ink.item(self, screen.catalog.item(part), screen.catalog, at, 3.0)
		var ink: Color = UiStyle.PAPER if have >= need else UiStyle.WARN_TEXT
		var under := Rect2(x, y + 34, step, 28)
		Ink.say(self, "%d/%d" % [have, need], under, &"LargeText", ink, Ink.CENTRE)
		x += step


## TRACK, with the yellow corner while `is_on` says so.
func track_button(box: Rect2, does: Callable, is_on: Callable) -> FaceButton:
	return FaceButton.make(
		self,
		box,
		does,
		func(it: FaceButton) -> void:
			_draw_grey(it, "TRACK")
			if is_on.call():
				Ink.corner(it, Vector2.ZERO),
	)
