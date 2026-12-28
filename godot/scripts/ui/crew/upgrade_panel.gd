class_name UpgradePanel
extends VBoxContainer
## What an NPC sells for good, on CREW (Drafts 51 and 67): the ones of the open
## tiers with what each needs and what you have, BUY on the next one, TRACK on
## any; then what the shut tiers hold and which quest opens the next; then what
## you own.

var crew: Crew
var tree: TreeDef


func show_tree(owner_crew: Crew, shown_tree: TreeDef) -> void:
	crew = owner_crew
	tree = shown_tree
	ScreenParts.clear(self)
	if tree == null:
		return
	ScreenParts.styled(self, "UPGRADES", &"TitleS")
	var open: int = SideQuestRules.open_tier(crew.screen.profile, crew.screen.progression, tree.npc)
	for node: UpgradeNode in tree.nodes:
		if node.tier <= open and not _is_owned(node):
			_node(node)
	for tier: int in range(open + 1, UpgradeNode.TIERS + 1):
		_shut_tier(tier, tier == open + 1)
	_owned()


func _is_owned(node: UpgradeNode) -> bool:
	return crew.screen.profile.unlocks.has(node.id)


func _node(node: UpgradeNode) -> void:
	var screen: MothershipScreen = crew.screen
	var plate := PanelContainer.new()
	var is_next: bool = node == UpgradeRules.next_node(screen.profile, tree)
	plate.add_theme_stylebox_override(
		"panel",
		ScreenParts.strip_box(UiStyle.BRAND if is_next else UiStyle.SEAM),
	)
	add_child(plate)
	var line: HBoxContainer = ScreenParts.row(plate)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	ScreenParts.label(words, node.name, UiStyle.PAPER, true)
	parts_labels(words, node.parts, screen)
	var can: bool = is_next and UpgradeRules.can_buy_next(screen.profile, screen.progression, tree)
	if can:
		var bits: String = "BUY %s" % MothershipScreen.group(node.bits)
		var buy: Button = ScreenParts.button(line, bits, crew.buy_upgrade, &"PrimarySmall")
		buy.name = "Buy"
		_fit(buy)
		return
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 0)
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(side)
	_fit(track_button(side, crew.screen, node.id))
	var poor: bool = screen.profile.bit_pool.bits < node.bits
	var price: Label = ScreenParts.label(
		side,
		"%s bits" % MothershipScreen.group(node.bits),
		UiStyle.WARN_TEXT if poor else UiStyle.MUTE,
	)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


static func _fit(button: Button) -> void:
	button.custom_minimum_size = Vector2(98, 32)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## TRACK, or TRACKED and down while it is the one.
static func track_button(parent: Node, screen: MothershipScreen, id: String) -> Button:
	var on: bool = screen.profile.tracked == id
	var made: Button = ScreenParts.button(
		parent,
		"TRACKED" if on else "TRACK",
		screen.deeds.track.bind(id),
		&"TabButton",
	)
	made.name = "Track"
	made.toggle_mode = true
	made.set_pressed_no_signal(on)
	return made


## "Gyro core 1/2" for each part, what is short in red.
static func parts_labels(parent: Node, parts: Dictionary, screen: MothershipScreen) -> void:
	var line := HFlowContainer.new()
	line.add_theme_constant_override("h_separation", 12)
	line.add_theme_constant_override("v_separation", 0)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(line)
	for part: String in parts:
		var have: int = screen.profile.stash.count_of(part)
		var wanted: int = int(parts[part])
		ScreenParts.label(
			line,
			"%s %d/%d" % [screen.catalog.item(part).name, have, wanted],
			UiStyle.MUTE if have >= wanted else UiStyle.WARN_TEXT,
		)


func _shut_tier(tier: int, is_next: bool) -> void:
	var names := PackedStringArray()
	for node: UpgradeNode in tree.nodes:
		if node.tier == tier:
			names.append(node.name)
	if names.is_empty():
		return
	var words: String = "TIER %d" % tier
	var line: Array[SideQuestDef] = crew.screen.progression.line_of(tree.npc)
	if is_next and tier - 2 < line.size():
		words += ": finish %s" % line[tier - 2].name
	ScreenParts.label(self, words, UiStyle.QUEST if is_next else UiStyle.MUTE)
	ScreenParts.label(self, ". ".join(names), UiStyle.MUTE, true)


func _owned() -> void:
	var names := PackedStringArray()
	for node: UpgradeNode in tree.nodes:
		if _is_owned(node):
			names.append(node.name)
	if names.is_empty():
		return
	ScreenParts.label(self, "YOU OWN %d" % names.size())
	ScreenParts.label(self, ". ".join(names), UiStyle.MUTE, true)


func buy_button() -> Button:
	return find_child("Buy", true, false) as Button
