class_name PaintedCave
extends CanvasLayer
## A small painted cave behind a menu: a bit of slate that climbs on both sides, the gate, and the runner. The
## title and the end screen are the same cave, lit differently.
##
## Both of them "extend" this script, the way a class in Python inherits from another: they get everything
## here, and only say what's different about theirs.
##
## A CanvasLayer is drawn on its own sheet, like a div with its own z-index. The CanvasModulate in here only
## dims this sheet, so the words in front of it stay bright.

const TILE: float = 16.0
const RUNNER: SpriteFrames = preload("res://art/runner_frames.tres")
const TILES: TileSet = preload("res://art/cave_tiles.tres")
const SLATE: int = 3
## The slate's pattern repeats after this many tiles.
const PATCH: int = 8
const RUNNER_HEIGHT: float = 24.0

@export_group("Layout (tiles)")
## How much rock shows under your feet.
@export var floor_depth: float = 2.5
## Where the runner and the gate stand, counted from the middle of the screen.
@export var runner_x: float = 0.0
@export var gate_x: float = 0.0
## The rock on both sides climbs in steps: how far out each one starts, and how high its top is.
@export var steps: Array[Vector2i] = [Vector2i(15, 2), Vector2i(17, 5), Vector2i(20, 9)]

var _dim: CanvasModulate
var _floor: Node2D
var _gate: Gate


func _build() -> void:
	_dim = CanvasModulate.new()
	add_child(_dim)
	_floor = Node2D.new()
	add_child(_floor)
	_floor.add_child(_make_rock())
	_gate = Gate.new()
	_gate.position.x = gate_x * TILE
	_floor.add_child(_gate)
	var runner := AnimatedSprite2D.new()
	runner.sprite_frames = RUNNER
	runner.position = Vector2(runner_x * TILE, -RUNNER_HEIGHT / 2.0)
	runner.play(&"idle")
	_floor.add_child(runner)


## Everything painted, so a screen can fade it in. The lights aren't part of it.
func floor_art() -> CanvasItem:
	return _floor


## Keeps every light in here on this sheet. A light only touches layer 0 unless you say otherwise.
func _keep_lights_in() -> void:
	for light: PointLight2D in find_children("*", "PointLight2D", true, false):
		light.range_layer_min = layer
		light.range_layer_max = layer


## Puts the floor along the bottom of the screen.
func _arrange_floor(screen: Vector2) -> void:
	# Whole pixels keep the art crisp.
	_floor.position = Vector2(screen.x / 2.0, screen.y - floor_depth * TILE).round()


## Wide and deep enough for any screen.
func _make_rock() -> TileMapLayer:
	var rock := TileMapLayer.new()
	rock.tile_set = TILES
	rock.collision_enabled = false
	for x: int in range(-40, 40):
		# How far this column is from the middle, the same on both sides.
		var out: int = x if x >= 0 else -x - 1
		var top: int = 0
		for step: Vector2i in steps:
			if out >= step.x:
				top = -step.y
		for y: int in range(top, 6):
			rock.set_cell(Vector2i(x, y), SLATE, Vector2i(posmod(x, PATCH) + (PATCH if y == top else 0), posmod(y, PATCH)))
	return rock
