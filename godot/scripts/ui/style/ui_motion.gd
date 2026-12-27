class_name UiMotion
extends RefCounted
## The two moves of the design system: things slap on, and results stamp.
## Neither blocks input. A new call on the same node replaces the old one.

const SLAP_FROM := 24.0
const STAMP_SCALE := 1.4
const META := &"ui_motion"


## Slides in from the left and stops dead. `home` is where it rests.
static func slap(node: Control, home: Vector2) -> Tween:
	var tween: Tween = _fresh(node)
	node.position = home - Vector2(SLAP_FROM, 0.0)
	tween.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "position", home, UiStyle.SLAP)
	return tween


## Drops onto the screen from larger than life: totals, bursts, rank ups.
static func stamp(node: Control) -> Tween:
	var tween: Tween = _fresh(node)
	node.pivot_offset = node.size * 0.5
	node.scale = Vector2.ONE * STAMP_SCALE
	tween.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	tween.tween_property(node, "scale", Vector2.ONE, UiStyle.SLAP)
	return tween


static func _fresh(node: Control) -> Tween:
	if node.has_meta(META):
		var old: Tween = node.get_meta(META)
		if old != null and old.is_valid():
			old.kill()
	var made: Tween = node.create_tween()
	node.set_meta(META, made)
	return made
