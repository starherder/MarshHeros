extends SceneTree


func _initialize() -> void:
	var path: String = OS.get_cmdline_user_args()[0].path_join("Godot-LICENSE.txt")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		quit(1)
		return
	file.store_line(Engine.get_license_text())
	for component: Dictionary in Engine.get_copyright_info():
		file.store_line(component.name)
		for part: Dictionary in component.parts:
			for attribution: String in part.copyright:
				file.store_line(attribution)
			file.store_line(part.license)
	var licenses: Dictionary = Engine.get_license_info()
	for name: String in licenses:
		file.store_line(name)
		file.store_line(licenses[name])
	file.close()
	quit()
