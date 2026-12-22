class_name CannonScreen
extends Control
## The launch cannon (DESIGN §2, Drafts 43-45; Stage 7a plan): a keyhole onto
## a field of space. The captured mouse swings the cannon; the reticle stays
## in the middle. A hulk under the reticle shows its readout. Holding fire
## over a hulk locks onto it, fills the ring and zooms and shakes the view;
## letting go resets it; a full charge fires (cue cannon_fire, a white flash)
## and emits `fired`. Esc (or pause) emits `closed`. The offer is the one it
## was opened with, even if a clock rolls over meanwhile (Draft 44).

signal fired(hulk: HulkDef)
signal closed

const SPACE := Color("05060a")
const MASK := Color(0.0, 0.0, 0.0, 0.86)
const KEYHOLE_RIM := Color("30333c")
const FIELD_EDGE := Color(0.208, 0.839, 0.663, 0.25)
const RETICLE := Color("ebe7de")
const RETICLE_ON := Color("35d6a9")
const RING := Color("ffd23f")
const EVENT_ARROW := Color("35d6a9")
const QUEST := Rarity.QUEST_COLOR

var def: CannonDef
var content: LevelContent
var hulks: Array[HulkDef] = []
var aim: CannonAim
## Seconds the event hulk has left when the cannon opened.
var event_seconds_left: int = 0
## Run-start buffs (Draft 51): the rack picks into the loadout, paid for at
## the launch out of `bits`; the readout says what the Spacers sold you.
var progression := ProgressionContent.new()
var upgrades := Upgrades.new()
var loadout: Loadout
var bits: int = 0
## Cue position (the menu's audio pool is not in the world).
var cue_at := Vector2.ZERO
## Off in tests that drive the aim directly.
var capture_mouse: bool = true

var _stars := PackedVector2Array()
var _star_light := PackedFloat32Array()
var _colours: Array[Array] = []
var _hovered: int = -1
var _open_left: float = 0.0
var _flash_left: float = 0.0
var _fired_hulk: HulkDef
var _mouse_before: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _rng := RandomNumberGenerator.new()

@onready var _readout: CannonReadout = $Readout
@onready var _rack: StartBuffRack = $Rack


## Call before adding to the tree.
func open(cannon_def: CannonDef, level_content: LevelContent, offer: Array[HulkDef]) -> void:
	def = cannon_def
	content = level_content
	hulks = offer
	aim = CannonAim.new(def, hulks)
	_open_left = def.open_seconds
	for hulk: HulkDef in hulks:
		_colours.append(_biome_colours(hulk))
	_make_stars()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_mouse_before = Input.mouse_mode
	if capture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().root.window_input.connect(_on_window_input)
	_readout.hide()
	_rack.setup(loadout, progression.def, GameData.buffs(), bits)


func _exit_tree() -> void:
	if get_tree().root.window_input.is_connected(_on_window_input):
		get_tree().root.window_input.disconnect(_on_window_input)
	if capture_mouse:
		Input.mouse_mode = _mouse_before


func hovered() -> int:
	return _hovered


func readout() -> CannonReadout:
	return _readout


func rack() -> StartBuffRack:
	return _rack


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
	elif not _pick_buff(event):
		return
	get_viewport().set_input_as_handled()


## 1 to 6 (the mouse is captured here): picks that run-start buff or puts it
## back.
func _pick_buff(event: InputEvent) -> bool:
	for k: int in StartBuffRack.KEYS:
		if event.is_action_pressed("buff_pick_%d" % (k + 1)):
			var picked: bool = _rack.press(k)
			CueBus.play(&"start_buff_pick" if picked else &"kit_deny", cue_at)
			return true
	return false


func _fire_button(down: bool) -> void:
	if down:
		aim.press()
	elif aim.release():
		CueBus.play(&"cannon_release", cue_at)


func _window_to_game() -> float:
	var window: float = get_tree().root.get_visible_rect().size.x
	return get_viewport().get_visible_rect().size.x / maxf(window, 1.0)


func _process(delta: float) -> void:
	_open_left = maxf(_open_left - delta, 0.0)
	if _fired_hulk != null:
		_flash_left -= delta
		if _flash_left <= 0.0:
			var hulk: HulkDef = _fired_hulk
			set_process(false)
			fired.emit(hulk)
		queue_redraw()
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
	_flash_left = def.fire_flash_seconds
	CueBus.play(&"cannon_fire", cue_at)
	if capture_mouse:
		Input.mouse_mode = _mouse_before
	if _flash_left <= 0.0:
		set_process(false)
		fired.emit(_fired_hulk)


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
	)


