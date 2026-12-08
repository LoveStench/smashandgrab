class_name ScreenshotWindow
extends RefCounted
## Screenshot suites need the runner's window to draw frames. Windows does not
## present a window that is behind others or unfocused, so captures stalled
## until someone clicked it. This brings it to the front and keeps it on top
## for the suite, then restores it.


static func raise() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	DisplayServer.window_move_to_foreground()
	DisplayServer.window_request_attention()


static func release() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, false)
