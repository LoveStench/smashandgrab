class_name PodPlate
extends Control
## The life pod you set off (art bible hud_pod_plate; Draft 98): one line on a
## plate at the top centre, over a bar that fills until the pod is ready.

const BAR := Rect2(10, 23, 220, 12)
const WORDS_AT := Vector2(120, 17)

var text: String = ""
var share: float = 0.0
var ready_now: bool = false


## Stamps in when the pod is set off, and again when it is ready.
func show_pod(pods: PodSet) -> void:
	if not visible or pods.ready != ready_now:
		UiMotion.stamp(self)
	var before: Array = [text, ready_now, HudParts.filled(BAR.size.x, share)]
	visible = true
	ready_now = pods.ready
	share = 1.0 if pods.ready else pods.progress()
	text = "LIFE POD READY"
	if not pods.ready:
		text = "LIFE POD READY IN %d" % ceili(pods.seconds_left())
	elif pods.is_boarding():
		text = "BOARDING"
	if before != [text, ready_now, HudParts.filled(BAR.size.x, share)]:
		queue_redraw()


func _draw() -> void:
	HudParts.plate(self, Rect2(Vector2.ZERO, size))
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	HudParts.words(self, WORDS_AT, text, UiStyle.PAPER, UiStyle.SMALL, middle, 0)
	HudParts.bar(self, BAR, share, RaidPalette.OXYGEN if ready_now else RaidPalette.VIGNETTE)
