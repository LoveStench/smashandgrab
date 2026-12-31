class_name CannonScreen
extends Control
## The launch cannon (DESIGN §2, Drafts 43-45 and 83): you look out through its
## barrel at the hulks and the rift they come through. The captured mouse swings the cannon; the reticle stays
## in the middle. A hulk under the reticle shows its readout. Holding fire
## over a hulk locks onto it, lights the barrel's lamps and zooms and shakes the view;
## letting go resets it; a full charge fires (cue cannon_fire): the barrel
## rushes past and leaves the view the launch starts on (Draft 104), and
## `fired` goes out. Esc (or pause) emits `closed`. The offer is the one it
## was opened with, even if a clock rolls over meanwhile (Draft 44).

signal fired(hulk: HulkDef)
signal closed

const RETICLE := UiStyle.PAPER
const RETICLE_ON := UiStyle.BRAND
## The reticle's corners with nothing under it, and at a full charge.
const CLOSED := 26.0
const CORNER := 14.0
## How far the barrel rushes past you as it fires.
const FIRE_ZOOM := 2.2
## Any other hulk in view slides this far out of it as you leave.
const PASS_BY := 700.0
## How much faster than the barrel the sign, the ticket and the hint go.
const SIGNS_OUT := 2.5
## The most of the opening a frame can use up: the first one is a slow one.
const MOST_STEP := 1.0 / 30.0
## The rift is heard a moment after the hatch, then now and again (seconds).
const RIFT_FIRST := 0.7
const RIFT_EVERY := 7.0
const EVENT_ARROW := UiStyle.BRAND
const QUEST := Rarity.QUEST_COLOR

var def: CannonDef
var content: LevelContent
var hulks: Array[HulkDef] = []
var aim: CannonAim
## The only hulk that can be fired at (the first run, or one held for
## Mother Umbra), or -1 for any.
var only: int = -1
## Seconds the event hulk has left when the cannon opened.
var event_seconds_left: int = 0
## The readout says what the Spacers sold you (Draft 51).
var progression := ProgressionContent.new()
var upgrades := Upgrades.new()
## Cue position (the menu's audio pool is not in the world).
var cue_at := Vector2.ZERO
## Off in tests that drive the aim directly.
var capture_mouse: bool = true

var _stars := PackedVector2Array()
var _star_light := PackedFloat32Array()
var _pictures: Array[HulkPicture] = []
var _time: float = 0.0
var _rift_in: float = RIFT_FIRST
var _hovered: int = -1
var _open_left: float = 0.0
var _fire_left: float = 0.0
var _fired_hulk: HulkDef
var _mouse_before: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _rng := RandomNumberGenerator.new()

@onready var _readout: CannonReadout = $Readout


## Call before adding to the tree.
func open(cannon_def: CannonDef, level_content: LevelContent, offer: Array[HulkDef]) -> void:
	def = cannon_def
	content = level_content
	hulks = offer
	aim = CannonAim.new(def, hulks)
	_open_left = def.open_seconds
	for hulk: HulkDef in hulks:
		_pictures.append(HulkPicture.new(hulk, content))
	_make_stars()


## Turns the cannon to `hulk` (the one flown to last). Call after `open`.
func face(hulk: HulkDef) -> void:
	for i: int in hulks.size():
		if hulk != null and hulks[i].level_seed == hulk.level_seed:
			aim.aim = aim.positions[i]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_mouse_before = Input.mouse_mode
	if capture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().root.window_input.connect(_on_window_input)
	_readout.hide()
	if only >= 0:
		($Hint as Label).text = "HOLD FIRE to launch   ESC go back"


func _exit_tree() -> void:
	if get_tree().root.window_input.is_connected(_on_window_input):
		get_tree().root.window_input.disconnect(_on_window_input)
	if capture_mouse:
		Input.mouse_mode = _mouse_before


func hovered() -> int:
	return _hovered


func readout() -> CannonReadout:
	return _readout


func is_firing() -> bool:
	return _fired_hulk != null


