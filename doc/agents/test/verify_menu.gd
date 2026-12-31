extends SceneTree
## Run with a desktop display. Uses the game's own viewport, not OS input.

const Main = preload("res://main.gd")
const Preferences = preload("res://ui/preferences.gd")
const TITLE := "MarshHeros"
const VERSION := "0.17"
const LAKE_TERRAIN := 2
const CAPTURE_DIR := "res://../doc/agents/test/v" + VERSION + "/"
var main: Main
var failed: bool = false
var save_path: String = "user://test_%d.cfg" % OS.get_process_id()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _settle() -> void:
	for frame: int in 5:
		await process_frame
	await RenderingServer.frame_post_draw


func _capture(name: String) -> void:
	await _settle()
	var folder := ProjectSettings.globalize_path(CAPTURE_DIR)
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		_check(false, "Create screenshot directory " + folder)
		return
	var err: Error = root.get_texture().get_image().save_png(folder.path_join(name + ".png"))
	_check(err == OK, "Save " + name)


func _check_menu() -> void:
	_check(main.tr("TITLE") == TITLE, "Localization")
	var version := main.get_node_or_null("%Version") as Label
	_check(ProjectSettings.get_setting("application/config/version") == VERSION, "Project version")
	_check(version and version.is_visible_in_tree() and version.text == "v" + VERSION, "Visible menu version")
	var title_visible := false
	var foreground: Dictionary[Control, Color] = {}
	for control: Control in main.menu.find_children("*", "Control", true, false):
		if not control.is_visible_in_tree():
			continue
		var label := control as Label
		if label and label.atr(label.text) == TITLE:
			title_visible = true
		if label or control is BaseButton:
			foreground[control] = control.self_modulate
			control.self_modulate = Color.TRANSPARENT
	_check(title_visible, "Visible menu title should be " + TITLE)
	# 仅暂时隐去文字和按钮，逐像素检查实际渲染的背景，不限定节点名或颜色。
	await _settle()
	var background := root.get_texture().get_image()
	for control in foreground:
		control.self_modulate = foreground[control]
	var pixels := background.get_data()
	background.fill(background.get_pixel(0, 0))
	_check(pixels == background.get_data(), "Menu background should be a solid color")
	await _settle()


func _check_lake_view() -> void:
	for key: String in ["%Soldier", "%Bandit", "%Rogue", "%Turtle"]:
		var piece := main.board.get_node_or_null(key) as Node2D
		_check(piece and piece.is_visible_in_tree() and root.get_visible_rect().grow(-32).has_point(
				piece.get_global_transform_with_canvas().origin), key + " should be visible at spawn")
	var field := main.board.get_node("%Field") as TileMapLayer
	var to_screen := field.get_global_transform_with_canvas()
	for cell in field.get_used_cells():
		if field.get_cell_tile_data(cell).terrain == LAKE_TERRAIN and root.get_visible_rect().has_point(
				to_screen * field.map_to_local(cell)):
			return
	_check(false, "Lake should be visible at spawn")


func _click(point: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	for down: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = point
		root.push_input(event, true)
	await _settle()


func _button(key: String) -> void:
	var owner: Node = main.settings if key in ["Fullscreen", "Done"] else main
	var control: Control = owner.get_node("%" + key)
	await _click(control.get_global_rect().get_center())


func _run() -> void:
	main = load("res://main.tscn").instantiate() as Main
	main.preferences.save_path = save_path
	root.add_child(main)
	await _capture("menu")
	await _check_menu()
	await _button("Options")
	_check(main.settings.visible, "Settings button")
	await _capture("settings")
	await _click(main.settings.volume.get_global_rect().position + Vector2(1.0, main.settings.volume.size.y / 2.0))
	_check(AudioServer.is_bus_mute(0), "Mute at zero")
	main.settings.volume.value = 37.0
	_check(not AudioServer.is_bus_mute(0), "Unmute")
	_check(is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.37), "Master volume")
	await _button("Fullscreen")
	_check(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN, "Fullscreen")
	await _button("Done")
	_check(not main.settings.visible, "Close dialog")
	var restored: Preferences = Preferences.new()
	restored.save_path = save_path
	restored.restore()
	_check(restored.volume == 37 and restored.fullscreen, "Saved settings")
	await _button("Start")
	if main.board != null:
		await _click(root.get_visible_rect().get_center())
		_check(main.board._selected, "Select in fullscreen")
		await _button("Back")
	else:
		_check(false, "Fullscreen start button")
	await _button("Options")
	await _button("Fullscreen")
	_check(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED, "Windowed")
	await _button("Done")
	await _button("Start")
	if main.board != null:
		await _capture("field")
		_check_lake_view()
		await _click(root.get_visible_rect().get_center())
		_check(main.board._selected, "Select in windowed mode")
		await _capture("selected")
		await _button("Back")
	else:
		_check(false, "Windowed start button")
	_check(main.menu.visible and main.board == null, "Return to menu")
	await create_timer(0.25).timeout
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("Menu checks: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
