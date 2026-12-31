extends Resource

var save_path: String = "user://preferences.cfg"

@export_range(0, 100) var volume: int
@export var fullscreen: bool


func restore() -> void:
	var saved: ConfigFile = ConfigFile.new()
	if saved.load(save_path) == OK:
		volume = clampi(saved.get_value("audio", "volume", volume), 0, 100)
		fullscreen = saved.get_value("display", "fullscreen", fullscreen)
	apply_volume()
	apply_display()


func save() -> void:
	var saved: ConfigFile = ConfigFile.new()
	saved.set_value("audio", "volume", volume)
	saved.set_value("display", "fullscreen", fullscreen)
	var error: Error = saved.save(save_path)
	if error != OK:
		push_warning(error_string(error))


func apply_volume() -> void:
	var master: int = AudioServer.get_bus_index(&"Master")
	AudioServer.set_bus_mute(master, volume == 0)
	AudioServer.set_bus_volume_linear(master, volume / 100.0)


func apply_display() -> void:
	var mode: DisplayServer.WindowMode = (
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	)
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
