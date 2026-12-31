class_name RaidLessons
extends RefCounted
## The first run's four steps in the raid (Draft 94): the first crate you come to,
## the first nest, the first climb from C to B, and the first life pod. A thing
## counts once it is on screen, nothing stands between, and it is a short walk away
## (Draft 101), so no step is about something in the next room. Each stops the game,
## air and all, until a click.

## How far in from the edge of the screen a thing counts as seen.
const IN_VIEW := 70.0
## The furthest walk to it, in pixels, round corners and all.
const WALK := 420.0
## A crate this near is one you could smash next.
const CRATE_NEAR := 200.0
## Time to look round before the first step, and between steps.
const FIRST_WAIT := 1.0
const APART := 2.5
const LOOK_EVERY := 0.2
## The nest's picture is this much wider than its body, each way.
const NEST_ROOM := 24.0

var level: RaidLevel
var def: FirstRunDef
var _mask: LessonMask
var _has_ranked: bool = false
var _wait: float = FIRST_WAIT
var _found: Rect2


func _init(raid: RaidLevel, first_run: FirstRunDef) -> void:
	level = raid
	def = first_run


## The raid's lessons, or null when this save has none left to show.
static func of(raid: RaidLevel) -> RaidLessons:
	if not Session.profile.lessons_on:
		return null
	return RaidLessons.new(raid, GameData.first_run())


func mask() -> LessonMask:
	return _mask


## You smashed one before anybody said so: that step has nothing left to teach.
func crate_broken() -> void:
	for lesson: LessonDef in def.lessons:
		if lesson.where == "raid" and lesson.when == "crate":
			FirstRun.see(Session.profile, lesson.id)


func rank_reached() -> void:
	_has_ranked = true


## Every frame the raid runs.
func step(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _mask != null or not Session.profile.lessons_on:
		return
	_wait = LOOK_EVERY
	var next: LessonDef = FirstRun.next(Session.profile, def, "raid", _holds)
	if next != null:
		_show(next)


## True if the step's thing is there; it leaves where in _found.
func _holds(when: String) -> bool:
	match when:
		"crate":
			return _find_crate()
		"nest":
			return _find_nest()
		"rank":
			_found = level.hud().meter_box()
			return _has_ranked
		"pod":
			return _find_pod()
	return false


## The nearest whole crate or locker close by.
func _find_crate() -> bool:
	var from: Vector2 = level.player.position
	var nearest: float = CRATE_NEAR
	for i: int in level.containers.count():
		if level.containers.is_broken(i):
			continue
		var box: Rect2 = level.containers.bounds(i)
		var side: Vector2 = from.clamp(box.position, box.end)
		var far: float = from.distance_to(side)
		# Up to its near side: the crate itself blocks the line.
		var short: Vector2 = side.move_toward(from, 2.0)
		if far < nearest and _is_seen(box.get_center()) and level.grid.line_clear(from, short):
			nearest = far
			_found = _on_screen(box)
	return nearest < CRATE_NEAR


func _find_nest() -> bool:
	for i: int in level.swarm.count:
		var type: EnemyDef = level.swarm.def_of_type(level.swarm.types[i])
		var at: Vector2 = level.swarm.positions[i]
		if type.is_anchored() and _is_near(at):
			var half: Vector2 = Vector2.ONE * (type.radius + NEST_ROOM)
			_found = _on_screen(Rect2(at - half, half * 2.0))
			return true
	return false


func _find_pod() -> bool:
	for i: int in level.run.pods.positions.size():
		if _is_near(level.run.pods.positions[i]):
			_found = _on_screen(level.run.pods.area(i))
			return true
	return false


## On screen, in plain sight and a short walk away.
func _is_near(at: Vector2) -> bool:
	return (
		_is_seen(at) and level.grid.line_clear(level.player.position, at)
		and level.fields.ground.path_pixels(at) <= WALK
	)


func _on_screen(box: Rect2) -> Rect2:
	var on: Rect2 = level.get_canvas_transform() * box
	return Rect2(on.position.round(), on.size.round())


func _is_seen(at: Vector2) -> bool:
	var screen := Rect2(Vector2.ZERO, Vector2(GameScreen.SOURCE_SIZE))
	return screen.grow(-IN_VIEW).has_point(level.get_canvas_transform() * at)


func _show(next: LessonDef) -> void:
	_mask = LessonMask.make(next, _found)
	_mask.press_anywhere = true
	_mask.pressed.connect(_done)
	_mask.skip_asked.connect(_to_pause)
	level.hud().add_child(_mask)
	level.get_tree().paused = true


func _done() -> void:
	FirstRun.see(Session.profile, _mask.lesson_def().id)
	_mask.queue_free()
	_mask = null
	_wait = APART
	level.get_tree().paused = false


## Esc: the pause menu, where the lessons can be skipped.
func _to_pause() -> void:
	_done()
	level.open_pause_menu()
