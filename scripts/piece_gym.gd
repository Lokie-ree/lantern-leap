extends Node2D
## Every piece in a row, each with its own clock. Restart takes you back to the last piece you
## started, and running off the end brings you back to the one the gym opens on.

## The piece the gym opens on, counted from 1. Set it to the one you're trying out.
@export var first: int = 1

@onready var _player: Player = $Player
@onready var _camera: FollowCamera = $Camera
@onready var _dark: Dark = $Dark
@onready var _label: Label = $Hud/Time
@onready var _pieces: Array[Node] = $Pieces.get_children()

var _current: int = 0
## Fixed steps since you crossed the start post. -1 when the clock isn't running.
var _steps: int = -1
var _before_x: float = 0.0
## Lit and dark bests are kept apart, so you can compare them.
var _bests: Dictionary[int, float] = {}
## True if the dark switch was flipped since the start post. Such a try sets no best.
var _mixed: bool = false
var _was_dark: bool = false


func _ready() -> void:
	_go_to(first - 1)


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		_go_to(_current)
		return
	var x: float = _player.position.x
	if _dark.on != _was_dark:
		_was_dark = _dark.on
		_mixed = true
		_show("")
	if _steps >= 0:
		_steps += 1
	for i: int in _pieces.size():
		if _crossed(x, _piece(i).position.x):
			_current = i
			_steps = 0
			_mixed = false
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
		_go_to(first - 1)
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
	if not _mixed:
		_bests[_best_key()] = minf(_bests.get(_best_key(), INF), time)
	_steps = -1
	_show("%.2f" % time)


func _go_to(index: int) -> void:
	_current = index
	_steps = -1
	_player.place(_piece(index).start_position())
	_before_x = _player.position.x
	_camera.snap()
	_dark.reset()
	get_tree().call_group("lanterns", "put_out")
	get_tree().call_group(Crumble.GROUP, "regrow")
	_show("")


func _best_key() -> int:
	return _current * 2 + (1 if _dark.on else 0)


func _show(time: String) -> void:
	var best: String = "best %.2f" % _bests[_best_key()] if _bests.has(_best_key()) else ""
	if _dark.on:
		best = "dark   " + best
	_label.text = "%d. %s   %s   %s" % [_current + 1, _piece(_current).title, time, best]
