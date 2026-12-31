class_name QuestNotice
extends RefCounted
## One paper on the bounty board (Draft 70): the quest a giver has for you now, how
## far it is and what it brings, for the board to draw. Pure.

enum State {
	OFFER,
	OPEN,
	READY,
}

## Giver -> [the category on the chip, how they sign].
const GIVERS := {
	"chief_engineer_lee": ["SHIP", "Lee"],
	"mabel_brasswell": ["GUNS", "Mabel"],
	"the_good_doctor": ["BODY", "The Doctor"],
	"bay_boss_gideon": ["STORY", "Gideon"],
	"mother_umbra": ["ALTAR", "Mother Umbra"],
}

## How a paper with no name on it is signed.
const NOBODY := "?"

var npc: String = ""
## Whoever left it is not aboard yet.
var is_unsigned: bool = false
var id: String = ""
var title: String = ""
var goal: String = ""
## What the giver wrote.
var line: String = ""
## What they say when you hand it in, a line at a time, and after.
var talk := PackedStringArray()
var line_done: String = ""
var icon: String = ""
var state: State = State.OFFER
var have: int = 0
var need: int = 1
var bits: int = 0
var items: Dictionary = { }
## "GUNS 3": the tier it opens, or "" for one that only pays.
var opens: String = ""


## The papers on the board now, in order. A giver with nothing left has none.
static func all(
	news: DeckNews,
	profile: Profile,
	catalog: ItemCatalog,
	content: LevelContent,
) -> Array[QuestNotice]:
	var found: Array[QuestNotice] = []
	for giver: String in news.signers():
		var story: QuestDef = news.story_of(giver)
		if story != null and QuestRules.state_of(profile, story) != QuestRules.DONE:
			found.append(_story(story, profile, content))
			continue
		var side: SideQuestDef = news.side_of(giver)
		if side != null:
			var made: QuestNotice = _side(side, profile, catalog)
			if not Arrivals.is_here(profile, giver):
				made._hide_name()
			found.append(made)
	return found


static func _story(quest: QuestDef, profile: Profile, content: LevelContent) -> QuestNotice:
	var made := QuestNotice.new()
	made.npc = quest.giver
	made.id = quest.id
	made.title = quest.name
	var biome: BiomeDef = content.biomes.get(quest.biome)
	made.goal = "Find it in %s hulks" % (biome.name if biome != null else quest.biome)
	made.icon = quest.item
	made.bits = quest.reward_bits
	made.items = quest.reward_items
	made.line = quest.line_open
	made._hears(quest.talk, quest.line_ready, quest.line_done)
	if QuestRules.is_available(profile, quest):
		made.line = quest.line_available if not quest.line_available.is_empty() else quest.line_open
	elif QuestRules.can_hand_in(profile, quest):
		made.state = State.READY
		made.line = quest.line_ready
		made.have = 1
	else:
		made.state = State.OPEN
	return made


static func _side(quest: SideQuestDef, profile: Profile, catalog: ItemCatalog) -> QuestNotice:
	var made := QuestNotice.new()
	made.npc = quest.npc
	made.id = quest.id
	made.title = quest.name
	made.goal = quest.text
	made.line = quest.line_open
	made._hears(quest.talk, quest.line_ready, quest.line_done)
	made.icon = icon_for(quest.objective, catalog)
	made.bits = quest.reward_bits
	made.items = quest.reward_items
	made.need = quest.objective.count
	made.have = SideQuestRules.progress(profile, quest)
	if SideQuestRules.is_ready(profile, quest):
		made.state = State.READY
		made.line = quest.line_ready
	elif SideQuestRules.state_of(profile, quest) == QuestRules.ACTIVE:
		made.state = State.OPEN
	if not quest.is_radiant():
		# A tree's first quest opens tier 2; the altar has no tier 1 to start with.
		var tier: int = quest.order if quest.npc == RitualDef.KEEPER else quest.order + 1
		made.opens = "%s %d" % [category(quest.npc), tier]
	return made


func _hears(lines: Array, ready: String, done: String) -> void:
	talk = PackedStringArray(lines) if not lines.is_empty() else PackedStringArray([ready])
	line_done = done


## Nobody to hand it in to, and nothing that says who it is from.
func _hide_name() -> void:
	is_unsigned = true
	opens = ""
	if state == State.READY:
		state = State.OPEN


## The name at the foot of the paper.
func signed() -> String:
	return NOBODY if is_unsigned else signature(npc)


static func category(giver: String) -> String:
	return GIVERS[giver][0] if GIVERS.has(giver) else ""


static func signature(giver: String) -> String:
	return GIVERS[giver][1] if GIVERS.has(giver) else ""


## The picture of what it asks for (UiIcons or LootIcons).
static func icon_for(objective: ObjectiveDef, catalog: ItemCatalog) -> String:
	var item: ItemDef = catalog.item(objective.item)
	if item != null:
		return item.icon
	if LootIcons.NAMES.has(objective.weapon):
		return objective.weapon
	if objective.kind in ["launch", "extract"]:
		var is_rite: bool = not objective.called_by.is_empty() or objective.kind == "launch"
		return "altar" if is_rite else "launch"
	if objective.kind == "craft":
		return "bench"
	if objective.item_kind == "blueprint":
		return "blueprint"
	return "part_rust" if objective.kind == "bring" else "part_meat"
