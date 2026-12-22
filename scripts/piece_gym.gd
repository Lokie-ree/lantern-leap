extends Node2D
## Every piece in a row, each with its own clock. Restart takes you back to the last piece you
## started, and running off the end brings you back to the first one.

@onready var _player: Player = $Player
@onready var _camera: FollowCamera = $Camera
@onready var _label: Label = $Hud/Time
@onready var _pieces: Array[Node] = $Pieces.get_children()

var _current: int = 0
## Fixed steps since you crossed the start post. -1 when the clock isn't running.
var _steps: int = -1
var _before_x: float = 0.0
var _bests: Dictionary[int, float] = {}


func _ready() -> void:
	_go_to(0)


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		_go_to(_current)
		return
	var x: float = _player.position.x
	if _steps >= 0:
		_steps += 1
	for i: int in _pieces.size():
		if _crossed(x, _piece(i).position.x):
			_current = i
			_steps = 0
	var piece: Piece = _piece(_current)
	if _steps >= 0:
		_show("%.2f" % _seconds())
		if _crossed(x, piece.position.x + piece.length * Piece.TILE):
			_finish()
	if _player.position.y > piece.miss_depth * Piece.TILE:
		_go_to(_current)
		_show("missed")
		return
	var last: Piece = _piece(_pieces.size() - 1)
	if last.tiles_in(x) > last.length + 6.0:
		_go_to(0)
		return
	_before_x = x


func _piece(index: int) -> Piece:
	return _pieces[index] as Piece


func _crossed(x: float, post: float) -> bool:
	return _before_x < post and x >= post


func _seconds() -> float:
	return _steps / float(Engine.physics_ticks_per_second)


func _finish() -> void:
	var time: float = _seconds()
	_bests[_current] = minf(_bests.get(_current, INF), time)
	_steps = -1
	_show("%.2f" % time)


func _go_to(index: int) -> void:
	_current = index
	_steps = -1
	_player.position = _piece(index).start_position()
	_player.velocity = Vector2.ZERO
	_player.reset_physics_interpolation()
	_before_x = _player.position.x
	_camera.snap()
	_show("")


func _show(time: String) -> void:
	var best: String = "best %.2f" % _bests[_current] if _bests.has(_current) else ""
	_label.text = "%d. %s   %s   %s" % [_current + 1, _piece(_current).title, time, best]
