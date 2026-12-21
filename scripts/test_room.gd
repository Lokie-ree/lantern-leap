extends Node2D
## The room for judging how running and jumping feel. No clock, no goal, no way to lose.

@onready var _player: Player = $Player
@onready var _camera: FollowCamera = $Camera
@onready var _start: Vector2 = _player.position


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		_player.position = _start
		_player.velocity = Vector2.ZERO
		_player.reset_physics_interpolation()
		_camera.snap()
