class_name LessonMask
extends Control
## A lesson on the screen (Draft 94): everything goes dark but one part, which has a
## yellow line round it, and somebody says one thing about it. Nothing else can be
## pressed until that part is. Esc asks to skip the lot. Works while the tree is
## paused. `press_anywhere` is for the raid, where the lit part is no button, after
## a moment, so a click meant for an enemy does not lose it. With no part lit it is
## only somebody talking (the welcome).

signal pressed
signal skip_asked

const DARK := Color(0.0, 0.0, 0.0, 0.72)
const BOX := Vector2(560, 104)
const TEXT_X := 146.0
const EDGE := 4.0
const APART := 4.0
## How far the line moves out and back.
const BREATH := 3.0
const FADE := 0.12
const GRACE := 0.5
const TALK_GRACE := 0.15
## Where the box may go when it would stand on the lit part, best first.
const PLACES: Array[Vector2] = [
	Vector2(200, 416),
	Vector2(390, 416),
	Vector2(10, 416),
	Vector2(200, 100),
	Vector2(390, 100),
	Vector2(10, 100),
]
const PAUSED := Rect2(410, 60, 140, 34)

var lit := Rect2()
var press_anywhere: bool = false
## Only a double-click on the lit part will do.
var needs_double: bool = false
## Only the box, and a line round the lit part if there is one: nothing is dark and
## everything still works (the cannon, and the deck between lessons).
var is_hint: bool = false
## Comes without its sound.
var is_quiet: bool = false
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
	made.box_at = clear_place(lesson, area)
	return made


## The lesson's own place, or the first one that leaves `area` free.
static func clear_place(lesson: LessonDef, area: Rect2) -> Vector2:
	if not area.has_area() or not _covers(lesson, lesson.at, area):
		return lesson.at
	for place: Vector2 in PLACES:
		if not _covers(lesson, place, area):
			return place
	return lesson.at


## The box at `place`, or the head over it, stands on `area` or its line.
static func _covers(lesson: LessonDef, place: Vector2, area: Rect2) -> bool:
	var kept: Rect2 = area.grow(APART + EDGE)
	var over: float = CrewFaces.head_above(lesson.who, BOX.y).size.y
	var head := Rect2(place - Vector2(0, over), Vector2(CrewFaces.HEAD_WIDE, over))
	return Rect2(place, BOX).intersects(kept) or head.intersects(kept)


func is_talk() -> bool:
	return not is_hint and not lit.has_area()


## Already there: the next line of the same talk.
func skip_fade() -> void:
	_age = FADE
	modulate.a = 1.0


func _ready() -> void:
	name = "LessonMask"
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 60
	position = Vector2.ZERO
	size = Vector2(GameScreen.SOURCE_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE if is_hint else Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	modulate.a = 0.0
	if not is_quiet:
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
	return not press_anywhere or _age >= (TALK_GRACE if is_talk() else GRACE)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if needs_double and not click.double_click:
		return
	if is_ready_for_a_press() and (press_anywhere or lit.grow(APART).has_point(click.position)):
		press()


func _draw() -> void:
	if is_talk():
		draw_rect(Rect2(Vector2.ZERO, size), DARK)
	elif not is_hint:
		_draw_dark(lit.grow(APART))
	elif lit.has_area():
		_draw_line(hole_for(lit.grow(APART), size))
	_draw_box()
	if press_anywhere and get_tree().paused:
		draw_rect(PAUSED, UiStyle.SHADOW)
		Ink.say(self, "PAUSED", PAUSED, &"TitleM", UiStyle.PAPER, Ink.CENTRE)


## The hole, moved in from the edge of the screen so its line is never cut off.
static func hole_for(area: Rect2, screen: Vector2) -> Rect2:
	return area.intersection(Rect2(Vector2.ZERO, screen).grow(-EDGE - BREATH))


## Four dark blocks round the hole, and the line.
func _draw_dark(hole: Rect2) -> void:
	hole = hole_for(hole, size)
	draw_rect(Rect2(0, 0, size.x, hole.position.y), DARK)
	draw_rect(Rect2(0, hole.end.y, size.x, size.y - hole.end.y), DARK)
	draw_rect(Rect2(0, hole.position.y, hole.position.x, hole.size.y), DARK)
	draw_rect(Rect2(hole.end.x, hole.position.y, size.x - hole.end.x, hole.size.y), DARK)
	_draw_line(hole)


## The yellow line, which breathes.
func _draw_line(hole: Rect2) -> void:
	var out: float = roundf((0.5 + 0.5 * sin(_age * 6.0)) * BREATH)
	Ink.edge(self, hole.grow(EDGE + out), UiStyle.BRAND, EDGE)


func _draw_box() -> void:
	var box := Rect2(box_at, BOX)
	draw_rect(Rect2(box.position + Vector2(4, 4), box.size), UiStyle.SHADOW)
	draw_rect(box, CrewFaces.paper(_lesson.who))
	_draw_head(box)
	var ink: Color = CrewFaces.ink(_lesson.who)
	var who := Rect2(box.position + Vector2(TEXT_X, 8), Vector2(400, 22))
	Ink.say(self, QuestNotice.signature(_lesson.who).to_upper(), who, &"TitleS", ink)
	var words := Rect2(box.position + Vector2(TEXT_X, 34), Vector2(BOX.x - TEXT_X - 14.0, 64))
	Ink.wrap(self, said(), words, &"LargeText", ink)
	if press_anywhere and is_ready_for_a_press():
		var tab := Rect2(box.end - Vector2(76, 26), Vector2(76, 26))
		draw_rect(tab, UiStyle.BRAND)
		Ink.say(self, "CLICK", tab, &"TitleS", UiStyle.INK, Ink.CENTRE)


## The whole head: the chin on the foot of the box, the top standing out over it.
func _draw_head(box: Rect2) -> void:
	var inside: Rect2 = CrewFaces.head_inside(_lesson.who, box.size.y)
	draw_texture_rect_region(CrewFaces.PORTRAITS, Rect2(box.position, inside.size), inside)
	var above: Rect2 = CrewFaces.head_above(_lesson.who, box.size.y)
	var at: Vector2 = box.position - Vector2(CrewFaces.HEAD_X, above.size.y)
	draw_texture_rect_region(CrewFaces.PORTRAITS, Rect2(at, above.size), above)