func _biome_colours(hulk: HulkDef) -> Array[Color]:
	var colours: Array[Color] = []
	for id: String in hulk.biomes:
		var biome: BiomeDef = content.biomes.get(id)
		colours.append(biome.floor_tint if biome != null else HulkPicture.RIM)
	return colours


func _make_stars() -> void:
	_rng.seed = 7
	for k: int in def.stars:
		var angle: float = _rng.randf() * TAU
		var reach: float = sqrt(_rng.randf()) * (def.field_radius + 600.0)
		_stars.append(Vector2.from_angle(angle) * reach)
		_star_light.append(_rng.randf_range(0.3, 1.0))


func _draw() -> void:
	var centre: Vector2 = size * 0.5
	draw_rect(Rect2(Vector2.ZERO, size), SPACE)
	var k: float = aim.charge_fraction()
	var zoom: float = 1.0 + def.charge_zoom * k
	if _open_left > 0.0 and def.open_seconds > 0.0:
		zoom *= lerpf(1.0, 0.7, _open_left / def.open_seconds)
	var shake: float = def.charge_shake * k * k
	var view: Vector2 = aim.aim + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * shake
	var base := Transform2D(0.0, Vector2(zoom, zoom), 0.0, centre)
	draw_set_transform_matrix(base)
	_draw_space(view, base)
	draw_set_transform(Vector2.ZERO)
	_draw_keyhole(centre)
	_draw_arrows(centre)
	_draw_reticle(centre, k)
	_draw_fades()


func _draw_space(view: Vector2, base: Transform2D) -> void:
	var reach: float = def.keyhole_radius + 40.0
	for i: int in _stars.size():
		var at: Vector2 = _stars[i] - view * 0.9
		if absf(at.x) < reach and absf(at.y) < reach:
			draw_rect(Rect2(at.floor(), Vector2.ONE), Color(0.9, 0.9, 1.0, _star_light[i]))
	draw_arc(-view, def.field_radius, 0.0, TAU, 128, FIELD_EDGE, 2.0)
	for i: int in hulks.size():
		var at: Vector2 = aim.positions[i] - view
		var radius: float = aim.radii[i]
		if absf(at.x) > reach + radius or absf(at.y) > reach + radius:
			continue
		HulkPicture.draw(self, hulks[i], at, radius, _colours[i], base)
		if HulkReadout.has_quest(hulks[i], content):
			_draw_quest_marker(at + Vector2(0, -radius * 0.6 - 6.0))


func _draw_quest_marker(at: Vector2) -> void:
	draw_colored_polygon(
		PackedVector2Array([at + Vector2(0, -12), at + Vector2(8, 2), at + Vector2(-8, 2)]),
		QUEST,
	)


## Everything outside the keyhole is masked by a thick ring.
func _draw_keyhole(centre: Vector2) -> void:
	var outer: float = centre.length() + 4.0
	var mid: float = (def.keyhole_radius + outer) * 0.5
	draw_arc(centre, mid, 0.0, TAU, 96, MASK, outer - def.keyhole_radius)
	draw_arc(centre, def.keyhole_radius + 2.0, 0.0, TAU, 96, KEYHOLE_RIM, 6.0)


func _draw_arrows(centre: Vector2) -> void:
	for i: int in aim.out_of_view():
		var angle: float = (aim.positions[i] - aim.aim).angle()
		var tip: Vector2 = centre + Vector2.from_angle(angle) * (def.keyhole_radius - 18.0)
		draw_set_transform(tip, angle)
		var colour: Color = EVENT_ARROW if hulks[i].is_event else RETICLE
		draw_colored_polygon(
			PackedVector2Array([Vector2(12, 0), Vector2(-6, -8), Vector2(-6, 8)]),
			colour,
		)
	draw_set_transform(Vector2.ZERO)


func _draw_reticle(centre: Vector2, charge: float) -> void:
	var colour: Color = RETICLE_ON if _hovered >= 0 else RETICLE
	draw_arc(centre, 22.0, 0.0, TAU, 48, colour, 2.0)
	for dir: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(centre + dir * 10.0, centre + dir * 30.0, colour, 2.0)
	if charge > 0.0:
		draw_arc(centre, 38.0, -PI * 0.5, -PI * 0.5 + charge * TAU, 64, RING, 5.0)


func _draw_fades() -> void:
	if _open_left > 0.0 and def.open_seconds > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, _open_left / def.open_seconds))
	if _fired_hulk != null and def.fire_flash_seconds > 0.0:
		var light: float = clampf(_flash_left / def.fire_flash_seconds, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.98, 0.9, 1.0 - light))
