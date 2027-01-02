class_name MachineView
extends Node2D
## The part of the hulk's machines that goes over the creatures and you (Draft
## 86, art bible art_machine_*): the hauler's car, the fire, the coil's bolt and
## the maw's shut teeth. Enemy fire is drawn over all of it.

const ART := "res://assets/art/raid/machines/"
const HAULER := preload(ART + "hauler.png")
const HAULER_DOWN := preload(ART + "hauler_v.png")
const FIRE := preload(ART + "fire.png")
const MAW := preload(ART + "maw.png")
## The boom's arm, its pivot in the middle of the left edge; and its post.
const BOOM := preload(ART + "boom.png")
const BOOM_POST := preload(ART + "boom_post.png")
## Its shadow falls this far below it.
const BOOM_HEIGHT := Vector2(0, 10)
const TILE := RoomGrid.TILE
## Each picture of the car, and where in it the middle of its base is.
const CAR_SIZE := Vector2(192, 96)
const CAR_FOOT := Vector2(96, 64)
const CAR_DOWN_SIZE := Vector2(64, 240)
const CAR_DOWN_FOOT := Vector2(32, 144)
const LIGHT := Color("fff6c8", 0.10)
const LIGHT_REACH := 120.0
const FIRE_FRAMES := 4
const FIRE_FPS := 14.0
const FIRE_HEIGHT := 64.0
const FIRE_FOOT := 54.0
const EMBERS := 8
const EMBER := Color("ffae2a")
## The teeth stay shut this long after a bite.
const SHUT_SECONDS := 0.4
const BOLT_SECONDS := 0.22
const BOLT_BLUE := Color("5b8dff")
const BOLT_WHITE := Color("ffffff")
## The bolt changes shape so many times a second.
const BOLT_FLICKER := 30.0
const RING_BOLTS := 7
## The ball on the coil that the bolt leaves from, from the middle of its base.
const COIL_TOP := Vector2(0, -40)

var machines: RaidMachines
var player: RaidPlayer


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if machines == null:
		return
	var seen: Rect2 = MachineFloorView.view_of(player)
	for run: MachineRun in machines.machines:
		if not run.area.grow(maxf(run.def.radius, FIRE_HEIGHT)).intersects(seen):
			continue
		match run.def.id:
			MachineDef.HAULER:
				if run.is_on():
					_draw_car(run)
			MachineDef.FIRE_PIPE:
				_draw_fire(run)
			MachineDef.ARC_COIL:
				_draw_crackle(run)
			MachineDef.MAW:
				_draw_teeth(run)
			MachineDef.BOOM:
				_draw_boom(run)
	if machines.seconds - machines.sparked_at < BOLT_SECONDS:
		for k: int in range(0, machines.sparks.size(), 2):
			var from: Vector2 = machines.sparks[k]
			if machines.solid_at(RoomGrid.world_to_cell(from)).has_area():
				from += COIL_TOP
			_draw_bolt(from, machines.sparks[k + 1], k, 3.0)


## Only the part outside the walls it comes from and goes into.
func _draw_car(run: MachineRun) -> void:
	var car: Rect2 = run.car()
	draw_rect(run.danger(), Color(0, 0, 0, 0.35))
	_draw_lights(run, car)
	var down: bool = run.site.vertical
	var size: Vector2 = CAR_DOWN_SIZE if down else CAR_SIZE
	var corner: Vector2 = (car.get_center() - (CAR_DOWN_FOOT if down else CAR_FOOT)).round()
	var shown: Rect2 = run.area
	if down: # It comes out from under the wall's face.
		shown = shown.grow_individual(0, TILE, 0, 0)
	else:
		shown = shown.grow_individual(0, size.y, 0, size.y)
	var rect: Rect2 = Rect2(corner, size).intersection(shown)
	if rect.has_area():
		var from := Rect2(rect.position - corner, rect.size)
		draw_texture_rect_region(HAULER_DOWN if down else HAULER, rect, from)


func _draw_lights(run: MachineRun, car: Rect2) -> void:
	var ahead: Vector2 = (Vector2.DOWN if run.site.vertical else Vector2.RIGHT) * run.way()
	var side: Vector2 = ahead.orthogonal()
	var nose: Vector2 = car.get_center() + ahead * run.def.length * 0.5
	var room: float = run.area.end[1 if run.site.vertical else 0] - nose[
		1 if run.site.vertical else 0
	]
	if run.way() < 0:
		room = run.run_length() - room
	if not run.area.has_point(nose):
		return
	var reach: float = minf(LIGHT_REACH, room)
	var wide: float = lerpf(3.0, 18.0, reach / LIGHT_REACH)
	for lamp: float in [-15.0, 15.0]:
		var at: Vector2 = nose + side * lamp
		var far: Vector2 = at + ahead * reach
		draw_colored_polygon(
			PackedVector2Array(
				[at - side * 3.0, far - side * wide, far + side * wide, at + side * 3.0],
			),
			LIGHT,
		)