## Mouse events straight from the window (owner bug 2026-12-13: the cannon
## locked up on entry). GameScreen only passes mouse events into the game
## viewport as GUI input over the container, which a captured mouse does not
## reliably reach, so with the mouse captured nothing moved or fired. Motion
## is scaled from window pixels to the 960x540 game view.
func _on_window_input(event: InputEvent) -> void:
	if _fired_hulk != null or not is_visible_in_tree():
		return
	if event is InputEventMouseMotion:
		aim.move((event as InputEventMouseMotion).relative * _window_to_game())
	elif event is InputEventMouseButton and event.is_action("fire"):
		_fire_button(event.is_pressed())


## Keys and actions (Esc; fire bound to a key, or simulated in tests). Mouse
## events are left to _on_window_input so a click is not counted twice.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		get_viewport().set_input_as_handled()
		return
	if _fired_hulk != null:
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("fire"):
		_fire_button(true)
	elif event.is_action_released("fire"):
		_fire_button(false)
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		CueBus.play(&"cannon_exit", cue_at)
		closed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _fire_button(down: bool) -> void:
	if down and only >= 0 and aim.hovered() >= 0 and aim.hovered() != only:
		CueBus.play(&"kit_deny", cue_at)
	elif down:
		aim.press()
	elif aim.release():
		CueBus.play(&"cannon_release", cue_at)


func _window_to_game() -> float:
	var window: float = get_tree().root.get_visible_rect().size.x
	return get_viewport().get_visible_rect().size.x / maxf(window, 1.0)


func _process(delta: float) -> void:
	_time += delta
	_open_left = maxf(_open_left - minf(delta, MOST_STEP), 0.0)
	_hear_rift(delta)
	if _fired_hulk != null:
		_fire_left -= delta
		_fade_signs()
		queue_redraw()
		if _fire_left <= 0.0:
			_let_go()
		return
	var was_charging: bool = aim.charge > 0.0
	if aim.step(delta):
		_fire()
	elif aim.charge > 0.0 and not was_charging:
		CueBus.play(&"cannon_charge", cue_at)
	_update_hover()
	queue_redraw()


func _fire() -> void:
	_fired_hulk = hulks[aim.fired_at]
	_fired_hulk.seen_at = aim.positions[aim.fired_at]
	_fire_left = def.fire_seconds
	CueBus.play(&"cannon_fire", cue_at)
	if capture_mouse:
		Input.mouse_mode = _mouse_before
	if _fire_left <= 0.0:
		_let_go()


## The launch takes over, on the view the cannon ends on.
func _let_go() -> void:
	set_process(false)
	_fired_hulk.seen_zoom = 1.0 + def.charge_zoom
	_fired_hulk.seen_time = _time
	fired.emit(_fired_hulk)


func _fade_signs() -> void:
	for part: Node in get_children():
		if part is CanvasItem:
			(part as CanvasItem).modulate.a = maxf(1.0 - _fired_share() * SIGNS_OUT, 0.0)


func _update_hover() -> void:
	var now_hovered: int = aim.hovered()
	if now_hovered == _hovered:
		return
	_hovered = now_hovered
	if _hovered < 0:
		_readout.hide()
		return
	CueBus.play(&"cannon_hover", cue_at)
	var hulk: HulkDef = hulks[_hovered]
	_readout.show_hulk(
		hulk,
		HulkReadout.lines(hulk, content, event_seconds_left),
		HulkReadout.has_quest(hulk, content),
		HulkReadout.scan_lines(hulk, content, upgrades, progression.def),
		HulkReadout.tips(hulk, content),
	)


func _hear_rift(delta: float) -> void:
	_rift_in -= delta
	if _rift_in > 0.0 or is_firing():
		return
	_rift_in = RIFT_EVERY
	CueBus.play(&"rift_crackle", cue_at)


func _make_stars() -> void:
	_rng.seed = 7
	for k: int in def.stars:
		var angle: float = _rng.randf() * TAU
		var reach: float = sqrt(_rng.randf()) * (def.field_radius + 600.0)
		_stars.append(Vector2.from_angle(angle) * reach)
		_star_light.append(_rng.randf_range(0.3, 1.0))


