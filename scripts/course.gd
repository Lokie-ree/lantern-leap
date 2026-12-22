class_name Course
extends Node2D
## One course: a clock from your first move to the finish post. Restart puts you back at the start.
##
## Splits, medals and saved bests come later. For now the best lasts until you close the game.

const TILE: float = 16.0

@export var title: String = "Course"
## The finish post, in tiles.
@export var finish: int = 80:
	set(value):
		finish = value
		queue_redraw()
@export var post_color: Color = Color(0.32, 0.39, 0.5)

## Fixed steps since your first move.
var steps: int = 0
var running: bool = false
var finished: bool = false
## Lit and dark bests are kept apart, so you can compare them.
var _bests: Dictionary[bool, float] = {}
## True if the dark switch was flipped mid-run. Such a run sets no best.
var _mixed: bool = false
var _was_dark: bool = false

@onready var _player: Player = $Player
@onready var _camera: FollowCamera = $Camera
@onready var _dark: Dark = $Dark
@onready var _label: Label = $Hud/Time
@onready var _start: Vector2 = _player.position


func _ready() -> void:
	process_physics_priority = 5  # after the player has moved
	_show()


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		_restart()
		return
	if _dark.on != _was_dark:
		_was_dark = _dark.on
		_mixed = running
	if not running and not finished and not _player.velocity.is_equal_approx(Vector2.ZERO):
		running = true
	if running:
		steps += 1
		if _player.position.x >= finish * TILE:
			running = false
			finished = true
			if not _mixed:
				_bests[_dark.on] = minf(_bests.get(_dark.on, INF), seconds())
	_show()


func seconds() -> float:
	return steps / float(Engine.physics_ticks_per_second)


func _restart() -> void:
	steps = 0
	running = false
	finished = false
	_mixed = false
	_player.position = _start
	_player.velocity = Vector2.ZERO
	_player.reset_physics_interpolation()
	_camera.snap()
	_dark.reset()
	get_tree().call_group("lanterns", "put_out")
	_show()


func _show() -> void:
	var text: String = "%s   %.2f" % [title, seconds()]
	if _dark.on:
		text += "   dark"
	if _bests.has(_dark.on):
		text += "   best %.2f" % _bests[_dark.on]
	_label.text = text


func _draw() -> void:
	draw_rect(Rect2(finish * TILE - 1.0, -4.0 * TILE, 2.0, 4.0 * TILE), post_color)
