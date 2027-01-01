class_name RaidPointers
extends RefCounted
## The HUD's three small arrows (Drafts 102 and 106): to a life pod, the hulk's prize and a bounty's
## item. Each points at the exit to take, never at a wall, and counts the walk in
## metres (RouteGuide). It looks again ten times a second.

const LOOK_EVERY := 0.1
## Another pod must be this much less of a walk to take the arrow over.
const SHORTER := 96.0
## In arm's reach nothing needs leading.
const REACH := 96.0

var guide: RouteGuide
var _level: RaidLevel
var _wait: float = 0.0
var _pod: int = PodSet.NONE


func _init(level: RaidLevel, route_guide: RouteGuide) -> void:
	_level = level
	guide = route_guide


func step(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = LOOK_EVERY
	look()


## Everything look() would search for at the start of a raid.
func things() -> PackedVector2Array:
	var found := PackedVector2Array(_level.run.pods.positions)
	if _level.prize != null:
		found.append(_level.prize.at)
	var spots: PackedVector2Array = QuestGlow.spots_of(_level.loot.ground)
	if not spots.is_empty():
		found.append(_nearest(spots))
	return found


func look() -> void:
	guide.freshen()
	_to_pod()
	_to_prize()
	_to_quest()
	_level.hud().stack_arrows()


func _way(to: Vector2) -> RouteGuide.Way:
	var from: Vector2 = _level.player.position
	return RouteGuide.Way.new() if from.distance_to(to) < REACH else guide.way(from, to)


func _offset(to: Vector2) -> Vector2:
	return to - _level.player.camera.get_screen_center_position()


func _to_pod() -> void:
	var pods: PodSet = _level.run.pods
	var i: int = PodSet.NONE if _level.is_ended() else _pick_pod(pods)
	if i == PodSet.NONE:
		_level.hud().hide_pod_arrow()
		return
	var at: Vector2 = pods.positions[i]
	# Red while the Scorpion hunts you: this is the way out.
	var hunted: bool = _level.scorpion.scorpion.is_hunting()
	_level.hud().colour_pod_arrow(RaidPalette.WAVE if hunted else RaidPalette.OXYGEN)
	_level.hud().point_to_pod(_offset(at), pods.alarm_active() or hunted, _way(at))


## The one set off, else the one that is the shortest walk.
func _pick_pod(pods: PodSet) -> int:
	if pods.active != PodSet.NONE:
		return pods.active
	var walks := PackedFloat32Array()
	for at: Vector2 in pods.positions:
		walks.append(guide.way(_level.player.position, at).walk)
	var best: int = PodSet.NONE
	for i: int in walks.size():
		if walks[i] < INF and (best == PodSet.NONE or walks[i] < walks[best]):
			best = i
	if best == PodSet.NONE:
		return pods.pointed(_level.player.position)
	if _pod == PodSet.NONE or walks[best] < walks[_pod] - SHORTER:
		_pod = best
	return _pod


## Until it is taken or a life pod is set off.
func _to_prize() -> void:
	var prize: RaidPrize = _level.prize
	if _is_leaving() or prize == null or prize.is_taken():
		_level.hud().hide_prize_arrow()
		return
	_level.hud().point_to_prize(_offset(prize.at), prize.def.name, _way(prize.at))


## The nearest bounty item on the floor, on the same terms.
func _to_quest() -> void:
	var spots: PackedVector2Array = QuestGlow.spots_of(_level.loot.ground)
	if _is_leaving() or spots.is_empty():
		_level.hud().hide_quest_arrow()
		return
	var nearest: Vector2 = _nearest(spots)
	_level.hud().point_to_quest(_offset(nearest), "BOUNTY", _way(nearest))


func _nearest(spots: PackedVector2Array) -> Vector2:
	var from: Vector2 = _level.player.position
	var nearest: Vector2 = spots[0]
	for at: Vector2 in spots:
		if at.distance_to(from) < nearest.distance_to(from):
			nearest = at
	return nearest


func _is_leaving() -> bool:
	return _level.is_ended() or _level.run.pods.alarm_active()
