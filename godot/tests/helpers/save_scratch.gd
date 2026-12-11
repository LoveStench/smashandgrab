class_name SaveScratch
extends RefCounted
## A throwaway save folder under user:// for save tests: fresh per test,
## removed afterwards, never the real `user://saves`.


static func make() -> String:
	var root: String = "user://test_saves_%d_%d" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(root)
	return root


static func remove(root: String) -> void:
	var dir: DirAccess = DirAccess.open(root)
	if dir == null:
		return
	for file: String in dir.get_files():
		dir.remove(file)
	DirAccess.remove_absolute(root)


static func bytes(file: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(file)
