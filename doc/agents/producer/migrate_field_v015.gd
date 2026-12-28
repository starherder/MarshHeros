extends SceneTree
## 一次性迁移 v0.14 地形。日常改图直接编辑 field.tscn，游戏与导出均不调用这里。

const Legacy = preload("../test/terrain_v015.gd")
const TEXTURE := "res://art/terrain/terrain.png"
const TILESET := "res://terrain/field_tileset.tres"
const SCENE := "res://terrain/field.tscn"
const NAMES := ["草地", "森林", "湖泊"]
const COLORS := [Color("#9ad374"), Color("#176751"), Color("#229fab")]
const CORNERS := [
	TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER, TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER,
	TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER, TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER,
]
const OFFSETS := [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN]
const COLUMNS := 27


func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--restore-v015"):
		printerr("需显式传入 -- --restore-v015 才会覆盖场景和 TileSet")
		quit(1)
		return
	var texture := load(TEXTURE) as Texture2D
	if not texture or texture.get_size() != Vector2(COLUMNS, 12) * Legacy.CELL_SIZE:
		printerr("请先导入 27 列、12 行的地形图集")
		quit(1)
		return
	var tiles := _build_tiles(texture)
	var result := ResourceSaver.save(tiles, TILESET)
	if result != OK:
		printerr(error_string(result))
		quit(1)
		return
	var field := TileMapLayer.new()
	field.name = "Field"
	field.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	field.tile_set = load(TILESET) as TileSet
	var random := RandomNumberGenerator.new()
	random.seed = 3816
	for y: int in Legacy.LAYOUT.size():
		for x: int in Legacy.LAYOUT[y].length():
			var cell := Vector2i(x, y)
			var center := _kind(cell)
			var index := center
			var pure := true
			for offset: Vector2i in OFFSETS:
				var corner := _vertex(cell + offset)
				index = index * 3 + corner
				pure = pure and corner == center
			var atlas_cell := Vector2i(index % COLUMNS, floori(float(index) / COLUMNS))
			if pure:
				atlas_cell = Vector2i(random.randi_range(0, COLUMNS - 1), 9 + center)
			field.set_cell(cell, 0, atlas_cell)
	var packed := PackedScene.new()
	result = packed.pack(field)
	field.free()
	if result == OK:
		result = ResourceSaver.save(packed, SCENE)
	if result != OK:
		printerr(error_string(result))
	quit(result)


func _build_tiles(texture: Texture2D) -> TileSet:
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i.ONE * Legacy.CELL_SIZE
	tiles.add_custom_data_layer()
	tiles.set_custom_data_layer_name(0, "walkable")
	tiles.set_custom_data_layer_type(0, TYPE_BOOL)
	tiles.add_terrain_set()
	tiles.set_terrain_set_mode(0, TileSet.TERRAIN_MODE_MATCH_CORNERS)
	for kind: int in NAMES.size():
		tiles.add_terrain(0)
		tiles.set_terrain_name(0, kind, NAMES[kind])
		tiles.set_terrain_color(0, kind, COLORS[kind])
	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = tiles.tile_size
	tiles.add_source(source, 0)
	for row: int in 12:
		for col: int in COLUMNS:
			var uv := Vector2i(col, row)
			source.create_tile(uv)
			var tile := source.get_tile_data(uv, 0)
			var center := floori(row / 3.0) if row < 9 else row - 9
			tile.terrain_set = 0
			tile.terrain = center
			tile.set_custom_data(&"walkable", center == 0)
			# 前 9 行以左上、右上、右下、左下编码，末 3 行分别是纯地形变体。
			var code := (row % 3) * COLUMNS + col
			for i: int in range(3, -1, -1):
				tile.set_terrain_peering_bit(CORNERS[i], code % 3 if row < 9 else center)
				code = floori(code / 3.0)
	return tiles


func _kind(cell: Vector2i) -> int:
	var row: String = Legacy.LAYOUT[clampi(cell.y, 0, Legacy.LAYOUT.size() - 1)]
	return ".T~".find(row[clampi(cell.x, 0, row.length() - 1)])


func _vertex(vertex: Vector2i) -> int:
	# 四个相邻格共用同一顶点。票数相同时让岸线、林缘延伸至草地一侧。
	var counts := [0, 0, 0]
	for offset: Vector2i in OFFSETS:
		counts[_kind(vertex - offset)] += 1
	return counts.rfind(counts.max())
