class_name TitleCave
extends CanvasLayer
## The cave behind the title: a bit of slate, the runner, the gate, and one unlit lantern. You can barely
## see any of it until the lantern catches.
##
## A CanvasLayer is drawn on its own sheet, like a div with its own z-index. The CanvasModulate in here only
## dims this sheet, so the words on the title stay bright.

const TILE: float = 16.0
const RUNNER: SpriteFrames = preload("res://art/runner_frames.tres")
const TILES: TileSet = preload("res://art/cave_tiles.tres")
const SLATE: int = 3
## The slate's pattern repeats after this many tiles.
const PATCH: int = 8

@export_group("Layout (tiles)")
## How much rock shows under your feet.
@export var floor_depth: float = 2.5
## Where the runner and the gate stand, counted from the middle of the screen.
@export var runner_x: float = -10.5
@export var gate_x: float = 11.0
## The rock on both sides climbs in steps: how far out each one starts, and how high its top is.
@export var steps: Array[Vector2i] = [Vector2i(15, 2), Vector2i(17, 5), Vector2i(20, 9)]
@export_group("Light")
## What's left of the colors before the lantern lights. Dim enough that the rock melts into the background.
@export var ambient: Color = Color(0.24, 0.25, 0.32)
## What's left of them once it's lit, and how many seconds the cave takes to get there.
@export var ambient_lit: Color = Color(0.85, 0.82, 0.86)
@export var wake_time: float = 1.2
## How far the lantern's light reaches, in tiles.
@export var reach: float = 19.0

var _dim: CanvasModulate
var _floor: Node2D
var _lantern: Lantern


func _ready() -> void:
	layer = -1
	_dim = CanvasModulate.new()
	_dim.color = ambient
	add_child(_dim)
	_floor = Node2D.new()
	add_child(_floor)
	_floor.add_child(_make_rock())
	var gate := Gate.new()
	gate.position.x = gate_x * TILE
	_floor.add_child(gate)
	var runner := AnimatedSprite2D.new()
	runner.sprite_frames = RUNNER
	runner.position = Vector2(runner_x * TILE, -12.0)
	runner.play(&"idle")
	_floor.add_child(runner)
	_lantern = Lantern.new()
	_lantern.reach = reach
	_lantern.monitoring = false  # there's nobody here to run past it
	add_child(_lantern)
	_lantern.set_dark(true)
	# A light only touches layer 0 unless you say otherwise. This one is for the cave, not the words.
	for light: PointLight2D in _lantern.find_children("*", "PointLight2D", true, false):
		light.range_layer_min = layer
		light.range_layer_max = layer


## Fits the cave to the screen: the floor along the bottom, and the lantern in the gap the title left for it.
func arrange(screen: Vector2, lantern_at: Vector2) -> void:
	# Whole pixels keep the art crisp.
	_floor.position = Vector2(screen.x / 2.0, screen.y - floor_depth * TILE).round()
	_lantern.position = lantern_at.round()


func light() -> void:
	_lantern.catch_fire()
	create_tween().tween_property(_dim, "color", ambient_lit, wake_time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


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