func _draw_fire(run: MachineRun) -> void:
	if run.clock.state == MachineClock.State.TELL:
		_draw_embers(run)
	if not run.is_on():
		return
	var frame: int = int(run.clock.since * FIRE_FPS)
	for tile: int in 4:
		var foot: Vector2 = run.area.position + Vector2(tile * TILE, TILE * 0.5)
		if run.site.vertical:
			foot = run.area.position + Vector2(0.0, (tile + 0.5) * TILE)
		for row: int in 2: # Two flames deep, the nearer in front.
			var look: int = (frame + tile + row * 2) % FIRE_FRAMES
			var column: int = (tile + row * 2) % 4
			var at: Vector2 = foot + Vector2(0.0, row * 14.0 - 6.0 - FIRE_FOOT)
			var from := Rect2(column * TILE, look * FIRE_HEIGHT, TILE, FIRE_HEIGHT)
			draw_texture_rect_region(FIRE, Rect2(at, from.size), from)


## Sparks lifting off the grate before it lights.
func _draw_embers(run: MachineRun) -> void:
	for k: int in EMBERS:
		var rise: float = fposmod(run.clock.since * 2.2 + _roll(k, 1), 1.0)
		var at: Vector2 = run.area.position + run.area.size * Vector2(_roll(k, 2), _roll(k, 3))
		at.y -= rise * 26.0
		draw_rect(Rect2(at.round(), Vector2(2, 3)), Color(EMBER, 1.0 - rise))


## Small sparks as it charges, reaching further; then all round the ring.
func _draw_crackle(run: MachineRun) -> void:
	var on: bool = run.is_on()
	if run.clock.state == MachineClock.State.QUIET:
		return
	var reach: float = run.def.radius if on else lerpf(44.0, run.def.radius, run.clock.progress)
	var count: int = RING_BOLTS if on else 1 + floori(run.clock.progress * 4.0)
	var top: Vector2 = run.middle + COIL_TOP
	var now: int = int(machines.seconds * BOLT_FLICKER)
	for k: int in count:
		var way := Vector2.from_angle((k + _roll(k, now)) * TAU / count)
		var from: Vector2 = top if on else run.middle + way * 34.0
		_draw_bolt(from, run.middle + way * reach, k, 2.0 if on else 1.0)


func _draw_bolt(from: Vector2, to: Vector2, id: int, width: float) -> void:
	var steps: int = maxi(2, int(from.distance_to(to) / 14.0))
	var now: int = int(machines.seconds * BOLT_FLICKER)
	var side: Vector2 = from.direction_to(to).orthogonal()
	var path := PackedVector2Array([from])
	for k: int in range(1, steps):
		var bend: float = (_roll(id * 31 + k, now) - 0.5) * 14.0
		path.append(from.lerp(to, float(k) / steps) + side * bend)
	path.append(to)
	if width > 1.0:
		draw_polyline(path, BOLT_BLUE, width + 2.0)
	draw_polyline(path, BOLT_WHITE, width)


func _draw_teeth(run: MachineRun) -> void:
	if MachineFloorView.maw_frame(run) == 3:
		var size: float = MachineFloorView.MAW_FRAME
		draw_texture_rect_region(MAW, run.area, Rect2(3.0 * size, 0, size, size))


func _draw_boom(run: MachineRun) -> void:
	var size: Vector2 = BOOM.get_size()
	var box := Rect2(Vector2(0, -size.y * 0.5), size)
	var turn: float = run.arm().angle()
	draw_set_transform(run.middle + BOOM_HEIGHT, turn)
	draw_texture_rect(BOOM, box, false, Color(0, 0, 0, 0.35))
	draw_set_transform(run.middle, turn)
	draw_texture_rect(BOOM, box, false)
	draw_set_transform(Vector2.ZERO)
	draw_texture(BOOM_POST, (run.middle - BOOM_POST.get_size() * 0.5).round())


## The same 0 to 1 for the same numbers: a picture needs no dice.
static func _roll(a: int, b: int) -> float:
	return float(absi(hash(Vector2i(a, b))) % 1000) / 1000.0
