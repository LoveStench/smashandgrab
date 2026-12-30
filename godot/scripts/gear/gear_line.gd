class_name GearLine
extends RefCounted
## One line a piece of gear could have: a stat and its grade.

var stat: String = ""
var grade: int = 0


static func make(of_stat: String, of_grade: int) -> GearLine:
	var line := GearLine.new()
	line.stat = of_stat
	line.grade = of_grade
	return line


## Line `k` of `piece`, or null if it has none there.
static func of(piece: PodSlot, k: int) -> GearLine:
	if piece == null or k < 0 or k >= piece.buffs.size():
		return null
	return make(piece.buffs[k], piece.grade_of(k))
