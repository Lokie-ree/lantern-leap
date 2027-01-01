extends Node
## Leaves the page in the middle of a run and checks that everything waits for your next move.
## Run it after changing scripts/touch_controls.gd or scripts/course.gd:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/hold_check.tscn

const SCENE: String = "res://scenes/courses/bridge.tscn"
## How long the page stays away, in fixed steps. A crumbling tile falls after 21.
const AWAY: int = 120

var _failed: bool = false
var _course: Course
var _player: Player
var _crumble: Crumble


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Run.save_path = "user://hold_check_%d.json" % OS.get_process_id()
	Run.read_save()
	Run.lights_out = false
	_course = (load(SCENE) as PackedScene).instantiate() as Course
	add_child(_course)
	_course.process_mode = Node.PROCESS_MODE_PAUSABLE
	_player = _course.get_node("Player") as Player
	_crumble = _course.get_node("Crumble") as Crumble
	await _steps(30)

	Touch.hold()
	_check("Leaving before your first move changes nothing", not Touch.held and not get_tree().paused)

	Input.action_press("move_right")
	await _until(func() -> bool: return not _crumble._left.is_empty())
	await _leave("On crumbling floor")
	Input.action_press("move_right")
	var x: float = _player.position.x
	var steps: int = _course.steps
	await _steps(1)
	_check("Your next move starts the clock and the runner together", not Touch.held and _course.steps == steps + 1 and _player.position.x > x)

	Input.action_release("move_right")
	await _until(func() -> bool: return _player.is_on_floor() and is_zero_approx(_player.velocity.x))
	await _leave("Standing still")
	Input.action_press("jump")
	steps = _course.steps
	await _steps(1)
	_check("A jump ends the wait too, and still jumps", _course.steps == steps + 1 and _player.velocity.y < 0.0)
	await _steps(5)
	await _leave("In the air")
	Input.action_press("lights")
	await _steps(2)
	Input.action_release("lights")
	_check("The dark switch doesn't end the wait", Touch.held and not Run.lights_out)
	Input.action_press("restart")
	await _steps(1)
	Input.action_release("restart")
	_check("Restarting does, from the start line", not Touch.held and not get_tree().paused and _course.steps == 0 and not _course.running)

	if FileAccess.file_exists(Run.save_path):
		DirAccess.remove_absolute(Run.save_path)
	print("HOLD CHECK ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


## Leaves the page, comes back, and checks that nothing moved.
func _leave(where: String) -> void:
	var before: Array = _state()
	Touch.hold()
	await _steps(AWAY)
	_check("%s: the clock, the runner and the floor all wait" % where, Touch.held and _course.running and _state() == before)


func _state() -> Array:
	return [_course.steps, _player.position, _player.velocity, _crumble._left.duplicate(), _crumble.get_used_cells().size()]


func _steps(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame
	await get_tree().process_frame


func _until(ready: Callable) -> void:
	for i: int in 1200:
		if ready.call():
			return
		await _steps(1)
	_check("Got there in time", false)


func _check(label: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("%s %s" % ["ok  " if ok else "FAIL", label])
