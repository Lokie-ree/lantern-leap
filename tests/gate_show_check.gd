extends Node
## Finishes every course with its own scripted runner and listens to the gate play the run back: the same notes, the
## same rhythm, the same falls, bridges and holes. Run it after changing scripts/gate_show.gd:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/gate_show_check.tscn
## To run one course, add "-- ledge", "-- roof", "-- bridge" or "-- fork" to the end.

## How far off the rhythm may be, in seconds.
const OFF_BEAT: float = 0.035
## What the show has to repeat as often as you did it.
const BIG_SOUNDS: Array[String] = ["skip", "spent"]
## What it repeats if you did it, but never faster than this many fixed steps apart.
const SMALL_SOUNDS: Array[String] = ["thump", "drop", "crumble"]
const APART: int = 7


## The runners from the other checks, without the checks themselves.
class LedgeRunner extends "res://tests/course_check.gd":
	const SCENE: String = "res://scenes/courses/ledge.tscn"

	func _ready() -> void:
		_course = get_child(0) as Course
		_player = _course.get_node("Player") as Player
		_bridge = _course.get_node("Bridge") as LightBridge

	## Jumps the rock late enough to touch the lantern in front of it, so all five light.
	func all_five() -> float:
		return await _play(OPENING + _over_rock(19.2) + FIRST_GAP + BRIDGE)

	## Falls at the first gap, then takes the hook.
	func fall() -> float:
		return await _run([10.5, 18.2, 38.6] as Array[float], 63.0, 0.0, 4, 6)


class RoofRunner extends "res://tests/roof_check.gd":
	const SCENE: String = "res://scenes/courses/low_roof.tscn"

	func _ready() -> void:
		_course = get_child(0) as Course
		_player = _course.get_node("Player") as Player

	func clean() -> float:
		return await _play(TOP)

	func fall() -> float:
		return await _play(TOP.slice(0, 4), false, [72.0, 9, 6])


class BridgeRunner extends "res://tests/bridge_check.gd":
	const SCENE: String = "res://scenes/courses/bridge.tscn"

	func _ready() -> void:
		_course = get_child(0) as Course
		_player = _course.get_node("Player") as Player

	func clean() -> float:
		return await _play(TOP)

	## Lets the trapdoor drop it into the tunnel.
	func fall() -> float:
		return await _play(TOP.slice(0, 4), {"stop": 64.5})


class ForkRunner extends "res://tests/fork_check.gd":
	const SCENE: String = "res://scenes/courses/fork.tscn"

	func _ready() -> void:
		_course = get_child(0) as Course
		_player = _course.get_node("Player") as Player
		# The timings fork_check finds for the two lanterns you turn back for.
		_pit_lantern = [["left", 23.8, 31], ["jump", 25.4, 18]]
		_rocks_lantern = [["jump", 59.4, 24], ["left", 63.5, 22], ["jump", 64.6, 20]]

	## All four lanterns, across the bridge that spends them, then the hook.
	func all_four() -> float:
		return await _play(_lantern_run([]), false, INF, [102.0, 6, 8])

	## Three lanterns, the long jump and the last bridge.
	func best() -> float:
		return await _play(_lantern_run([2]) + [["jump", 80.75, FULL]])

	func bottom() -> float:
		return await _play([])


var _failed: bool = false
var _course: Course
var _show: GateShow
var _runner: Node
## Every sound since the last restart, and when each note played, in fixed steps.
var _heard: Array[String] = []
var _beats: Array[int] = []
## When each small sound last played, and the shortest wait between two of the same.
var _last: Dictionary[String, int] = {}
var _closest: int = 9999
var _step: int = 0


