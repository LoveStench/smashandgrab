class_name SlowLog
extends RefCounted
## Writes what held a frame up to the game's log (dev builds only), so a hitch
## that the owner sees in the launch can be traced to its cause.

const SLOW_MSEC := 6.0


## `what` began at `from_usec` (Time.get_ticks_usec) and is over now.
static func note(what: String, from_usec: int) -> void:
	note_msec(what, (Time.get_ticks_usec() - from_usec) / 1000.0)


static func note_msec(what: String, msec: float, slow: float = SLOW_MSEC) -> void:
	if msec >= slow and OS.is_debug_build():
		print("SLOW %s %.1f ms" % [what, msec])
