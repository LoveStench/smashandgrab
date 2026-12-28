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


## TRACK, with the yellow corner while `is_on` says so.
func track_button(box: Rect2, does: Callable, is_on: Callable) -> FaceButton:
	return FaceButton.make(
		self,
		box,
		does,
		func(it: FaceButton) -> void:
			it.draw_rect(it.area(), UiStyle.SHADOW)
			var face := Rect2(Vector2.ZERO, it.size - Vector2(0, 4))
			var lit: bool = it.is_hovered()
			it.draw_rect(face, UiStyle.BUTTON_HOVER if lit else UiStyle.BUTTON)
			if is_on.call():
				Ink.corner(it, Vector2.ZERO)
			Ink.say(it, "TRACK", face, &"TitleS", UiStyle.PAPER, Ink.CENTRE),
	)
