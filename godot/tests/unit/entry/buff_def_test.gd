extends GdUnitTestSuite
## BuffDef (Stage 6, D3): what a buff shows and the lint's own rules.


func _buff(stat: String, amount: float) -> BuffDef:
	var def := BuffDef.new()
	def.short = "X"
	def.stat = stat
	def.amount = amount
	return def


func _data(short: String, colour: String, stat: String, amount: float) -> Dictionary:
	return { "short": short, "colour": colour, "stat": stat, "amount": amount }


func test_buff_def_percent_stat_shows_a_percentage() -> void:
	assert_str(_buff("damage", 0.1).bonus_text(2)).is_equal("+20%")


func test_buff_def_health_shows_points() -> void:
	assert_str(_buff("max_health", 15.0).bonus_text(1)).is_equal("+15")


func test_buff_def_oxygen_shows_seconds() -> void:
	assert_str(_buff("oxygen", 20.0).bonus_text(3)).is_equal("+60 s")


func test_buff_def_label_joins_short_and_bonus() -> void:
	assert_str(_buff("magnet", 0.25).label(1)).is_equal("X +25%")


func test_buff_def_cross_check_clean() -> void:
	assert_array(Array(BuffDef.cross_check(_data("DMG", "e85d5d", "damage", 0.1)))).is_empty()


func test_buff_def_cross_check_short_too_long() -> void:
	var problems: PackedStringArray = BuffDef.cross_check(
		_data("DAMAGEUPX", "e85d5d", "damage", 0.1)
	)
	assert_int(problems.size()).is_equal(1)


func test_buff_def_cross_check_bad_colour() -> void:
	var problems: PackedStringArray = BuffDef.cross_check(_data("DMG", "nope!", "damage", 0.1))
	assert_int(problems.size()).is_equal(1)


func test_buff_def_cross_check_percent_over_one() -> void:
	var problems: PackedStringArray = BuffDef.cross_check(_data("DMG", "e85d5d", "damage", 10.0))
	assert_int(problems.size()).is_equal(1)


func test_buff_def_cross_check_flat_stat_may_exceed_one() -> void:
	assert_array(Array(BuffDef.cross_check(_data("HP", "5ee05e", "max_health", 15.0)))).is_empty()
