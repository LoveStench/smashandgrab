class_name DevTools
extends RefCounted
## Whether the developer's keys, panels and text work. They do in the editor and
## in debug builds; a release build has none of them.

static var on: bool = OS.is_debug_build()
