extends SceneTree
## Draws the cave rock and teaches the tile set which piece goes where. The rock is brightest where it meets
## open air and fades to almost black inside, so your eye goes to the floor and to what you could bump into.
##
## A tile only needs to know which of its 8 neighbors are rock. That leaves 47 different pieces: middles,
## edges, corners and thin bars. Godot calls this a terrain. It's like a React component that picks its
## style from its props, so in the editor you paint "Rock" and the right edges appear by themselves.
##
## To change the look, edit the colors or numbers here, then run it twice with an import in between:
## godot --headless --path . --script res://tools/make_rock_tiles.gd -- picture
## godot --headless --path . --import
## godot --headless --path . --script res://tools/make_rock_tiles.gd -- tiles

const PICTURE: String = "res://art/cave_rock.png"
const TILE_SET: String = "res://art/cave_tiles.tres"
const SOURCE: int = 2
const TILE: int = 16
const COLUMNS: int = 8
## Each piece is drawn this many times with different chips, so long floors don't look stamped.
const VERSIONS: int = 3

## From the edge to deep inside.
const SHADES: Array[Color] = [Color("2c3548"), Color("222a3a"), Color("181e2b"), Color("0e121b")]
const FLOOR := Color("6b80a3")
const FLOOR_CHIP := Color("526380")
const RIM := Color("3a465c")
## Pixels from open air where the fade starts and ends. It has to end inside the tile.
const FADE_FROM: float = 3.0
const FADE_TO: float = 15.5

## The order the bits count in: right, down, left, up, then the corners between them.
const SIDES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const CORNERS: Array[Vector2i] = [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1)]
const SIDE_BITS: Array[TileSet.CellNeighbor] = [TileSet.CELL_NEIGHBOR_RIGHT_SIDE, TileSet.CELL_NEIGHBOR_BOTTOM_SIDE, TileSet.CELL_NEIGHBOR_LEFT_SIDE, TileSet.CELL_NEIGHBOR_TOP_SIDE]
const CORNER_BITS: Array[TileSet.CellNeighbor] = [TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER, TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER, TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER, TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER]
## Mixes two shades with a checker of dots (dithering), the old way to blend with only a few colors.
const DOTS: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]


func _init() -> void:
	if "tiles" in OS.get_cmdline_user_args():
		_fill_tile_set()
	else:
		_draw_picture()
	quit()


## The 47 pieces, each as 8 bits. A corner only matters when both sides next to it are rock.
static func pieces() -> Array[int]:
	var found: Array[int] = []
	for bits: int in 256:
		var real: bool = true
		for i: int in 4:
			if bits & (16 << i) and not (bits & (1 << i) and bits & (1 << (i + 1) % 4)):
				real = false
		if real:
			found.append(bits)
	return found


func _draw_picture() -> void:
	var all: Array[int] = pieces()
	var rows: int = ceili(all.size() / float(COLUMNS))
	var picture: Image = Image.create_empty(COLUMNS * TILE, rows * VERSIONS * TILE, false, Image.FORMAT_RGBA8)
	var chips := RandomNumberGenerator.new()
	chips.seed = 7
	for version: int in VERSIONS:
		for i: int in all.size():
			@warning_ignore("integer_division")
			var at := Vector2i(i % COLUMNS, i / COLUMNS + version * rows) * TILE
			_draw_piece(picture, at, all[i], chips)
	picture.save_png(PICTURE)


func _draw_piece(picture: Image, at: Vector2i, bits: int, chips: RandomNumberGenerator) -> void:
	var open: Array[Vector2i] = []
	for i: int in 4:
		if not bits & (1 << i):
			open.append(SIDES[i] * TILE)
		if not bits & (16 << i):
			# Beside an open side this corner is hidden behind it, so it changes nothing.
			open.append(CORNERS[i] * TILE)
	var roofless: bool = not bits & 8
	for y: int in TILE:
		for x: int in TILE:
			var away: float = 99.0
			for box: Vector2i in open:
				var gap := Vector2(maxi(box.x - x, x - box.x - TILE + 1), maxi(box.y - y, y - box.y - TILE + 1))
				away = minf(away, gap.max(Vector2.ZERO).length())
			var fade: float = clampf((away - FADE_FROM) / (FADE_TO - FADE_FROM), 0.0, 1.0) * (SHADES.size() - 1)
			var dot: float = (DOTS[(y % 4) * 4 + x % 4] + 0.5) / 16.0
			var color: Color = SHADES[mini(int(fade + dot), SHADES.size() - 1)]
			if away < 1.5 or away < 2.5 and chips.randf() < 0.3:
				color = RIM
			if roofless and y < 2:
				color = FLOOR
			elif roofless and y == 2 and chips.randf() < 0.35:
				color = FLOOR_CHIP
			picture.set_pixelv(at + Vector2i(x, y), color)


func _fill_tile_set() -> void:
	var tiles := load(TILE_SET) as TileSet
	if tiles.get_terrain_sets_count() == 0:
		tiles.add_terrain_set()
		tiles.set_terrain_set_mode(0, TileSet.TERRAIN_MODE_MATCH_CORNERS_AND_SIDES)
		tiles.add_terrain(0)
		tiles.set_terrain_name(0, 0, "Rock")
		tiles.set_terrain_color(0, 0, FLOOR)
	if tiles.has_source(SOURCE):
		tiles.remove_source(SOURCE)
	var source := TileSetAtlasSource.new()
	source.resource_name = "Rock"
	source.texture = load(PICTURE) as Texture2D
	source.texture_region_size = Vector2i(TILE, TILE)
	tiles.add_source(source, SOURCE)
	var all: Array[int] = pieces()
	var rows: int = ceili(all.size() / float(COLUMNS))
	var half: float = TILE / 2.0
	var square := PackedVector2Array([Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)])
	for version: int in VERSIONS:
		for i: int in all.size():
			@warning_ignore("integer_division")
			var spot := Vector2i(i % COLUMNS, i / COLUMNS + version * rows)
			source.create_tile(spot)
			var tile: TileData = source.get_tile_data(spot, 0)
			tile.add_collision_polygon(0)
			tile.set_collision_polygon_points(0, 0, square)
			tile.terrain_set = 0
			tile.terrain = 0
			for side: int in 4:
				if all[i] & (1 << side):
					tile.set_terrain_peering_bit(SIDE_BITS[side], 0)
				if all[i] & (16 << side):
					tile.set_terrain_peering_bit(CORNER_BITS[side], 0)
	ResourceSaver.save(tiles, TILE_SET)