func _ready() -> void:
	Run.save_path = "user://gate_show_check_%d.json" % OS.get_process_id()
	Run.read_save()
	Sfx.played.connect(_on_sound)
	var only: PackedStringArray = OS.get_cmdline_user_args()
	if only.is_empty() or "ledge" in only:
		_open(LedgeRunner.new(), LedgeRunner.SCENE)
		await _watch("Ledge, all five lit", await _runner.call("all_five"), 5)
		await _watch("Ledge, two lit", await _runner.call("fall"), 2)
		await _turn_lights()
		await _watch("Ledge, in the dark", await _runner.call("fall"), 2)
		await _turn_lights()
		await _leave_early("fall")
		await _close()
	if only.is_empty() or "roof" in only:
		_open(RoofRunner.new(), RoofRunner.SCENE)
		await _watch("Low Roof, clean", await _runner.call("clean"), 5)
		await _watch("Low Roof, one fall", await _runner.call("fall"), 4)
		await _close()
	if only.is_empty() or "bridge" in only:
		_open(BridgeRunner.new(), BridgeRunner.SCENE)
		await _watch("Bridge, clean", await _runner.call("clean"), 5)
		await _watch("Bridge, dropped by the trapdoor", await _runner.call("fall"), 4)
		await _leave_early("clean")
		await _close()
	if only.is_empty() or "fork" in only:
		_open(ForkRunner.new(), ForkRunner.SCENE)
		await _watch("The Fork, all four lit", await _runner.call("all_four"), 4)
		await _watch("The Fork, the best line", await _runner.call("best"), 3)
		await _watch("The Fork, by the bottom", await _runner.call("bottom"), 0)
		await _close()
	if FileAccess.file_exists(Run.save_path):
		DirAccess.remove_absolute(Run.save_path)
	print("GATE SHOW CHECK ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


func _physics_process(_delta: float) -> void:
	_step += 1


func _open(runner: Node, scene: String) -> void:
	_course = (load(scene) as PackedScene).instantiate() as Course
	_runner = runner
	_runner.add_child(_course)
	add_child(_runner)
	_show = _course.get_node("GateShow") as GateShow
	(_course.get_node("Player") as Player).placed.connect(_forget)


func _close() -> void:
	_runner.queue_free()
	await get_tree().physics_frame


func _forget() -> void:
	_heard.clear()
	_beats.clear()
	_last.clear()
	_closest = 9999
	_step = 0


func _on_sound(sound: String) -> void:
	_heard.append(sound)
	if _is_note(sound):
		_beats.append(_step)
	if sound in SMALL_SOUNDS:
		_closest = mini(_closest, _step - _last.get(sound, -9999))
		_last[sound] = _step


## You play the chime, and the gate plucks it.
func _is_note(sound: String) -> bool:
	return sound.begins_with("lantern_") or sound.begins_with("pluck_")


func _notes() -> Array[String]:
	var notes: Array[String] = []
	for sound: String in _heard:
		if _is_note(sound):
			notes.append(sound.get_slice("_", 1))
	return notes


func _turn_lights() -> void:
	await _runner.call("_restart")
	Input.action_press("lights")
	await get_tree().physics_frame
	Input.action_release("lights")


## How the bridges of light and the crumbling floor look right now.
func _scenery() -> Array:
	var found: Array = []
	for bridge: LightBridge in _show._bridges:
		found.append(bridge.state())
	if _show._crumble != null:
		found.append(_show._crumble.get_used_cells().size())
	return found


## Call it right as a run finishes.
func _watch(label: String, seconds: float, lit: int) -> void:
	var notes: Array[String] = _notes()
	var beats: Array[int] = _beats.duplicate()
	var big: Array = BIG_SOUNDS.map(func(sound: String) -> int: return _heard.count(sound))
	var small: Array = ["drop", "crumble"].map(func(sound: String) -> bool: return sound in _heard)
	var steps: int = _course.steps
	var scenery: Array = _scenery()
	var whole: bool = lit == _course._tune.size()
	_check("%s: finished in %.2f s with %d notes" % [label, seconds, lit], seconds < INF and notes.size() == lit and _show.playing)
	_check("%s: the chord waits for the end of the show" % label, not "whole_tune" in _heard)
	_forget()
	while _show.playing and _step < 600:
		await get_tree().physics_frame
	print("%s: the show takes %.2f s" % [label, _step / 60.0])
	_check("%s: it plays the notes you lit, and no others" % label, _notes() == notes)
	_check("%s: and the big jumps and bridges %s" % [label, big], BIG_SOUNDS.map(func(sound: String) -> int: return _heard.count(sound)) == big)
	_check("%s: and falls and crumbling floor %s, without rattling" % [label, small], ["drop", "crumble"].map(func(sound: String) -> bool: return sound in _heard) == small and _closest >= APART)
	_check("%s: the deep chord only if every lantern is lit" % label, ("whole_tune" in _heard) == whole)
	var faster: float = seconds / _show.play_time
	var on_beat: bool = _beats.size() == beats.size()
	for i: int in range(1, mini(beats.size(), _beats.size())):
		on_beat = on_beat and absf((_beats[i] - _beats[0]) - (beats[i] - beats[0]) / faster) / 60.0 <= OFF_BEAT
	_check("%s: in your rhythm" % label, on_beat)
	_check("%s: every lantern is left as you left it" % label, _course._tune.filter(func(lantern: Lantern) -> bool: return lantern.lit).size() == lit)
	_check("%s: and so are the bridges and the floor" % label, _scenery() == scenery)
	_check("%s: your time doesn't move" % label, _course.steps == steps and _course.finished)
	var end := _course.get_node("EndScreen") as EndScreen
	for i: int in end.wait_steps + 2:
		await get_tree().physics_frame
	_check("%s: then the end screen comes up" % label, end.visible)


## Restarting at any point has to put the whole stage back.
func _leave_early(run: String) -> void:
	var camera := _course.get_node("Camera") as FollowCamera
	await _runner.call("_restart")
	var fresh: Array = _scenery()
	for after: int in [1, 40, 70, 150, 190]:
		await _runner.call(run)
		for i: int in after:
			await get_tree().physics_frame
		await _runner.call("_restart")
		var back: bool = camera.zoom == Vector2.ONE and camera.limit_enabled and not _show.visible and not _show.playing and _scenery() == fresh
		for lantern: Lantern in _course._tune:
			back = back and not lantern.lit and lantern.scale == Vector2.ONE
		for i: int in 260:
			await get_tree().physics_frame
		_check("%s: restarting %.2f s in puts everything back, and nothing comes after" % [_course.data.title, after / 60.0], back and not (_course.get_node("EndScreen") as EndScreen).visible and not _course.finished)


func _check(label: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("%s %s" % ["ok  " if ok else "FAIL", label])
