extends SceneTree
## godot --headless --path game --script ../doc/agents/test/verify_terrain.gd

const Legacy = preload("terrain_v015.gd")
const Board = preload("res://play/board.gd")
const PATCH: Array[Vector2i] = [Vector2i(32, 40), Vector2i(33, 40), Vector2i(32, 41), Vector2i(33, 41)]
const CORNERS := [
	TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER, TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER,
	TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER, TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER,
]
var path := "user://verify_terrain_%d_%d.tscn" % [OS.get_process_id(), Time.get_ticks_usec()]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(15.0).timeout.connect(quit.bind(2))
	var original := preload("res://terrain/field.tscn").instantiate() as TileMapLayer
	var board := preload("res://scenes/demo.tscn").instantiate() as Board
	var passed := _check_original(original) and _test_edits(board, original)
	if original:
		original.free()
	board.free()
	if FileAccess.file_exists(path) and DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) != OK:
		passed = _fail("无法删除测试副本 " + path)
	print("[verify_terrain] ", "PASS" if passed else "FAIL")
	quit(0 if passed else 1)


func _fail(message: String) -> bool:
	printerr("[verify_terrain] ", message)
	return false


func _matches(tile: TileData, kind: int) -> bool:
	return (tile != null and tile.terrain_set == 0 and tile.terrain == kind
			and tile.get_custom_data(&"walkable") == (kind == 0))


func _check_original(field: TileMapLayer) -> bool:
	if not field or field.name != &"Field" or field.get_script() or field.get_used_cells().size() != 4096:
		return _fail("Field 应为无脚本 TileMapLayer，入树前已有 4096 格")
	# 使用资源加载器解析发行包中的 remap，避免依赖磁盘上的源文件。
	var tiles := field.tile_set
	if (not tiles or tiles != load("res://terrain/field_tileset.tres") or tiles.get_source_count() != 1
			or tiles.get_terrain_sets_count() != 1 or tiles.get_terrains_count(0) != 3
			or tiles.get_terrain_set_mode(0) != TileSet.TERRAIN_MODE_MATCH_CORNERS):
		return _fail("外部 TileSet 或三地形四角匹配配置错误")
	var atlas := tiles.get_source(tiles.get_source_id(0)) as TileSetAtlasSource
	var layer := tiles.get_custom_data_layer_by_name("walkable")
	if (not atlas or not atlas.texture or atlas.texture != load("res://art/terrain/terrain.png")
			or layer < 0 or tiles.get_custom_data_layer_type(layer) != TYPE_BOOL):
		return _fail("单图集或 walkable 布尔属性错误")
	for y: int in 64:
		for x: int in 64:
			var cell := Vector2i(x, y)
			if not _matches(field.get_cell_tile_data(cell), ".T~".find(Legacy.LAYOUT[y][x])):
				return _fail("迁移后地形或通行属性错误 %s" % cell)
	return true


func _connected(field: TileMapLayer, kind: int) -> bool:
	for i: int in PATCH.size():
		var tile := field.get_cell_tile_data(PATCH[i])
		if not _matches(tile, kind) or tile.get_terrain_peering_bit(CORNERS[i]) != kind:
			return _fail("地形 %d 的共享角点或通行属性错误 %s" % [kind, PATCH[i]])
	return true


func _paint(field: TileMapLayer, kind: int) -> bool:
	# 补齐第四格时，应同步改变前三格的共享角点。
	field.set_cells_terrain_connect(PATCH.slice(0, 3), 0, kind)
	var neighbor := field.get_cell_tile_data(PATCH[0])
	if not _matches(neighbor, kind) or neighbor.get_terrain_peering_bit(CORNERS[0]) == kind:
		return _fail("补绘前的邻格状态错误，地形 %d" % kind)
	field.set_cells_terrain_connect([PATCH[3]], 0, kind)
	return _connected(field, kind)


func _test_edits(board: Board, original: TileMapLayer) -> bool:
	var field := board.get_node_or_null("%Field") as TileMapLayer
	if not field or field.tile_set != original.tile_set or field.get_used_cells().size() != 4096:
		return _fail("棋盘未直接复用地形场景的 TileSet 或格子数据")
	if not _paint(field, 1):
		return false
	root.add_child(board)
	if not _matches(field.get_cell_tile_data(board.rules.turtle_spawn), 0):
		return _fail("乌龟应出生在可通行的草地上")
	if not _connected(field, 1) or board._can_enter(PATCH[0]):
		return _fail("棋盘初始化覆盖了森林或允许进入森林")
	if not _paint(field, 2) or board._can_enter(PATCH[0]):
		return _fail("重绘湖泊后应禁止进入")
	var packed := PackedScene.new()
	if packed.pack(field) != OK or ResourceSaver.save(packed, path) != OK:
		return _fail("无法保存地形副本")
	var saved := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var copy: TileMapLayer = saved.instantiate() as TileMapLayer if saved else null
	if not copy:
		return _fail("无法重新加载地形副本")
	var editable := (copy.tile_set == original.tile_set and copy.get_used_cells().size() == 4096
			and _connected(copy, 2) and _paint(copy, 0))
	copy.free()
	if not editable or not _connected(original, 0) or not _connected(field, 2):
		return _fail("重载副本不可编辑或改动影响其他实例")
	if not _paint(field, 0) or not board._can_enter(PATCH[0]):
		return _fail("重绘草地后应允许进入")
	return true
