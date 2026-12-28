@tool
extends EditorPlugin

## Test-only editor probe. It observes the ResourceManager main-screen tab and dock,
## optionally activates that tab, saves a report/screenshot, then closes the editor.

const TARGET_PLUGIN := "res://addons/resource_manager/plugin.cfg"

var _started := false
var _out_dir := ""
var _tag := "run"
var _wait_ms := 30000
var _expect_target := true
var _reload_type := ""
var _expect_rows := -1
var _toggle_test := false
var _report: Dictionary = {}


func _enter_tree() -> void:
	if _started:
		return
	_started = true
	_out_dir = _arg_value("--acceptance-out=", ProjectSettings.globalize_path("user://rm_acceptance_probe"))
	_tag = _arg_value("--acceptance-tag=", "run")
	_wait_ms = int(_arg_value("--acceptance-wait-ms=", "30000"))
	_expect_target = _arg_value("--acceptance-expect-resource-manager=", "1") == "1"
	_reload_type = _arg_value("--acceptance-reload-type=", "")
	_expect_rows = int(_arg_value("--acceptance-expect-rows=", "-1"))
	_toggle_test = _arg_value("--acceptance-toggle-test=", "0") == "1"
	call_deferred("_run_probe")


func _arg_value(prefix: String, fallback: String) -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return argument.trim_prefix(prefix)
	return fallback


func _wait_frames(count: int) -> void:
	for _index in range(count):
		if not is_inside_tree() or get_tree() == null:
			return
		await get_tree().process_frame


func _wait_seconds(seconds: float) -> void:
	if not is_inside_tree() or get_tree() == null:
		return
	await get_tree().create_timer(seconds).timeout


func _script_path(node: Node) -> String:
	var node_script: Variant = node.get_script()
	if node_script is Script:
		return str((node_script as Script).resource_path)
	return ""


func _collect_buttons(root_node: Node) -> Array:
	var result: Array = []
	_collect_buttons_recursive(root_node, result)
	return result


func _collect_buttons_recursive(node: Node, result: Array) -> void:
	for child in node.get_children():
		if child is Button:
			var button := child as Button
			# Keep only visible buttons: hidden inspector widgets make a full dump huge.
			if button.is_visible_in_tree():
				result.append({
					"node_name": str(button.name),
					"class": button.get_class(),
					"text": str(button.text),
					"tooltip": str(button.tooltip_text),
					"disabled": button.disabled,
					"toggle_mode": button.toggle_mode,
					"button_pressed": button.button_pressed,
					"node_path": str(button.get_path()),
				})
		_collect_buttons_recursive(child, result)


func _collect_top_area_controls(node: Node, result: Array, limit: int = 180) -> void:
	if result.size() >= limit:
		return
	for child in node.get_children():
		if result.size() >= limit:
			return
		if child is Control:
			var control := child as Control
			if control.is_visible_in_tree():
				var rect := control.get_global_rect()
				if rect.size.x > 0 and rect.size.y > 0 and rect.position.y < 70 and rect.end.y > 0:
					var entry := {
						"node_name": str(control.name),
						"class": control.get_class(),
						"rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y],
						"node_path": str(control.get_path()),
					}
					if control is Button:
						entry["text"] = (control as Button).text
						entry["tooltip"] = (control as Button).tooltip_text
					elif control is Label:
						entry["text"] = (control as Label).text
					elif control is TabBar:
						var tab_texts: Array = []
						for index in range((control as TabBar).tab_count):
							tab_texts.append((control as TabBar).get_tab_title(index))
						entry["tabs"] = tab_texts
						entry["current_tab"] = (control as TabBar).current_tab
					result.append(entry)
		_collect_top_area_controls(child, result, limit)


func _find_target_button() -> Button:
	var editor_root := get_tree().root
	if editor_root == null:
		return null
	return _find_target_button_recursive(editor_root)


func _find_target_button_recursive(node: Node) -> Button:
	for child in node.get_children():
		if child is Button:
			var button := child as Button
			if button.is_visible_in_tree():
				var normalized := button.text.replace(" ", "").replace("_", "").to_lower()
				var tooltip_normalized := button.tooltip_text.replace(" ", "").replace("_", "").to_lower()
				if normalized.contains("resourcemanager") or tooltip_normalized.contains("resourcemanager"):
					return button
		var nested := _find_target_button_recursive(child)
		if nested != null:
			return nested
	return null


