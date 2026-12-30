class_name TestGear
extends RefCounted
## Pieces of gear with set lines, for tests of the bench (Draft 88).


static func piece(
	uid: int,
	id: String,
	lines: Array[String] = ["max_health", "light"],
	grades: Array[int] = [0, 0],
) -> PodSlot:
	var made: PodSlot = PodSlot.make(uid, id, 1)
	made.buffs = PackedStringArray(lines)
	made.grades = PackedInt32Array(grades)
	return made


## A bench where everything has one round price and the fabricator is open.
static func bench(price: int = 10) -> BenchDef:
	var def := BenchDef.new()
	def.reroll_bits = [price, price, price, price]
	def.inherit_bits = [price, price, price, price]
	def.copy_bits = [price, price, price, price]
	def.fabricator_from_level = 0
	return def
