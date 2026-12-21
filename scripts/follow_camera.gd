class_name FollowCamera
extends Camera2D
## The view that follows the runner. A Camera2D doesn't draw anything: it decides which part of the
## world is on screen, like scrolling a page. Its limit_* values stop it at the room's edges.
##
## Sideways it looks ahead of you. Up and down it waits until you land, so a jump doesn't shake the view.

const TILE: float = 16.0

@export var target_path: NodePath
@export_group("Framing (tiles)")
## How far the view looks ahead of you. 6 shows about 24 tiles in front.
@export var look_ahead: float = 6.0
## How far your feet sit below the middle of the view. 3 leaves 6 tiles under you.
@export var feet_below_middle: float = 3.0
@export_group("Smoothing (higher = snappier)")
@export var look_ahead_speed: float = 2.5
@export var vertical_speed: float = 6.0

var _target: Player
var _ahead: float = 0.0
var _ground_y: float = 0.0


func _ready() -> void:
	_target = get_node(target_path) as Player
	# This camera moves on the same fixed steps as the player (process_callback is Physics in the
	# scene). Otherwise the two drift against each other and shimmer.
	process_physics_priority = 10  # after the player has moved
	snap()


## Jump straight to the player, with no smoothing.
func snap() -> void:
	_ahead = look_ahead * TILE
	_ground_y = _target.position.y
	_place()
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if absf(_target.velocity.x) > TILE:
		var wanted: float = signf(_target.velocity.x) * look_ahead * TILE
		_ahead = lerpf(_ahead, wanted, 1.0 - exp(-look_ahead_speed * delta))
	# Follow you up only once you've landed, but follow you down right away.
	if _target.is_on_floor() or _target.position.y > _ground_y:
		_ground_y = lerpf(_ground_y, _target.position.y, 1.0 - exp(-vertical_speed * delta))
	_place()


func _place() -> void:
	var feet: float = _ground_y + 12.0
	position = Vector2(_target.position.x + _ahead, feet - feet_below_middle * TILE)