func _draw() -> void:
	var centre: Vector2 = size * 0.5
	var k: float = 1.0 if is_firing() else aim.charge_fraction()
	var zoom: float = 1.0 + def.charge_zoom * k
	if _open_left > 0.0 and def.open_seconds > 0.0:
		zoom *= lerpf(1.0, 0.7, _open_left / def.open_seconds)
	var out: float = _fired_share()
	var strength: float = def.charge_shake * k * k * Settings.shake() * (1.0 - out)
	var shake := Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * strength
	# It ends dead on the hulk and still, as the launch starts.
	var view: Vector2 = aim.aim + shake
	if is_firing():
		view = view.lerp(_fired_hulk.seen_at, out)
	SpacePicture.draw_sky(self, view)
	var base := Transform2D(0.0, Vector2(zoom, zoom), 0.0, centre)
	draw_set_transform_matrix(base)
	_draw_space(view, base, out)
	draw_set_transform(Vector2.ZERO)
	# A little larger while it shakes, so its edges stay off screen.
	var barrel: float = 1.0 + 0.02 * k + FIRE_ZOOM * out * out
	CannonBarrel.draw(self, centre + shake * 0.5, barrel, k)
	if not is_firing():
		_draw_arrows(centre)
		_draw_reticle(centre, k)
	_draw_fades()


## 0 as it fires, 1 when the launch takes over.
func _fired_share() -> float:
	if not is_firing() or def.fire_seconds <= 0.0:
		return 0.0
	return 1.0 - clampf(_fire_left / def.fire_seconds, 0.0, 1.0)


## `out` is how far you are out of the barrel, 0 to 1.
func _draw_space(view: Vector2, base: Transform2D, out: float) -> void:
	var reach: float = def.keyhole_radius + 40.0
	for i: int in _stars.size():
		var at: Vector2 = _stars[i] - view * 0.9
		if absf(at.x) < reach and absf(at.y) < reach:
			var side: float = 2.0 if _star_light[i] > 0.95 else 1.0
			var colour := Color(0.9, 0.9, 1.0, _star_light[i] * (1.0 - out))
			draw_rect(Rect2(at.floor(), Vector2(side, side)), colour)
	SpacePicture.draw_rift(self, SpacePicture.rift_from(view), 1.0, _time, base)
	for i: int in hulks.size():
		var at: Vector2 = aim.positions[i] - view
		var half: Vector2 = _pictures[i].look.size * 0.5
		if absf(at.x) > reach + half.x or absf(at.y) > reach + half.y:
			continue
		if is_firing() and hulks[i] != _fired_hulk:
			at += at.normalized() * PASS_BY * out * out
		at.y += roundf(sin(_time * 0.7 + i * 2.0) * 2.0 * (1.0 - out))
		_pictures[i].draw(self, at, 1.0, _time, true)
		if not is_firing() and HulkReadout.has_quest(hulks[i], content):
			_draw_quest_marker(at + Vector2(0, -half.y * 0.8))


func _draw_quest_marker(at: Vector2) -> void:
	draw_colored_polygon(
		PackedVector2Array([at + Vector2(0, -12), at + Vector2(8, 2), at + Vector2(-8, 2)]),
		QUEST,
	)


func _draw_arrows(centre: Vector2) -> void:
	for i: int in aim.out_of_view():
		if only >= 0 and i != only:
			continue
		var angle: float = (aim.positions[i] - aim.aim).angle()
		var tip: Vector2 = centre + Vector2.from_angle(angle) * (def.keyhole_radius - 32.0)
		draw_set_transform(tip, angle)
		var colour: Color = EVENT_ARROW if hulks[i].is_event else RETICLE
		draw_colored_polygon(
			PackedVector2Array([Vector2(12, 0), Vector2(-6, -8), Vector2(-6, 8)]),
			colour,
		)
	draw_set_transform(Vector2.ZERO)


## Four corners round what you are on; they close in on it as you hold.
func _draw_reticle(centre: Vector2, charge: float) -> void:
	var colour: Color = RETICLE_ON if _hovered >= 0 else RETICLE
	var half := Vector2(CLOSED, CLOSED)
	if _hovered >= 0:
		half = (_pictures[_hovered].look.size * Vector2(0.5, 0.42)).lerp(half, charge)
	half = half.round()
	for side: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var corner: Vector2 = centre + half * side
		draw_polyline(
			PackedVector2Array(
				[corner - Vector2(0, CORNER * side.y), corner, corner - Vector2(CORNER * side.x, 0)]
			),
			colour,
			3.0,
		)
	draw_rect(Rect2(centre - Vector2(2, 2), Vector2(4, 4)), colour)


func _draw_fades() -> void:
	if _open_left > 0.0 and def.open_seconds > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, _open_left / def.open_seconds))
