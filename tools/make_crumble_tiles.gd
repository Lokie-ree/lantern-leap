extends SceneTree
## Draws the floor that crumbles: slate that's already broken, with gaps you can see through.
##
## It's the same nearest-point pattern as the rock (see make_slate_tiles.gd), but the pieces are smaller and
## paler, and the borders between them are cut out instead of drawn. The bottom is ragged, because every
## piece ends at its own height.
##
## The top row of the picture is the floor. The bottom row is only the cracks, in white, for the game to
## light up when you step on it.
##
## To change the look, edit the numbers here, then run it twice with an import in between:
## godot --headless --path . --script res://tools/make_crumble_tiles.gd -- picture
## godot --headless --path . --import
## godot --headless --path . --script res://tools/make_crumble_tiles.gd -- tiles

const PICTURE: String = "res://art/crumble.png"
const TILE_SET: String = "res://art/cave_tiles.tres"
const SOURCE: int = 1
const TILE: int = 16
## How many tiles before the pattern repeats.
const TILES: int = 4
const WIDTH: int = TILES * TILE

const ROCK := Color("2f3a50")
const DARKER := Color("232c3e")
const EDGE := Color("7f90b0")
const PIECES: int = 18
const FLATTEN: float = 1.2
const SLANT: float = 0.6
## The most a piece can be missing from its bottom, in pixels.
const RAGGED: int = 5
const SEED: int = 8

var _points: Array[Vector2] = []
var _shades: Array[Color] = []
var _bottoms: Array[int] = []


func _init() -> void:
	if "tiles" in OS.get_cmdline_user_args():
		_fill_tile_set()
	else:
		_scatter()
		_draw_picture()
	quit()


## Tries a few spots for each point and keeps the one with the most room, so no piece is a sliver.
func _scatter() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = SEED
	for i: int in PIECES:
		var best := Vector2.ZERO
		var best_room: float = -1.0
		for attempt: int in 8:
			var spot := Vector2(dice.randf() * WIDTH, dice.randf() * TILE)
			var room: float = INF
			for other: Vector2 in _points:
				room = minf(room, _distance(spot, other))
			if room > best_room:
				best = spot
				best_room = room
		_points.append(best)
		_shades.append(ROCK.lerp(DARKER, dice.randf()))
		_bottoms.append(TILE - dice.randi_range(0, RAGGED))


## The distance formula, going around the sides when that way is shorter, then tilted and flattened.
func _distance(a: Vector2, b: Vector2) -> float:
	var x: float = fposmod(a.x - b.x + WIDTH / 2.0, WIDTH) - WIDTH / 2.0
	var y: float = a.y - b.y
	return sqrt((x + y * SLANT) ** 2 + (y * FLATTEN) ** 2)


## Which piece this pixel is part of.
func _piece(x: int, y: int) -> int:
	var here := Vector2(posmod(x, WIDTH), y)
	var nearest: int = 0
	for i: int in _points.size():
		if _distance(here, _points[i]) < _distance(here, _points[nearest]):
			nearest = i
	return nearest


func _draw_picture() -> void:
	var picture: Image = Image.create_empty(WIDTH, TILE * 2, false, Image.FORMAT_RGBA8)
	for x: int in WIDTH:
		for y: int in TILE:
			var mine: int = _piece(x, y)
			if y >= _bottoms[mine]:
				continue
			if _piece(x + 1, y) != mine or _piece(x, y + 1) != mine:
				picture.set_pixel(x, TILE + y, Color.WHITE)
				continue
			picture.set_pixel(x, y, EDGE if y < 2 else _shades[mine])
	picture.save_png(PICTURE)


func _fill_tile_set() -> void:
	var tiles := load(TILE_SET) as TileSet
	if tiles.has_source(SOURCE):
		tiles.remove_source(SOURCE)
	var source := TileSetAtlasSource.new()
	source.resource_name = "Crumbling floor"
	source.texture = load(PICTURE) as Texture2D
	source.texture_region_size = Vector2i(TILE, TILE)
	tiles.add_source(source, SOURCE)
	var half: float = TILE / 2.0
	# The hitbox is still the whole square, however broken the picture is.
	var square := PackedVector2Array([Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)])
	for x: int in TILES:
		source.create_tile(Vector2i(x, 0))
		var tile: TileData = source.get_tile_data(Vector2i(x, 0), 0)
		tile.add_collision_polygon(0)
		tile.set_collision_polygon_points(0, 0, square)
	ResourceSaver.save(tiles, TILE_SET)
