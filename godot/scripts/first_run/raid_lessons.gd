class_name RaidLessons
extends RefCounted
## The first run's four steps in the raid (Draft 94): the first crate you break, the
## first nest you see, the first climb from C to B, and the first life pod you see.
## Each stops the game, air and all, until a click.

## The rank bar on the HUD.
const RANK_BAR := Rect2(902, 60, 56, 470)
## How far in from the edge of the screen a thing counts as seen.
const IN_VIEW := 70.0
## Time to see the loot fly before the first step stops it, and between steps.
const CRATE_WAIT := 0.25
const APART := 2.5
const LOOK_EVERY := 0.2
const CRATE_BOX := Vector2(150, 120)
const NEST_BOX := Vector2(110, 110)
const POD_BOX := Vector2(130, 120)

var level: RaidLevel
var def: FirstRunDef
var _mask: LessonMask
var _crate := Vector2.INF
var _has_ranked: bool = false
var _wait: float = 0.0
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


func crate_broken(at: Vector2) -> void:
	if _crate == Vector2.INF:
		_crate = at
		_wait = maxf(_wait, CRATE_WAIT)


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
			_found = _box(_crate, CRATE_BOX)
			return _crate != Vector2.INF and _is_seen(_crate)
		"nest":
			for i: int in level.swarm.count:
				var type: EnemyDef = level.swarm.def_of_type(level.swarm.types[i])
				if type.is_anchored() and _is_seen(level.swarm.positions[i]):
					_found = _box(level.swarm.positions[i], NEST_BOX)
					return true
		"rank":
			_found = RANK_BAR
			return _has_ranked
		"pod":
			for at: Vector2 in level.run.pods.positions:
				if _is_seen(at):
					_found = _box(at, POD_BOX)
					return true
	return false


func _on_screen(at: Vector2) -> Vector2:
	return level.get_canvas_transform() * at


func _is_seen(at: Vector2) -> bool:
	var screen := Rect2(Vector2.ZERO, Vector2(GameScreen.SOURCE_SIZE))
	return screen.grow(-IN_VIEW).has_point(_on_screen(at))


func _box(at: Vector2, size: Vector2) -> Rect2:
	return Rect2((_on_screen(at) - size * 0.5).round(), size)


func _show(next: LessonDef) -> void:
	_mask = LessonMask.make(next, _found)
	_mask.press_anywhere = true
	_mask.pressed.connect(_done)
	_mask.skip_asked.connect(_to_pause)
	# Below the thing when the thing is where the words would stand, never over it.
	if Rect2(next.at, LessonMask.BOX).intersects(_found.grow(8.0)):
		_mask.box_at = Vector2(next.at.x, 100.0)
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
