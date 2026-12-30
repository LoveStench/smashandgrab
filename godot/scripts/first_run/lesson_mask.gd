class_name LessonMask
extends Control
## A lesson on the screen (Draft 94): everything goes dark but one part, which has a
## yellow line round it, and somebody says one thing about it. Nothing else can be
## pressed until that part is. Esc asks to skip the lot. Works while the tree is
## paused. `press_anywhere` is for the raid, where the lit part is no button, after
## a moment, so a click meant for an enemy does not lose it.

signal pressed
signal skip_asked

const DARK := Color(0.0, 0.0, 0.0, 0.72)
const BOX := Vector2(560, 104)
const FACE_AT := Vector2(8, 0)
const TEXT_X := 138.0
const EDGE := 4.0
const APART := 4.0
const FADE := 0.12
const GRACE := 0.5
const PAUSED := Rect2(410, 60, 140, 34)

var lit := Rect2()
var press_anywhere: bool = false
## Only the box: nothing is dark and everything still works (the cannon).
var is_hint: bool = false
## Where the box stands (the lesson's own place, unless moved).
var box_at := Vector2.ZERO
## A question is over it: Enter and Esc go back from that.
var is_asking: bool = false
var _lesson: LessonDef
var _age: float = 0.0


static func make(lesson: LessonDef, area: Rect2) -> LessonMask:
	var made := LessonMask.new()
	made._lesson = lesson
	made.lit = area
	made.box_at = lesson.at
	return made


func _ready() -> void:
	name = "LessonMask"
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 60
	position = Vector2.ZERO
	size = Vector2(GameScreen.SOURCE_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE if is_hint else Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	modulate.a = 0.0
	CueBus.play(&"lesson", size * 0.5)


func lesson_def() -> LessonDef:
	return _lesson


## The words, with {interact} as the key it is on.
func said() -> String:
	return _lesson.words.replace("{interact}", Settings.key("interact"))


func press() -> void:
	pressed.emit()


func _process(delta: float) -> void:
	_age += delta
	modulate.a = minf(_age / FADE, 1.0)
	queue_redraw()


## Every key is the lesson's while it is up.
func _input(event: InputEvent) -> void:
	if is_hint or not is_visible_in_tree() or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		skip_asked.emit()
	elif event.is_action_pressed("ui_accept") and is_asking:
		skip_asked.emit()
	elif event.is_action_pressed("ui_accept") and is_ready_for_a_press():
		press()


func is_ready_for_a_press() -> bool:
	return not press_anywhere or _age >= GRACE


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if is_ready_for_a_press() and (press_anywhere or lit.grow(APART).has_point(click.position)):
		press()


func _draw() -> void:
	if not is_hint:
		_draw_dark(lit.grow(APART))
	_draw_box()
	if press_anywhere:
		draw_rect(PAUSED, UiStyle.SHADOW)
		Ink.say(self, "PAUSED", PAUSED, &"TitleM", UiStyle.PAPER, Ink.CENTRE)


## Four dark blocks round the hole, and the line, which breathes.
func _draw_dark(hole: Rect2) -> void:
	hole = hole.intersection(Rect2(Vector2.ZERO, size))
	draw_rect(Rect2(0, 0, size.x, hole.position.y), DARK)
	draw_rect(Rect2(0, hole.end.y, size.x, size.y - hole.end.y), DARK)
	draw_rect(Rect2(0, hole.position.y, hole.position.x, hole.size.y), DARK)
	draw_rect(Rect2(hole.end.x, hole.position.y, size.x - hole.end.x, hole.size.y), DARK)
	var out: float = roundf(1.0 + sin(_age * 6.0) * 2.0)
	Ink.edge(self, hole.grow(EDGE + maxf(out, 0.0)), UiStyle.BRAND, EDGE)


func _draw_box() -> void:
	var box := Rect2(box_at, BOX)
	draw_rect(Rect2(box.position + Vector2(4, 4), box.size), UiStyle.SHADOW)
	draw_rect(box, CrewFaces.paper(_lesson.who))
	var from: Rect2 = CrewFaces.face(_lesson.who)
	var to := Rect2(Vector2(box.position.x + FACE_AT.x, box.end.y - from.size.y), from.size)
	draw_texture_rect_region(CrewFaces.PORTRAITS, to, from)
	var ink: Color = CrewFaces.ink(_lesson.who)
	var who := Rect2(box.position + Vector2(TEXT_X, 8), Vector2(400, 22))
	Ink.say(self, QuestNotice.signature(_lesson.who).to_upper(), who, &"TitleS", ink)
	var words := Rect2(box.position + Vector2(TEXT_X, 34), Vector2(BOX.x - TEXT_X - 14.0, 64))
	Ink.wrap(self, said(), words, &"LargeText", ink)
	if press_anywhere and is_ready_for_a_press():
		var tab := Rect2(box.end - Vector2(76, 26), Vector2(76, 26))
		draw_rect(tab, UiStyle.BRAND)
		Ink.say(self, "CLICK", tab, &"TitleS", UiStyle.INK, Ink.CENTRE)
