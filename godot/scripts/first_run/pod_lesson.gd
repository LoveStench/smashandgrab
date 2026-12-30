class_name PodLesson
extends RefCounted
## The first run's step on the pod screen (Draft 94): RETURN HOME, once everything fits.


## Puts the lesson over `pod` if this save still has it to come.
static func add_to(pod: PodScreen, profile: Profile) -> void:
	var holds: Callable = func(when: String) -> bool:
		return when == "fits" and pod.sort.can_launch()
	var next: LessonDef = FirstRun.next(profile, GameData.first_run(), "pod", holds)
	if next == null:
		return
	var mask: LessonMask = LessonMask.make(next, pod.launch_button().get_global_rect())
	mask.pressed.connect(
		func() -> void:
			FirstRun.see(profile, next.id)
			mask.queue_free()
			pod.try_launch(),
	)
	mask.skip_asked.connect(
		func() -> void:
			FirstRun.see(profile, next.id)
			mask.queue_free(),
	)
	pod.add_child(mask)
