class_name LootLayer
extends Node2D
## The raid's loot on screen: draws the ground loot (GroundLootView child),
## turns RaidLoot's events into cues and keeps the HUD's BITS, HAUL and
## pickup toast current. The raid scene owns RaidLoot and steps it.

var loot: RaidLoot
var _view: GroundLootView
var _hud: Node


func setup(raid_loot: RaidLoot, hud: Node) -> void:
	loot = raid_loot
	_hud = hud
	_view = GroundLootView.new()
	_view.name = "Ground"
	add_child(_view)
	_view.setup(raid_loot.ground.capacity)


func view() -> GroundLootView:
	return _view


## Plays this tick's loot cues and shows toasts; then clears the events.
func emit_cues() -> void:
	_play(&"loot_burst", loot.bursts)
	for k: int in loot.burst_cues.size():
		CueBus.play(loot.burst_cues[k], loot.burst_cue_at[k])
	_play(&"pickup_bits", loot.picked_bits)
	_play(&"pickup_power", loot.picked_power)
	_play(&"pickup_item", loot.picked_items)
	_play(&"pickup_rare", loot.picked_rare)
	for def: ItemDef in loot.toasts:
		_hud.show_toast(def.name, Rarity.color(def.tier))
	loot.clear_events()


func sync(delta: float) -> void:
	_view.sync(loot.ground, delta)
	_hud.set_haul(loot.haul.bits, loot.haul.item_value(loot.catalog))


static func _play(id: StringName, positions: PackedVector2Array) -> void:
	for at: Vector2 in positions:
		CueBus.play(id, at)
