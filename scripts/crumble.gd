class_name Crumble
extends TileMapLayer
## Floor that falls away. Every tile painted on this layer starts its own countdown the moment you stand on
## it, then drops. Keep running and you're always on the next one. Stop and you fall.
##
## A TileMapLayer is a grid you can change while the game runs, like setting one cell of a 2D array in React
## state: erase a cell and both its picture and its collision are gone.

## A tile let go.
signal fell(cell: Vector2i)

const TILE: float = 16.0
## Everything that has to be put back for a fresh run.
const GROUP: String = "crumbles"
## Drawn by tools/make_crumble_tiles.gd: the broken floor on top, and only its cracks underneath.
const PICTURE: Texture2D = preload("res://art/crumble.png")

@export_group("Countdown")
## Seconds from your first touch until the tile falls.
@export var countdown: float = 0.35
@export_group("Look")
@export var ember: Color = Color(1.0, 0.5, 0.2)
## How far a tile shakes just before it falls, in pixels.
@export var shake: float = 1.5
## Seconds a fallen tile stays in sight, and how fast it speeds up, in tiles.
@export var fall_time: float = 0.7
@export var fall_gravity: float = 40.0
## How fast the chunks of a fallen tile drift apart, in pixels per second.
@export var scatter: float = 9.0

## Fixed steps left, for each tile you've touched.
var _left: Dictionary[Vector2i, int] = {}
## Seconds since each fallen tile let go.
var _falling: Dictionary[Vector2i, float] = {}
var _painted: Array[Vector2i] = []
var _source: int = 0
var _player: Player
## Draws the glow and the falling tiles on top of the grid.
var _effects: Node2D


func _ready() -> void:
	add_to_group(GROUP)
	# One body for each tile, so losing one never disturbs the tile you're standing on.
	physics_quadrant_size = 1
	process_physics_priority = 5  # after the player has moved
	_painted = get_used_cells()
	if not _painted.is_empty():
		_source = get_cell_source_id(_painted[0])
	for cell: Vector2i in _painted:
		set_cell(cell, _source, _part(cell))
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_effects = Node2D.new()
	_effects.material = unshaded
	_effects.draw.connect(_draw_effects)
	add_child(_effects)


## Puts every tile back, for a fresh run.
func regrow() -> void:
	_left.clear()
	_falling.clear()
	for cell: Vector2i in _painted:
		if get_cell_source_id(cell) == -1:
			set_cell(cell, _source, _part(cell))
	_effects.queue_redraw()


## Which part of the picture a tile shows. It goes by where the tile sits, so cracks run on into the next one.
func _part(cell: Vector2i) -> Vector2i:
	return Vector2i(posmod(cell.x, int(PICTURE.get_width() / TILE)), 0)


func _physics_process(_delta: float) -> void:
	for cell: Vector2i in _left.keys():
		_left[cell] -= 1
		if _left[cell] <= 0:
			drop(cell)
	if _player == null:
		_player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if _player != null and _player.is_on_floor():
		_touch(_player.feet())


## Starts the countdown of every tile under the feet.
func _touch(feet: Rect2) -> void:
	var from: Vector2 = to_local(feet.position)
	var row: int = local_to_map(Vector2(from.x, from.y + 2.0)).y
	for x: int in range(floori(from.x / TILE), ceili((from.x + feet.size.x) / TILE)):
		var cell := Vector2i(x, row)
		if get_cell_source_id(cell) != -1 and not _left.has(cell):
			_left[cell] = _steps()
			Sfx.play("crackle")


## Lets a tile go right now. The gate calls it too, when it plays your run back, and does its own sound.
func drop(cell: Vector2i, heard: bool = true) -> void:
	_left.erase(cell)
	erase_cell(cell)
	_falling[cell] = 0.0
	if heard:
		Sfx.play("crumble")
	fell.emit(cell)


func _steps() -> int:
	return roundi(countdown * Engine.physics_ticks_per_second)


func _process(delta: float) -> void:
	if _left.is_empty() and _falling.is_empty():
		return
	for cell: Vector2i in _falling.keys():
		_falling[cell] += delta
		if _falling[cell] >= fall_time:
			_falling.erase(cell)
	_effects.queue_redraw()


func _draw_effects() -> void:
	var box := Vector2(TILE, TILE)
	for cell: Vector2i in _left:
		# Brighter and shakier as the time runs out.
		var gone: float = 1.0 - _left[cell] / float(_steps())
		var off: float = shake * gone * (1.0 if _left[cell] % 4 < 2 else -1.0)
		var at := Rect2(cell * TILE + Vector2(off, 0.0), box)
		var cracks := Rect2(Vector2(_part(cell).x, 1.0) * TILE, box)
		_effects.draw_texture_rect_region(PICTURE, at, cracks, Color(ember, 0.4 + 0.6 * gone))
	for cell: Vector2i in _falling:
		_draw_chunks(cell, _falling[cell])


## A fallen tile breaks into four chunks. Each one falls like anything does, half of gravity times the time
## squared, while it drifts away from the middle.
func _draw_chunks(cell: Vector2i, age: float) -> void:
	var fallen: float = 0.5 * fall_gravity * TILE * age * age
	var chunk := Vector2(TILE, TILE) / 2.0
	var left: float = 1.0 - age / fall_time
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)] as Array[Vector2]:
		var drift := Vector2((corner.x * 2.0 - 1.0) * (1.0 + corner.y), corner.y) * scatter * age
		var at := Rect2(cell * TILE + corner * chunk + drift + Vector2(0.0, fallen), chunk)
		var from := Vector2(_part(cell).x * TILE, 0.0) + corner * chunk
		_effects.draw_texture_rect_region(PICTURE, at, Rect2(from, chunk), Color(1.0, 1.0, 1.0, left))
		_effects.draw_texture_rect_region(PICTURE, at, Rect2(from + Vector2(0.0, TILE), chunk), Color(ember, left))
