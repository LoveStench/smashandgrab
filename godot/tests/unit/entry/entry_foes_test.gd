extends GdUnitTestSuite
## EntryFoes (Stage 6): paths, firing, damage and the laser's target.

const SIZE := Vector2(400, 500)


func _def(pattern: String = "none") -> EntryFoeDef:
	var def := EntryFoeDef.new()
	def.id = "dummy"
	def.health = 20.0
	def.radius = 10.0
	def.speed = 100.0
	def.pattern = pattern
	def.bullets = 1 if pattern != "none" else 0
	def.bullet_speed = 100.0
	def.fire_every = 0.5
	def.first_shot = 0.2
	return def


func _foes(pattern: String = "none", cap: int = 8) -> EntryFoes:
	var defs: Array[EntryFoeDef] = [_def(pattern)]
	return EntryFoes.new(defs, cap, SIZE)


func _spawn(path: String = "dive", x: float = 0.5) -> EntrySpawn:
	var spawn := EntrySpawn.new()
	spawn.foe = "dummy"
	spawn.path = path
	spawn.x = x
	spawn.stop_y = 0.2
	spawn.hold = 1.0
	return spawn


func _bullets() -> BulletField:
	return BulletField.new(64, SIZE)


func test_entry_foes_add_enters_above_the_top_at_its_lane() -> void:
	var foes: EntryFoes = _foes()
	assert_bool(foes.add(_spawn("dive", 0.25))).is_true()
	assert_vector(foes.positions[0]).is_equal(Vector2(100, -10))


func test_entry_foes_add_unknown_kind_is_refused() -> void:
	var foes: EntryFoes = _foes()
	var spawn: EntrySpawn = _spawn()
	spawn.foe = "nobody"
	assert_bool(foes.add(spawn)).is_false()


func test_entry_foes_full_pool_refuses() -> void:
	var foes: EntryFoes = _foes("none", 1)
	foes.add(_spawn())
	assert_bool(foes.add(_spawn())).is_false()
	assert_int(foes.refused).is_equal(1)


func test_entry_foes_dive_moves_straight_down() -> void:
	var foes: EntryFoes = _foes()
	foes.add(_spawn("dive"))
	foes.step(0.5, _bullets(), Vector2.ZERO, 1.0)
	assert_vector(foes.positions[0]).is_equal(Vector2(200, 40))


func test_entry_foes_sweep_weaves_sideways() -> void:
	var foes: EntryFoes = _foes()
	foes.add(_spawn("sweep"))
	foes.step(0.5, _bullets(), Vector2.ZERO, 1.0)
	assert_float(foes.positions[0].x).is_not_equal(200.0)


func test_entry_foes_hover_stops_holds_then_leaves() -> void:
	var foes: EntryFoes = _foes()
	foes.add(_spawn("hover"))
	for k: int in 20:
		foes.step(0.1, _bullets(), Vector2.ZERO, 1.0)
	assert_float(foes.positions[0].y).is_equal(100.0)
	for k: int in 12:
		foes.step(0.1, _bullets(), Vector2.ZERO, 1.0)
	assert_float(foes.positions[0].y).is_greater(100.0)


func test_entry_foes_leaving_the_bottom_are_removed() -> void:
	var foes: EntryFoes = _foes()
	foes.add(_spawn("dive"))
	for k: int in 60:
		foes.step(0.1, _bullets(), Vector2.ZERO, 1.0)
	assert_int(foes.count).is_equal(0)


func test_entry_foes_fire_after_first_shot_once_on_screen() -> void:
	var foes: EntryFoes = _foes("fan")
	var bullets: BulletField = _bullets()
	foes.add(_spawn("dive"))
	foes.step(0.05, bullets, Vector2.ZERO, 1.0)
	assert_int(bullets.count).is_equal(0)
	for k: int in 5:
		foes.step(0.05, bullets, Vector2.ZERO, 1.0)
	assert_int(bullets.count).is_equal(1)


func test_entry_foes_do_not_fire_above_the_screen() -> void:
	var foes: EntryFoes = _foes("fan")
	var bullets: BulletField = _bullets()
	foes.add(_spawn("dive"))
	foes.positions[0] = Vector2(200, -50)
	foes.step(1.0 / 60.0, bullets, Vector2.ZERO, 1.0)
	assert_int(bullets.count).is_equal(0)


func test_entry_foes_damage_kills_at_zero_health() -> void:
	var foes: EntryFoes = _foes()
	foes.add(_spawn())
	assert_bool(foes.damage(0, 10.0)).is_false()
	assert_bool(foes.damage(0, 10.0)).is_true()


func test_entry_foes_damage_flashes() -> void:
	var foes: EntryFoes = _foes()
	foes.add(_spawn())
	foes.damage(0, 1.0)
	assert_float(foes.flashes[0]).is_greater(0.0)


func test_entry_foes_laser_targets_the_lowest_foe_in_the_column() -> void:
	var foes: EntryFoes = _foes()
	foes.add(_spawn("dive", 0.5))
	foes.add(_spawn("dive", 0.5))
	foes.add(_spawn("dive", 0.1))
	foes.positions[0] = Vector2(200, 50)
	foes.positions[1] = Vector2(205, 150)
	foes.positions[2] = Vector2(40, 300)
	assert_int(foes.laser_target(200.0, 5.0, 400.0)).is_equal(1)


func test_entry_foes_laser_ignores_foes_below_the_ship() -> void:
	var foes: EntryFoes = _foes()
	foes.add(_spawn("dive", 0.5))
	foes.positions[0] = Vector2(200, 450)
	assert_int(foes.laser_target(200.0, 5.0, 400.0)).is_equal(-1)


func test_entry_foes_remove_keeps_the_others() -> void:
	var foes: EntryFoes = _foes()
	foes.add(_spawn("dive", 0.1))
	foes.add(_spawn("dive", 0.9))
	foes.remove(0)
	assert_int(foes.count).is_equal(1)
	assert_float(foes.positions[0].x).is_equal(360.0)
