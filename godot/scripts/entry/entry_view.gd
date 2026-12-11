class_name EntryView
extends Node2D
## Draws the shmup in field space (placed at the field's top left): foes from
## the raid's creature atlases (turned to face down), power-up diamonds in
## their buff's colour, the spread shots, the laser, the ship with its
## always-visible core, gore pops, defence pulse rings and the buff-lost
## flash. Enemy bullets are one MultiMesh (CLAUDE.md bullet budget).
## Placeholder art (docs/art-bible.md, Stage 6).

const SHIP_TEXTURE := preload("res://assets/art/entry/ship.png")
const BULLET_TEXTURE := preload("res://assets/art/entry/enemy_bullet.png")
const POWER_UP_TEXTURE := preload("res://assets/art/entry/power_up.png")
const BULLET_SIZE := Vector2(10, 10)
const SHOT_COLOUR := Color("ffcc33")
const SHOT_CORE := Color("fff6c8")
const LASER_EDGE := Color("ffcc33")
const LASER_CORE := Color("fff6c8")
const CORE_RING := Color("35d6a9")
const PULSE_COLOUR := Color("ffb04a")
const LOST_COLOUR := Color("ff6b6b")
const GORE := [Color("6b2f4f"), Color("8d4a6c"), Color("2a0f1e")]
const POP_SECONDS := 0.35
const PULSE_SECONDS := 0.45
const PULSE_REACH := 560.0
const LOST_SECONDS := 0.4
const GUARD_BLINK_MSEC := 60
const FLIGHT_START_Y := 620.0

var level: EntryLevel
## [position, age] of gore pops, pulse rings and buff-lost flashes.
var pops: Array[Vector3] = []
var rings: Array[Vector3] = []
var losses: Array[Vector3] = []

var _bullets: MultiMeshInstance2D
var _foe_textures: Array[Texture2D] = []
var _frame_size: Array[Vector2] = []


func setup(entry_level: EntryLevel) -> void:
	level = entry_level
	position = level.field_origin
	for foe: EntryFoeDef in level.run.foes.defs:
		var texture: Texture2D = load("res://assets/art/raid/%s.png" % foe.sprite)
		var variants: int = maxi(GameData.enemy(foe.sprite).variants, 1)
		_foe_textures.append(texture)
		_frame_size.append(Vector2(texture.get_width() / float(variants), texture.get_height()))
	_bullets = MultiMeshInstance2D.new()
	_bullets.name = "Bullets"
	_bullets.texture = BULLET_TEXTURE
	var mesh := QuadMesh.new()
	mesh.size = BULLET_SIZE
	_bullets.multimesh = MultiMesh.new()
	_bullets.multimesh.mesh = mesh
	_bullets.multimesh.transform_format = MultiMesh.TRANSFORM_2D
	_bullets.multimesh.instance_count = level.run.bullets.capacity
	_bullets.multimesh.visible_instance_count = 0
	add_child(_bullets)


## Starts the effects for this step's events.
func note_events(run: EntryRun) -> void:
	for k: int in run.events.size():
		var at: Vector2 = run.event_at[k]
		match run.events[k]:
			&"entry_foe_pop":
				pops.append(Vector3(at.x, at.y, 0.0))
			&"defence_pulse":
				rings.append(Vector3(at.x, at.y, 0.0))
			&"buff_lost", &"ship_hit":
				losses.append(Vector3(at.x, at.y, 0.0))


## Ages the effects and copies the bullets into the MultiMesh.
func sync(delta: float) -> void:
	_age(pops, delta, POP_SECONDS)
	_age(rings, delta, PULSE_SECONDS)
	_age(losses, delta, LOST_SECONDS)
	var field: BulletField = level.run.bullets
	var mm: MultiMesh = _bullets.multimesh
	for i: int in field.count:
		mm.set_instance_transform_2d(i, Transform2D(0.0, field.positions[i]))
	mm.visible_instance_count = field.count
	queue_redraw()


func _draw() -> void:
	var phase: EntrySequence.Phase = level.sequence.phase
	if phase == EntrySequence.Phase.FLASH:
		return
	_draw_foes()
	_draw_power_ups()
	_draw_shots()
	_draw_laser()
	_draw_pops()
	_draw_ship(phase)
	_draw_rings()


