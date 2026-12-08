class_name LassoView
extends Node2D
## Code-drawn lasso tendrils (art bible fx_lasso_tendril): a dark fleshy line
## from the lasso to its tip with a magenta core and a magenta tip (it is
## enemy fire), in flight and while it holds the player.

const FLESH := Color("2a0f1e")
const WIDTH := 4.0
const CORE_WIDTH := 1.5
const TIP_RADIUS := 3.5

var _segments := PackedVector2Array()


func sync(swarm: SwarmSim, lasso: LassoBehaviour, player_pos: Vector2) -> void:
	_segments.clear()
	for k: int in lasso.tendril_owners.size():
		var i: int = swarm.index_of_id(lasso.tendril_owners[k])
		if i >= 0:
			_segments.append(swarm.positions[i])
			_segments.append(lasso.tendril_tips[k])
	if lasso.is_holding():
		var holder: int = swarm.index_of_id(lasso.holder_id)
		if holder >= 0:
			_segments.append(swarm.positions[holder])
			_segments.append(player_pos)
	queue_redraw()


## Tendril lines drawn last sync (tests).
func line_count() -> int:
	return _segments.size() / 2


func _draw() -> void:
	for k: int in range(0, _segments.size(), 2):
		draw_line(_segments[k], _segments[k + 1], FLESH, WIDTH)
		draw_line(_segments[k], _segments[k + 1], RaidPalette.ENEMY_FIRE, CORE_WIDTH)
		draw_circle(_segments[k + 1], TIP_RADIUS, RaidPalette.ENEMY_FIRE)