func _find_resource_manager_tab(root_node: Node) -> Dictionary:
	if root_node is CanvasItem and not (root_node as CanvasItem).is_visible_in_tree():
		return {}
	if root_node is TabBar:
		var tab_bar := root_node as TabBar
		for index in range(tab_bar.tab_count):
			var normalized := tab_bar.get_tab_title(index).replace(" ", "").replace("_", "").to_lower()
			if normalized.contains("resourcemanager"):
				return {"bar": tab_bar, "index": index}
	for child in root_node.get_children():
		var found := _find_resource_manager_tab(child)
		if not found.is_empty():
			return found
	return {}


func _inject_left_click(position: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	Input.parse_input_event(motion)
	await _wait_frames(1)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = position
	press.global_position = position
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(press)
	await _wait_frames(1)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = position
	release.global_position = position
	release.button_mask = 0
	Input.parse_input_event(release)


func _find_target_dock() -> Node:
	var editor_root := get_tree().root
	if editor_root == null:
		return null
	return _find_target_dock_recursive(editor_root)


func _find_target_dock_recursive(node: Node) -> Node:
	for child in node.get_children():
		if _script_path(child).begins_with("res://addons/resource_manager/"):
			return child
		var nested := _find_target_dock_recursive(child)
		if nested != null:
			return nested
	return null


func _node_chain(node: Node) -> Array:
	var chain: Array = []
	var current: Node = node
	while current != null:
		var visible_value: Variant = null
		var visible_in_tree_value: Variant = null
		if current is CanvasItem:
			visible_value = (current as CanvasItem).visible
			visible_in_tree_value = (current as CanvasItem).is_visible_in_tree()
		chain.append({
			"node_name": str(current.name),
			"class": current.get_class(),
			"script": _script_path(current),
			"visible": visible_value,
			"visible_in_tree": visible_in_tree_value,
		})
		current = current.get_parent()
	return chain


func _shown_in_tree(node: Node) -> bool:
	return node is CanvasItem and (node as CanvasItem).is_visible_in_tree()


func _main_screen_children_info() -> Array:
	var result: Array = []
	var main_screen := EditorInterface.get_editor_main_screen()
	if main_screen == null:
		return result
	for child in main_screen.get_children():
		var visible_value: Variant = null
		if child is CanvasItem:
			visible_value = (child as CanvasItem).visible
		result.append({
			"node_name": str(child.name),
			"class": child.get_class(),
			"visible": visible_value,
			"script": _script_path(child),
		})
	return result


func _visible_texts_in(root_node: Node, limit: int = 250) -> Array:
	var result: Array = []
	_collect_visible_texts(root_node, result, limit)
	return result


func _collect_visible_texts(node: Node, result: Array, limit: int) -> void:
	if result.size() >= limit:
		return
	for child in node.get_children():
		if result.size() >= limit:
			return
		if child is CanvasItem and not (child as CanvasItem).is_visible_in_tree():
			continue
		var text := ""
		if child is Button:
			text = str((child as Button).text)
		elif child is Label:
			text = str((child as Label).text)
		elif child is LineEdit:
			text = str((child as LineEdit).placeholder_text)
		if not text.strip_edges().is_empty():
			result.append({
				"node_name": str(child.name),
				"class": child.get_class(),
				"text": text,
				"node_path": str(child.get_path()),
			})
		_collect_visible_texts(child, result, limit)


func _collect_one_row_values(node: Node, result: Array) -> void:
	for child in node.get_children():
		if child is LineEdit:
			result.append({"class": "LineEdit", "value": (child as LineEdit).text})
		elif child is SpinBox:
			result.append({"class": "SpinBox", "value": (child as SpinBox).value})
		elif child is OptionButton:
			var option := child as OptionButton
			var selected_text := option.get_item_text(option.selected) if option.selected >= 0 else ""
			result.append({"class": "OptionButton", "value": selected_text, "index": option.selected})
		elif child is CheckBox:
			result.append({"class": "CheckBox", "value": (child as CheckBox).button_pressed})
		elif child is ColorPickerButton:
			result.append({"class": "ColorPickerButton", "value": (child as ColorPickerButton).color.to_html()})
		elif child is BaseButton:
			result.append({
				"class": child.get_class(),
				"text": (child as Button).text,
				"tooltip": (child as Button).tooltip_text,
			})
		_collect_one_row_values(child, result)


func _collect_rows(data_box: Control) -> Array:
	var rows: Array = []
	for row in data_box.get_children():
		var values: Array = []
		_collect_one_row_values(row, values)
		rows.append({"node_name": str(row.name), "value_count": values.size(), "values": values})
	return rows


func _collect_header_texts(header_box: Control) -> Array:
	var headers: Array = []
	for child in header_box.get_children():
		if child is Label:
			headers.append(str((child as Label).text))
	return headers


func _capture(file_path: String) -> Dictionary:
	if DisplayServer.get_name().to_lower() == "headless":
		return {"ok": false, "reason": "headless_display_no_screenshot"}
	# Do not await RenderingServer.frame_post_draw here: an idle editor may stop
	# rendering frames, leaving that signal pending indefinitely. The viewport
	# texture already contains the latest drawn frame after the preceding waits.
	var viewport := get_viewport()
	if viewport == null:
		return {"ok": false, "reason": "no_root_viewport"}
	var texture := viewport.get_texture()
	if texture == null:
		return {"ok": false, "reason": "no_viewport_texture"}
	var image := texture.get_image()
	if image == null or image.is_empty():
		return {"ok": false, "reason": "empty_viewport_image"}
	var save_error := image.save_png(file_path)
	return {
		"ok": save_error == OK,
		"error": save_error,
		"width": image.get_width(),
		"height": image.get_height(),
		"path": file_path,
	}


func _write_json_file(file_path: String, data: Dictionary) -> bool:
	var output_file := FileAccess.open(file_path, FileAccess.WRITE)
	if output_file == null:
		push_error("RM acceptance probe could not write %s (error %d)" % [file_path, FileAccess.get_open_error()])
		return false
	output_file.store_string(JSON.stringify(data, "\t"))
	output_file.close()
	return true


func _write_progress(stage: String) -> void:
	_report["current_stage"] = stage
	_write_json_file(_out_dir.path_join("editor_probe_progress_%s.json" % _tag), _report)


func _exercise_rm_table(dock_node: Node, phase: String) -> Dictionary:
	var result: Dictionary = {
		"phase": phase,
		"dock_present": dock_node != null,
		"reload_type": _reload_type,
		"expected_rows": _expect_rows,
		"reload_button_pressed": false,
		"table_row_count": -1,
		"table_ok": false,
	}
	if dock_node == null:
		return result
	var selector := dock_node.get_node_or_null("%ResourceTypes") as OptionButton
	var reload_button := dock_node.get_node_or_null("%Reload") as Button
	var data_box := dock_node.get_node_or_null("%Data") as Control
	var header_box := dock_node.get_node_or_null("%ColumnHeaders") as Control
	var title_label := dock_node.get_node_or_null("%Title") as Label
	result["type_selector_found"] = selector != null
	result["reload_button_found"] = reload_button != null
	result["data_box_found"] = data_box != null
	result["header_box_found"] = header_box != null
	var options: Array = []
	var chosen := -1
	if selector != null:
		for index in range(selector.item_count):
			options.append(selector.get_item_text(index))
			if selector.get_item_text(index) == _reload_type:
				chosen = index
		if chosen >= 0:
			selector.select(chosen)
			selector.item_selected.emit(chosen)
		result["selected_type"] = selector.get_item_text(selector.selected) if selector.selected >= 0 else ""
	result["resource_type_options"] = options
	result["chosen_type_index"] = chosen
	result["table_title"] = title_label.text if title_label != null else ""
	if chosen >= 0 and reload_button != null:
		reload_button.pressed.emit()
		await _wait_frames(8)
		await _wait_seconds(0.4)
		result["reload_button_pressed"] = true
		if data_box != null:
			result["table_rows"] = _collect_rows(data_box)
			result["table_row_count"] = data_box.get_child_count()
		if header_box != null:
			result["table_header_texts"] = _collect_header_texts(header_box)
			result["table_header_count"] = header_box.get_child_count()
		result["table_title_after_reload"] = title_label.text if title_label != null else ""
		result["table_ok"] = _expect_rows >= 0 and result["table_row_count"] == _expect_rows
	result["visible_texts_in_dock_after_reload"] = _visible_texts_in(dock_node, 350)
	return result


func _run_probe() -> void:
	var started_at := Time.get_datetime_string_from_system(false, true)
	var out_error := DirAccess.make_dir_recursive_absolute(_out_dir)
	var report_path := _out_dir.path_join("editor_probe_report_%s.json" % _tag)
	_report = {
		"started_at_local": started_at,
		"tag": _tag,
		"engine": Engine.get_version_info(),
		"editor_hint": Engine.is_editor_hint(),
		"display_driver": DisplayServer.get_name(),
		"project_path": ProjectSettings.globalize_path("res://"),
		"user_data_dir": OS.get_user_data_dir(),
		"out_dir": _out_dir,
		"out_dir_error": out_error,
		"target_plugin": TARGET_PLUGIN,
		"expect_target": _expect_target,
	}
	_report["saved_enabled_plugins"] = ProjectSettings.get_setting("editor_plugins/enabled", PackedStringArray())
	_report["plugin_cfg_exists"] = ResourceLoader.exists(TARGET_PLUGIN) or FileAccess.file_exists(TARGET_PLUGIN)
	_report["is_plugin_enabled_api"] = EditorInterface.is_plugin_enabled(TARGET_PLUGIN)
	_write_progress("initialized")

	await _wait_frames(3)
	_write_progress("initial_frames_done")
	var deadline := Time.get_ticks_msec() + _wait_ms
	var button := _find_target_button()
	var tab_info := _find_resource_manager_tab(get_tree().root)
	while button == null and tab_info.is_empty() and Time.get_ticks_msec() < deadline:
		await _wait_frames(1)
		button = _find_target_button()
		tab_info = _find_resource_manager_tab(get_tree().root)
	_report["target_button_found"] = button != null
	_report["target_tab_found_initial"] = not tab_info.is_empty()
	_report["button_wait_ms"] = _wait_ms
	_write_progress("target_search_finished")

	# Let the initial import/settings layout settle before reading or capturing the UI.
	var settle_deadline := Time.get_ticks_msec() + 10000
	var file_system: EditorFileSystem = EditorInterface.get_resource_filesystem()
	while file_system != null and file_system.is_scanning() and Time.get_ticks_msec() < settle_deadline:
		await _wait_frames(1)
	await _wait_seconds(2.0)
	_write_progress("filesystem_settled")

	var editor_root := get_tree().root
	_report["visible_buttons_before_switch"] = _collect_buttons(editor_root)
	var top_controls: Array = []
	_collect_top_area_controls(editor_root, top_controls)
	_report["top_area_controls_before_switch"] = top_controls
	_report["main_screen_children_before_switch"] = _main_screen_children_info()
	var dock_before: Node = _find_target_dock()
	_report["dock_found_before_switch"] = dock_before != null
	_report["dock_visible_before_switch"] = _shown_in_tree(dock_before)

	# Refresh after the wait because the editor can rebuild its top bar during startup.
	button = _find_target_button()
	tab_info = _find_resource_manager_tab(get_tree().root)
	var target_tab := tab_info.get("bar") as TabBar
	var target_tab_index := int(tab_info.get("index", -1))
	_report["target_tab_found"] = target_tab != null
	_report["target_tab_index"] = target_tab_index
	_report["target_tab_title"] = target_tab.get_tab_title(target_tab_index) if target_tab != null else ""
	_report["target_tab_path"] = str(target_tab.get_path()) if target_tab != null else ""
	_report["tab_current_at_settle"] = target_tab.current_tab if target_tab != null else -1
	_report["dock_visible_at_settle"] = _shown_in_tree(dock_before)
	_report["forced_non_target_screen"] = ""
	# Saved editor layouts can reopen on ResourceManager. Switch away first so that the
	# following injected mouse click must actually select the ResourceManager tab.
	if target_tab != null and _expect_target:
		var currently_on_target := target_tab.current_tab == target_tab_index
		var currently_visible := _shown_in_tree(_find_target_dock())
		if currently_on_target or currently_visible:
			var non_target_title := ""
			for tab_index in range(target_tab.tab_count):
				if tab_index == target_tab_index:
					continue
				var candidate_title := target_tab.get_tab_title(tab_index)
				if candidate_title == "3D":
					non_target_title = candidate_title
					break
				if non_target_title.is_empty():
					non_target_title = candidate_title
			if not non_target_title.is_empty():
				EditorInterface.set_main_screen_editor(non_target_title)
				await _wait_frames(12)
				await _wait_seconds(0.4)
				_report["forced_non_target_screen"] = non_target_title
	_report["tab_current_after_force"] = target_tab.current_tab if target_tab != null else -1
	_report["dock_visible_after_force"] = _shown_in_tree(_find_target_dock())
	_report["target_tab_current_before_click"] = target_tab.current_tab if target_tab != null else -1
	_report["visible_buttons_before_click"] = _collect_buttons(editor_root)
	var top_controls_before_click: Array = []
	_collect_top_area_controls(editor_root, top_controls_before_click)
	_report["top_area_controls_before_click"] = top_controls_before_click
	var activation_method := "not_attempted"
	var main_tab_click_ok := false
	if target_tab != null:
		var before_click_current := target_tab.current_tab
		var tab_rect := target_tab.get_tab_rect(target_tab_index)
		var click_position: Vector2 = target_tab.get_global_transform() * tab_rect.get_center()
		_report["target_tab_rect_local"] = [tab_rect.position.x, tab_rect.position.y, tab_rect.size.x, tab_rect.size.y]
		_report["injected_click_position"] = [click_position.x, click_position.y]
		await _inject_left_click(click_position)
		await _wait_frames(10)
		activation_method = "injected_left_click_on_main_tab"
		_report["target_tab_current_after_click"] = target_tab.current_tab
		_report["dock_visible_after_click_before_fallback"] = _shown_in_tree(_find_target_dock())
		main_tab_click_ok = (
			before_click_current != target_tab_index
			and target_tab.current_tab == target_tab_index
			and _shown_in_tree(_find_target_dock())
		)
		_report["main_tab_click_ok"] = main_tab_click_ok
	elif button != null:
		button.emit_signal("pressed")
		activation_method = "emitted_target_tab_pressed"
		await _wait_frames(8)
	var dock: Node = _find_target_dock()
	if dock != null and not _shown_in_tree(dock):
		EditorInterface.set_main_screen_editor("ResourceManager")
		activation_method += "+set_main_screen_editor"
		await _wait_frames(8)
	dock = _find_target_dock()
	await _wait_seconds(0.6)
	_report["target_tab_current_after_attempt"] = target_tab.current_tab if target_tab != null else -1
	_write_progress("switched")
	_report["activation_method"] = activation_method
	_report["target_button_text_after_wait"] = str(button.text) if button != null else ""
	_report["target_button_path"] = str(button.get_path()) if button != null else ""
	_report["target_button_class"] = button.get_class() if button != null else ""
	_report["target_button_tooltip"] = button.tooltip_text if button != null else ""
	_report["target_button_pressed_state"] = button.button_pressed if button != null else false
	_report["dock_found_after_attempt"] = dock != null
	_report["dock_visible_after_attempt"] = _shown_in_tree(dock)
	_report["dock_class"] = dock.get_class() if dock != null else ""
	_report["dock_node_name"] = str(dock.name) if dock != null else ""
	_report["main_screen_children_after_switch"] = _main_screen_children_info()
	_report["visible_buttons_after_switch"] = _collect_buttons(editor_root)
	_report["visible_texts_in_dock"] = _visible_texts_in(dock) if dock != null else []
	_report["dock_parent_chain"] = _node_chain(dock) if dock != null else []

	# Drive the ResourceManager controls by their scene-facing names, without saving or editing resources.
	_report["reload_type"] = _reload_type
	_report["expected_rows"] = _expect_rows
	_report["table_reload_attempted"] = false
	_report["table_row_count"] = -1
	_report["table_ok"] = false
	if dock != null and not _reload_type.is_empty():
		_report["table_reload_attempted"] = true
		var selector := dock.get_node_or_null("%ResourceTypes") as OptionButton
		var reload_button := dock.get_node_or_null("%Reload") as Button
		var data_box := dock.get_node_or_null("%Data") as Control
		var header_box := dock.get_node_or_null("%ColumnHeaders") as Control
		var title_label := dock.get_node_or_null("%Title") as Label
		_report["type_selector_found"] = selector != null
		_report["reload_button_found"] = reload_button != null
		_report["data_box_found"] = data_box != null
		_report["header_box_found"] = header_box != null
		var options: Array = []
		var chosen := -1
		if selector != null:
			for index in range(selector.item_count):
				options.append(selector.get_item_text(index))
				if selector.get_item_text(index) == _reload_type:
					chosen = index
			if chosen >= 0:
				selector.select(chosen)
				selector.item_selected.emit(chosen)
			_report["selected_type"] = selector.get_item_text(selector.selected) if selector.selected >= 0 else ""
		_report["resource_type_options"] = options
		_report["chosen_type_index"] = chosen
		_report["table_title"] = title_label.text if title_label != null else ""
		if chosen >= 0 and reload_button != null:
			reload_button.pressed.emit()
			await _wait_frames(8)
			await _wait_seconds(0.4)
			_report["reload_button_pressed"] = true
			if data_box != null:
				_report["table_rows"] = _collect_rows(data_box)
				_report["table_row_count"] = data_box.get_child_count()
			if header_box != null:
				_report["table_header_texts"] = _collect_header_texts(header_box)
				_report["table_header_count"] = header_box.get_child_count()
			_report["table_title_after_reload"] = title_label.text if title_label != null else ""
			_report["table_ok"] = _expect_rows >= 0 and _report["table_row_count"] == _expect_rows
		_report["visible_texts_in_dock_after_reload"] = _visible_texts_in(dock, 350)
		_write_progress("reload_finished")

	var capture_path := _out_dir.path_join("editor_%s.png" % _tag)
	_write_progress("before_screenshot")
	_report["screenshot"] = _capture(capture_path)

	var target_ok := (target_tab != null or button != null) and _shown_in_tree(dock)
	if _expect_target and target_tab != null:
		target_ok = target_ok and main_tab_click_ok
	_report["target_ui_observed"] = target_ok
	var table_ok := _reload_type.is_empty() or bool(_report["table_ok"])
	var toggle_ok := true
	_report["toggle_test_requested"] = _toggle_test
	if _toggle_test:
		_report["toggle_test_attempted"] = true
		_report["plugin_enabled_before_toggle"] = EditorInterface.is_plugin_enabled(TARGET_PLUGIN)
		var original_dock_id: int = dock.get_instance_id() if dock != null else 0
		_report["original_dock_instance_id"] = original_dock_id

		# Disable the real plugin through EditorInterface, wait for its dock to leave, then re-enable it.
		EditorInterface.set_plugin_enabled(TARGET_PLUGIN, false)
		await _wait_frames(10)
		await _wait_seconds(0.8)
		_report["plugin_enabled_after_disable"] = EditorInterface.is_plugin_enabled(TARGET_PLUGIN)
		var dock_after_disable: Node = _find_target_dock()
		var tab_info_after_disable := _find_resource_manager_tab(get_tree().root)
		_report["dock_found_after_disable"] = dock_after_disable != null
		_report["dock_shown_after_disable"] = _shown_in_tree(dock_after_disable)
		_report["original_dock_instance_valid_after_disable"] = is_instance_valid(dock)
		_report["target_tab_found_after_disable"] = not tab_info_after_disable.is_empty()
		_write_progress("disabled")

		EditorInterface.set_plugin_enabled(TARGET_PLUGIN, true)
		var reenable_deadline := Time.get_ticks_msec() + 8000
		var new_dock: Node = null
		var new_tab_info: Dictionary = {}
		while Time.get_ticks_msec() < reenable_deadline:
			await _wait_frames(1)
			new_dock = _find_target_dock()
			new_tab_info = _find_resource_manager_tab(get_tree().root)
			if new_dock != null and not new_tab_info.is_empty():
				break
		await _wait_seconds(0.8)
		_report["plugin_enabled_after_reenable"] = EditorInterface.is_plugin_enabled(TARGET_PLUGIN)
		_report["dock_found_after_reenable"] = new_dock != null
		_report["new_dock_instance_id"] = new_dock.get_instance_id() if new_dock != null else 0
		_report["new_dock_differs_from_original"] = new_dock != null and new_dock.get_instance_id() != original_dock_id
		var new_tab := new_tab_info.get("bar") as TabBar
		var new_tab_index := int(new_tab_info.get("index", -1))
		_report["target_tab_found_after_reenable"] = new_tab != null
		_report["target_tab_title_after_reenable"] = new_tab.get_tab_title(new_tab_index) if new_tab != null else ""
		_report["dock_shown_after_reenable_before_click"] = _shown_in_tree(new_dock)

		var reenable_click_ok := false
		if new_tab != null:
			if new_tab.current_tab == new_tab_index or _shown_in_tree(new_dock):
				EditorInterface.set_main_screen_editor("3D")
				await _wait_frames(12)
				await _wait_seconds(0.4)
			var before_reenable_click := new_tab.current_tab
			_report["tab_current_before_reenable_click"] = before_reenable_click
			_report["dock_shown_before_reenable_click"] = _shown_in_tree(new_dock)
			var new_tab_rect := new_tab.get_tab_rect(new_tab_index)
			var new_click_position: Vector2 = new_tab.get_global_transform() * new_tab_rect.get_center()
			_report["reenable_click_position"] = [new_click_position.x, new_click_position.y]
			await _inject_left_click(new_click_position)
			await _wait_frames(12)
			_report["tab_current_after_reenable_click"] = new_tab.current_tab
			_report["dock_shown_after_reenable_click"] = _shown_in_tree(new_dock)
			reenable_click_ok = (
				before_reenable_click != new_tab_index
				and not bool(_report["dock_shown_before_reenable_click"])
				and new_tab.current_tab == new_tab_index
				and _shown_in_tree(new_dock)
			)
		_report["reenable_click_ok"] = reenable_click_ok

		if new_dock != null and not _shown_in_tree(new_dock):
			# Fallback is recorded explicitly; toggle_ok still requires the real click above.
			EditorInterface.set_main_screen_editor("ResourceManager")
			await _wait_frames(10)
			await _wait_seconds(0.4)
			_report["reenable_used_api_fallback"] = true
		else:
			_report["reenable_used_api_fallback"] = false

		var reenabled_table: Dictionary = await _exercise_rm_table(new_dock, "reenabled")
		_report["reenabled_table"] = reenabled_table
		var reenabled_shot_path := _out_dir.path_join("editor_%s_reenabled.png" % _tag)
		_write_progress("reenabled_before_screenshot")
		_report["screenshot_after_reenable"] = _capture(reenabled_shot_path)
		toggle_ok = (
			bool(_report["plugin_enabled_before_toggle"])
			and not bool(_report["plugin_enabled_after_disable"])
			and not bool(_report["dock_found_after_disable"])
			and not bool(_report["original_dock_instance_valid_after_disable"])
			and bool(_report["plugin_enabled_after_reenable"])
			and bool(_report["dock_found_after_reenable"])
			and bool(_report["target_tab_found_after_reenable"])
			and bool(_report["new_dock_differs_from_original"])
			and reenable_click_ok
			and bool(reenabled_table["table_ok"])
		)
		_report["toggle_ok"] = toggle_ok
		_write_progress("toggle_finished")

	_report["finished_at_local"] = Time.get_datetime_string_from_system(false, true)
	_report["probe_ok"] = ((not _expect_target) or target_ok) and table_ok and toggle_ok
	_write_progress("final")
	var report_file := FileAccess.open(report_path, FileAccess.WRITE)
	if report_file == null:
		push_error("RM acceptance probe could not write report: %s (error %d)" % [report_path, FileAccess.get_open_error()])
		await _wait_frames(5)
		get_tree().quit(3)
		return
	report_file.store_string(JSON.stringify(_report, "\t"))
	report_file.close()
	print("[rm_acceptance_probe] report=", report_path, " target_ui_observed=", target_ok, " screenshot=", _report["screenshot"])
	await _wait_frames(5)
	get_tree().quit(0 if bool(_report["probe_ok"]) else 2)
