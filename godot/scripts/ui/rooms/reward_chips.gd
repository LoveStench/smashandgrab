class_name RewardChips
extends RefCounted
## What a bounty brings, as a row of chips (Drafts 70 and 94): what it opens, the
## bits, then the items. The board and the talk box draw the same row.

const TALL := 26.0
const GAP := 8.0


static func draw(on: CanvasItem, at: Vector2, notice: QuestNotice, catalog: ItemCatalog) -> void:
	if not notice.opens.is_empty():
		var wide: float = Ink.wide(notice.opens, &"TitleS") + 16.0
		var chip := Rect2(at, Vector2(wide, TALL))
		on.draw_rect(chip, UiStyle.department(notice.npc))
		Ink.say(on, notice.opens, chip, &"TitleS", UiStyle.INK, Ink.CENTRE)
		at.x += wide + GAP
	if notice.bits > 0:
		var words: String = MothershipScreen.group(notice.bits)
		var chip := Rect2(at, Vector2(Ink.bits_wide(words, false) + 16.0, TALL))
		on.draw_rect(chip, UiStyle.PLATE)
		Ink.bits(on, words, chip, false, UiStyle.BITS, Ink.CENTRE)
		at.x += chip.size.x + GAP
	for id: String in notice.items:
		at.x += _item(on, at, catalog.item(id), int(notice.items[id])) + GAP


static func _item(on: CanvasItem, at: Vector2, item: ItemDef, amount: int) -> float:
	var gun: bool = item.kind == "weapon"
	var many: String = str(amount) if amount > 1 else ""
	var chip := Rect2(at, Vector2(68.0 if gun else 30.0 + Ink.wide(many), TALL))
	on.draw_rect(chip, UiStyle.PLATE)
	if gun and Ink.gun(on, item.weapon, chip.get_center(), 1.0):
		return chip.size.x
	Ink.icon(on, item.icon, at + Vector2(14, 13), 1.0)
	Ink.say(on, many, Rect2(at + Vector2(26, 0), Vector2(30, TALL)))
	return chip.size.x
