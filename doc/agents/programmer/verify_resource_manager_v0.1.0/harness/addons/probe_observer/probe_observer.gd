@tool
extends EditorPlugin

const TARGET_SCRIPT := "res://addons/resource_manager/resource_editor.gd"
const PLUGIN_SCRIPT := "res://addons/resource_manager/resource_manager.gd"


func _enter_tree() -> void:
	print("PROBE_OBSERVER_ENTER")
	call_deferred("_inspect_editor")


func _inspect_editor() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	var main_screen := EditorInterface.get_editor_main_screen()
	var children: Array[String] = []
	for child in main_screen.get_children():
		children.append("%s[%s]" % [child.name, child.get_class()])
	print("PROBE_ENABLED_LIST=", ProjectSettings.get_setting("editor_plugins/enabled"))
	print("PROBE_MAIN_SCREEN_LEGACY_CHILDREN=", children)
	var target_dock: Node = null
	var target_plugin: Node = null
	var stack: Array[Node] = [get_tree().root]
	var visited := 0
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		visited += 1
		var script := node.get_script() as Script
		if script != null and script.resource_path == TARGET_SCRIPT:
			target_dock = node
			print("PROBE_DOCK_NODE=", node.name, " class=", node.get_class(), " path=", node.get_path(), " parent_class=", node.get_parent().get_class())
		if script != null and script.resource_path == PLUGIN_SCRIPT:
			target_plugin = node
			print("PROBE_PLUGIN_NODE=", node.name, " class=", node.get_class(), " path=", node.get_path())
		for child in node.get_children():
			stack.append(child)
	print("PROBE_VISITED_NODES=", visited)
	print("PROBE_PLUGIN_INSTANCE_FOUND=", target_plugin != null)
	print("PROBE_DOCK_INSTANCE_FOUND=", target_dock != null)
	if target_plugin == null or target_dock == null:
		printerr("PROBE_RESULT=FAIL: ResourceManagerPlugin or its dock is not in the editor tree")
		get_tree().quit(2)
		return
	var dock_control := target_dock as Control
	print("PROBE_PLUGIN_SCRIPT_CLASS=", target_plugin.get_class())
	print("PROBE_PLUGIN_HAS_DOCK=", target_plugin.get("dock") == target_dock)
	print("PROBE_PLUGIN_NAME=", target_plugin.call("_get_plugin_name"))
	print("PROBE_PLUGIN_HAS_MAIN_SCREEN=", target_plugin.call("_has_main_screen"))
	print("PROBE_DOCK_CLASS=", dock_control.get_class())
	print("PROBE_DOCK_VISIBLE_INITIAL=", dock_control.visible)
	print("PROBE_DOCK_CHILD_COUNT=", dock_control.get_child_count())
	print("PROBE_DOCK_HAS_COLUMN_HEADERS=", dock_control.get_node_or_null("%ColumnHeaders") != null)
	print("PROBE_DOCK_HAS_DATA=", dock_control.get_node_or_null("%Data") != null)
	print("PROBE_DOCK_TITLE=", (dock_control.get_node("%Title") as Label).text)
	target_plugin.call("_make_visible", true)
	print("PROBE_DOCK_VISIBLE_AFTER_SHOW=", dock_control.visible)
	var reload_button := dock_control.get_node("%Reload") as Button
	reload_button.pressed.emit()
	await get_tree().process_frame
	var loaded: Array = dock_control.get("_loaded_resources")
	var data: Node = dock_control.get_node("%Data")
	var headers: Node = dock_control.get_node("%ColumnHeaders")
	print("PROBE_LOADED_RESOURCE_COUNT=", loaded.size())
	print("PROBE_LOADED_RESOURCE_PATH=", loaded[0].resource_path if loaded.size() == 1 else "<unexpected>")
	print("PROBE_TABLE_ROW_COUNT=", data.get_child_count())
	print("PROBE_TABLE_HEADER_COUNT=", headers.get_child_count())
	var passed := loaded.size() == 1 and data.get_child_count() == 1 and dock_control.visible
	if passed:
		print("PROBE_RESULT=PASS")
		get_tree().quit(0)
	else:
		printerr("PROBE_RESULT=FAIL: reload did not populate the expected fixture row")
		get_tree().quit(2)


func _exit_tree() -> void:
	pass