func _draw_foes() -> void:
	var foes: EntryFoes = level.run.foes
	for i: int in foes.count:
		var kind: int = foes.kinds[i]
		var frame: Vector2 = _frame_size[kind]
		draw_set_transform(foes.positions[i], PI / 2.0)
		var tint: Color = Color(3, 3, 3) if foes.flashes[i] > 0.0 else Color.WHITE
		draw_texture_rect_region(
			_foe_textures[kind],
			Rect2(-frame / 2.0, frame),
			Rect2(Vector2.ZERO, frame),
			tint,
		)
	draw_set_transform(Vector2.ZERO)


func _draw_power_ups() -> void:
	var ups: PowerUps = level.run.power_ups
	var size: Vector2 = POWER_UP_TEXTURE.get_size()
	for i: int in ups.count():
		var buff: BuffDef = level.run.buffs.buff_def(ups.buffs[i])
		var colour := Color(buff.colour) if buff != null else Color.WHITE
		draw_texture(POWER_UP_TEXTURE, ups.positions[i] - size / 2.0, colour)


func _draw_shots() -> void:
	var shots: BulletField = level.run.shots
	for i: int in shots.count:
		var at: Vector2 = shots.positions[i]
		draw_rect(Rect2(at - Vector2(1.5, 6), Vector2(3, 12)), SHOT_COLOUR)
		draw_rect(Rect2(at - Vector2(0.5, 4), Vector2(1, 8)), SHOT_CORE)


func _draw_laser() -> void:
	var run: EntryRun = level.run
	if run.laser_end_y < 0.0:
		return
	var ship: Vector2 = run.ship.position
	var width: float = run.def.laser_width
	var top: float = run.laser_end_y
	draw_rect(Rect2(ship.x - width / 2.0, top, width, ship.y - top), LASER_EDGE)
	draw_rect(Rect2(ship.x - width / 6.0, top, width / 3.0, ship.y - top), LASER_CORE)


func _draw_ship(phase: EntrySequence.Phase) -> void:
	var at: Vector2 = level.run.ship.position
	if phase == EntrySequence.Phase.FLIGHT:
		var t: float = level.sequence.progress()
		at.y = lerpf(FLIGHT_START_Y, at.y, 1.0 - pow(1.0 - t, 3.0))
	if phase >= EntrySequence.Phase.RUSH:
		return
	var alpha: float = 1.0
	if level.run.ship.is_guarded() and (Time.get_ticks_msec() / GUARD_BLINK_MSEC) % 2 == 0:
		alpha = 0.4
	draw_texture(SHIP_TEXTURE, at - SHIP_TEXTURE.get_size() / 2.0, Color(1, 1, 1, alpha))
	var core: float = level.run.def.core_radius
	draw_circle(at, core + 1.5, CORE_RING)
	draw_circle(at, core, Color.WHITE)


func _draw_pops() -> void:
	for pop: Vector3 in pops:
		var t: float = pop.z / POP_SECONDS
		var centre := Vector2(pop.x, pop.y)
		for k: int in 8:
			var dir := Vector2.from_angle(TAU * k / 8.0 + float(k % 3))
			var colour: Color = GORE[k % 3]
			colour.a = 1.0 - t
			draw_rect(Rect2(centre + dir * (4.0 + 26.0 * t) - Vector2(2, 2), Vector2(4, 4)), colour)


func _draw_rings() -> void:
	for ring: Vector3 in rings:
		var t: float = ring.z / PULSE_SECONDS
		var colour := PULSE_COLOUR
		colour.a = 1.0 - t
		draw_arc(Vector2(ring.x, ring.y), 12.0 + PULSE_REACH * t, 0.0, TAU, 64, colour, 6.0)
	for loss: Vector3 in losses:
		var colour := LOST_COLOUR
		colour.a = 1.0 - loss.z / LOST_SECONDS
		draw_arc(Vector2(loss.x, loss.y), 18.0, 0.0, TAU, 24, colour, 3.0)


static func _age(list: Array[Vector3], delta: float, life: float) -> void:
	var i: int = 0
	while i < list.size():
		list[i].z += delta
		if list[i].z >= life:
			list.remove_at(i)
		else:
			i += 1
