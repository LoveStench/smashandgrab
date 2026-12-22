class_name UpgradePanel
extends VBoxContainer
## An NPC's UPGRADES list on COMMS (Draft 51): the tree as one line, tier by
## tier, each with what it costs and what you have. Only the next one has a
## BUY button; the rest of a shut tier is faint.

signal said(news: String)

const SHUT_ALPHA := 0.45

var screen: MothershipScreen
var tree: TreeDef


func show_tree(owner_screen: MothershipScreen, shown_tree: TreeDef) -> void:
	screen = owner_screen
	tree = shown_tree
	ScreenParts.clear(self)
	if tree == null:
		return
	var open: int = SideQuestRules.open_tier(screen.profile, screen.progression, tree.npc)
	var tier: int = 0
	for node: UpgradeNode in tree.nodes:
		if node.tier != tier:
			tier = node.tier
			_heading(tier, open)
		_node(node, tier <= open)


func next() -> UpgradeNode:
	return UpgradeRules.next_node(screen.profile, tree)


## Buys the next upgrade, or says what is in the way.
func buy_next() -> void:
	var node: UpgradeNode = next()
	if node == null:
		return
	var result: UpgradeRules.Verdict = UpgradeRules.buy(
		screen.profile,
		screen.progression,
		tree,
		node,
	)
	if result != UpgradeRules.Verdict.OK:
		screen.play(&"kit_deny")
		said.emit(refusal(result, node))
		return
	screen.play(&"upgrade_buy")
	said.emit("Bought: %s." % node.name)
	screen.changed(true)


func refusal(result: UpgradeRules.Verdict, node: UpgradeNode) -> String:
	match result:
		UpgradeRules.Verdict.NO_BITS:
			return "Not enough bits: %d needed" % node.bits
		UpgradeRules.Verdict.NO_PARTS:
			return "Not enough parts in the stash"
		UpgradeRules.Verdict.TIER_LOCKED:
			return "Finish side quest %d to open tier %d" % [node.tier - 1, node.tier]
	return "Buy the one before it first"


func _heading(tier: int, open: int) -> void:
	var words: String = "TIER %d" % tier
	if tier > open:
		words += " · opens with side quest %d" % (tier - 1)
	ScreenParts.label(
		self,
		words,
		MothershipScreen.MUTE if tier <= open else MothershipScreen.FAINT,
	)


func _node(node: UpgradeNode, is_open: bool) -> void:
	var owned: bool = screen.profile.unlocks.has(node.id)
	var is_next: bool = node == next()
	var line: HBoxContainer = ScreenParts.row(self)
	line.modulate.a = 1.0 if is_open else SHUT_ALPHA
	ScreenParts.label(line, "◆" if owned else "◇", _colour(node, owned), 16)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	ScreenParts.label(words, node.name, _colour(node, owned), 13)
	if owned:
		ScreenParts.label(line, "OWNED", MothershipScreen.TEAL)
		return
	_cost(words, node)
	if is_next and is_open:
		var buy: Button = ScreenParts.button(line, "BUY", buy_next)
		buy.name = "Buy"
		buy.custom_minimum_size = Vector2(70, 28)
		buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy.disabled = not UpgradeRules.can_buy_next(screen.profile, screen.progression, tree)


func _colour(node: UpgradeNode, owned: bool) -> Color:
	if node.big:
		return MothershipScreen.GOLD
	return MothershipScreen.TEAL if owned else MothershipScreen.INK


## "80 bits  8 scrap plating (22)  4 reagent vial (0)", what is short in red.
func _cost(parent: Node, node: UpgradeNode) -> void:
	var line := HFlowContainer.new()
	line.add_theme_constant_override("h_separation", 12)
	line.add_theme_constant_override("v_separation", 0)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(line)
	var short: bool = screen.profile.bit_pool.bits < node.bits
	ScreenParts.label(
		line,
		"%d bits" % node.bits,
		MothershipScreen.DANGER if short else MothershipScreen.MUTE,
		11,
	)
	parts_labels(line, node.parts, screen)


## One label per component wanted, with how many are in the stash.
static func parts_labels(line: Node, parts: Dictionary, owner_screen: MothershipScreen) -> void:
	for part: String in parts:
		var have: int = owner_screen.profile.stash.count_of(part)
		var wanted: int = int(parts[part])
		ScreenParts.label(
			line,
			"%d %s (%d)" % [wanted, owner_screen.item_name(part).to_lower(), have],
			MothershipScreen.MUTE if have >= wanted else MothershipScreen.DANGER,
			11,
		)
