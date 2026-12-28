extends SceneTree
## Draws the jagged slate for the one-screen art test on Ledge: floor top and floor fill.
##
## The rock is a scatter of points. Every pixel belongs to its nearest point, by the distance formula,
## and that alone makes the angular facets. (It's called a Voronoi pattern.) The border between two
## facets is where a pixel is the same distance from both points: their perpendicular bisector.
##
## The pattern is 8 tiles wide and 8 tall and wraps around like a map in Pac-Man, so facets run
## straight across tile edges and you never see the grid.
##
## To change the look, edit the numbers here, then run it twice with an import in between:
## godot --headless --path . --script res://tools/make_slate_tiles.gd -- picture
## godot --headless --path . --import
## godot --headless --path . --script res://tools/make_slate_tiles.gd -- tiles

const PICTURE: String = "res://art/slate.png"
const TILE_SET: String = "res://art/cave_tiles.tres"
const SOURCE: int = 3
const TILE: int = 16
## The pattern's width and height in tiles.
const PATCH: int = 8
const SIZE: int = PATCH * TILE

const ROCK := Color("212938")
const SEAM := Color("1a202d")
const EDGE := Color("526380")
## Fewer facets make bigger slabs.
const FACETS: int = 84
## Above 1 flattens the facets, like layers of slate. 1 makes them as tall as they're wide.
const FLATTEN: float = 1.9
## Tilts every facet the same way, so the rock looks split instead of stacked. 0 is level.
const SLANT: float = 0.9
## How far one facet's color can drift from ROCK, toward EDGE or toward SEAM.
const VARIETY: float = 0.3
## The share of facets whose upper edge catches the light.
const CATCHES_LIGHT: float = 0.2
## Change this for a different scatter with the same look.
const SEED: int = 11

var _points: Array[Vector2] = []
var _shades: Array[Color] = []
var _catches: Array[bool] = []
## The facet of every pixel, row by row.
var _facets: PackedInt32Array = []


func _init() -> void:
	if "tiles" in OS.get_cmdline_user_args():
		_fill_tile_set()
	else:
		_scatter()
		_draw_picture()
	quit()


## Tries a few spots for each point and keeps the one with the most room, so no facet is a sliver.
func _scatter() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = SEED
	for i: int in FACETS:
		var best := Vector2.ZERO
		var best_room: float = -1.0
		for attempt: int in 6:
			var spot := Vector2(dice.randf(), dice.randf()) * SIZE
			var room: float = INF
			for other: Vector2 in _points:
				room = minf(room, _distance(spot, other))
			if room > best_room:
				best = spot
				best_room = room
		_points.append(best)
		var change: float = dice.randf_range(-VARIETY, VARIETY)
		_shades.append(ROCK.lerp(EDGE, change * 0.5) if change > 0.0 else ROCK.lerp(SEAM, -change * 2.0))
		_catches.append(dice.randf() < CATCHES_LIGHT)
	for y: int in SIZE:
		for x: int in SIZE:
			_facets.append(_nearest(Vector2(x, y)))


## The distance formula, going around the edge when that way is shorter, then tilted and flattened.
func _distance(a: Vector2, b: Vector2) -> float:
	var half: float = SIZE / 2.0
	var x: float = fposmod(a.x - b.x + half, SIZE) - half
	var y: float = fposmod(a.y - b.y + half, SIZE) - half
	return sqrt((x + y * SLANT) ** 2 + (y * FLATTEN) ** 2)


func _nearest(here: Vector2) -> int:
	var nearest: int = 0
	for i: int in _points.size():
		if _distance(here, _points[i]) < _distance(here, _points[nearest]):
			nearest = i
	return nearest


## Which facet this pixel is part of.
func _facet(x: int, y: int) -> int:
	return _facets[posmod(y, SIZE) * SIZE + posmod(x, SIZE)]


func _color(x: int, y: int) -> Color:
	var mine: int = _facet(x, y)
	if _facet(x + 1, y) != mine or _facet(x, y + 1) != mine:
		return SEAM
	if _catches[mine] and _facet(x, y - 2) != mine:
		return _shades[mine].lerp(EDGE, 0.4)
	return _shades[mine]


## Fill on the left half, floor top on the right: the same rock with a flat bright edge to land on.
func _draw_picture() -> void:
	var picture: Image = Image.create_empty(SIZE * 2, SIZE, false, Image.FORMAT_RGBA8)
	for y: int in SIZE:
		for x: int in SIZE:
			var color: Color = _color(x, y)
			picture.set_pixel(x, y, color)
			var down: int = y % TILE
			if down < 2:
				color = EDGE
			elif down == 2:
				color = SEAM
			picture.set_pixel(SIZE + x, y, color)
	picture.save_png(PICTURE)


func _fill_tile_set() -> void:
	var tiles := load(TILE_SET) as TileSet
	if tiles.has_source(SOURCE):
		tiles.remove_source(SOURCE)
	var source := TileSetAtlasSource.new()
	source.resource_name = "Slate (art test)"
	source.texture = load(PICTURE) as Texture2D
	source.texture_region_size = Vector2i(TILE, TILE)
	tiles.add_source(source, SOURCE)
	var half: float = TILE / 2.0
	var square := PackedVector2Array([Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)])
	for y: int in PATCH:
		for x: int in PATCH * 2:
			source.create_tile(Vector2i(x, y))
			var tile: TileData = source.get_tile_data(Vector2i(x, y), 0)
			tile.add_collision_polygon(0)
			tile.set_collision_polygon_points(0, 0, square)
	ResourceSaver.save(tiles, TILE_SET)
