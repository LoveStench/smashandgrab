class_name LootLayer
extends Node2D
## The raid's loot on screen: draws the bit pixels (BitGrainView child,
## underneath) and the ground loot (GroundLootView child),
## turns RaidLoot's events into cues and keeps the HUD's BITS, HAUL and
## pickup toast current. The raid scene owns RaidLoot and steps it.

var loot: RaidLoot
var _view: GroundLootView
var _glow: QuestGlow
var _grain_view: BitGrainView
## Microseconds the last sync() spent drawing bit pixels (perf probes).
var grain_view_usec: int = 0
var _hud: Node
var _full_tags: FullTags


func setup(raid_loot: RaidLoot, hud: Node) -> void:
	loot = raid_loot
	_hud = hud
	_grain_view = BitGrainView.new()
	_grain_view.name = "Bits"
	add_child(_grain_view)
	_grain_view.setup(raid_loot.ground.grains.capacity, raid_loot.rules)
	_glow = QuestGlow.new()
	_glow.name = "QuestGlow"
	add_child(_glow)
	_view = GroundLootView.new()
	_view.name = "Ground"
	add_child(_view)
	_view.setup(raid_loot.ground.capacity)
	_full_tags = FullTags.new()
	_full_tags.name = "FullTags"
	add_child(_full_tags)


func view() -> GroundLootView:
	return _view


func grain_view() -> BitGrainView:
	return _grain_view


## Plays this tick's loot cues and shows toasts; then clears the events.
func emit_cues() -> void:
	_play(&"loot_burst", loot.bursts)
	for k: int in loot.burst_cues.size():
		CueBus.play(loot.burst_cues[k], loot.burst_cue_at[k])
	_play(&"blueprint_drop", loot.blueprints_at)
	if not loot.blueprint_names.is_empty():
		_hud.show_message("BLUEPRINT: %s" % loot.blueprint_names[0].to_upper(), 2.5)
	_play(&"part_drop", loot.parts_at)
	_play(&"lucky_drop", loot.lucky_at)
	if not loot.lucky_at.is_empty():
		_hud.show_message("LUCKY DROP", 2.5)
	_play(&"pickup_bits", loot.picked_bits)
	_play(&"pickup_power", loot.picked_power)
	_play(&"pickup_item", loot.picked_items)
	_play(&"pickup_rare", loot.picked_rare)
	for def: ItemDef in loot.toasts:
		_hud.show_toast(
			def.name,
			Rarity.color(def.tier),
			def,
			loot.catalog,
			loot.tracked_words(def.id),
		)
	loot.clear_events()


func sync(delta: float, player_pos: Vector2 = Vector2.INF) -> void:
	var grain_start: int = Time.get_ticks_usec()
	_grain_view.sync(loot.ground.grains)
	grain_view_usec = Time.get_ticks_usec() - grain_start
	_view.sync(loot.ground, delta)
	_glow.sync(loot.ground, delta)
	_full_tags.sync(loot.ground, player_pos)
	_hud.set_haul(loot.haul.bits, loot.haul.item_value(loot.catalog))


static func _play(id: StringName, positions: PackedVector2Array) -> void:
	for at: Vector2 in positions:
		CueBus.play(id, at)
