extends SceneTree

func _initialize() -> void:
	var broken := 0
	for dir: String in ["res://scripts", "res://shaders"]:
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".gd"):
				var s := load(dir.path_join(file)) as Script
				if s == null or not s.can_instantiate():
					broken += 1
					printerr("BROKEN ", file)
	quit(1 if broken > 0 else 0)
