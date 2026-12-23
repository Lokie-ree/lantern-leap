extends Node2D
## A scripted runner takes every route through a course and times it. Run it after changing a course:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/course_check.tscn
## To time one route, add "-- fast", "-- skip", "-- hook" or "-- early" to the end.

const TILE: float = 16.0
const STEPS_PER_SECOND: float = 60.0
const LEDGE: PackedScene = preload("res://scenes/courses/ledge.tscn")
## Take off a little before each edge, in tiles: the 2-tile gap, the 5-tile gap, the skip, the gap after it.
const EDGES: Array[float] = [12.0, 26.0, 48.0, 61.0]
const EARLY: float = 0.35
## Steps after turning back in the hook before a try counts as stuck.
const GIVE_UP: int = 300
const LANTERN_SCALE: Array[String] = [
	"lantern_1", "lantern_2", "lantern_3", "lantern_4", "lantern_5", "lantern_6", "lantern_7", "lantern_8"]

var _course: Course
var _player: Player
var _failed: bool = false
## Every sound since the last restart, except footsteps.
var _heard: Array[String] = []


func _ready() -> void:
	_course = LEDGE.instantiate() as Course
	add_child(_course)
	_player = _course.get_node("Player") as Player
	_player.placed.connect(func() -> void: _heard.clear())
	Sfx.played.connect(_on_sound)
	var only: PackedStringArray = OS.get_cmdline_user_args()
	if only.is_empty() or "fast" in only:
		var fast: float = await _run(EDGES, -1.0)
		print("Every jump landed: %.2f s" % fast)
		_check("The fast line is 8 to 12 s", fast >= 8.0 and fast <= 12.0)
		print("Heard: ", ", ".join(_heard))
		var notes: Array[String] = _heard.filter(func(sound: String) -> bool: return sound.begins_with("lantern"))
		_check("A clean run plays the whole lantern scale", notes == LANTERN_SCALE)
		_check("A clean run plays the skip's chord once", _heard.count("skip") == 1)
		_check("A clean run has no miss in it", not ("drop" in _heard or "thud" in _heard or "bonk" in _heard))
	if only.is_empty() or "skip" in only:
		await _check_skip()
	if only.is_empty() or "hook" in only:
		var hook: float = await _best_hook([12.0, 26.0])
		print("Drop at the skip, then the hook: %.2f s" % hook)
		_check("Missing the skip still finishes", hook < INF)
		_check("Missing the skip whooshes and plays no chord", "drop" in _heard and not "skip" in _heard)
	if only.is_empty() or "early" in only:
		var early: float = await _best_hook([38.6])
		print("Fall at the first gap, then the pit and the hook: %.2f s" % early)
		_check("Falling at the first gap still finishes", early < INF)
	print("COURSE CHECK ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


func _on_sound(sound: String) -> void:
	if sound != "step":
		_heard.append(sound)


## How many seconds of take-off land the skip.
func _check_skip() -> void:
	var worked: int = 0
	for late: int in range(-20, 9):
		var jumps: Array[float] = EDGES.duplicate()
		jumps[2] += late * 0.15
		if await _run(jumps, -1.0, 56.0) < INF:
			worked += 1
	print("Skip: take-off window about %.2f s" % (worked / STEPS_PER_SECOND))
	_check("The skip can be landed", worked > 0)


## The same timings the piece check tries on the hook.
func _best_hook(jumps: Array[float]) -> float:
	var best: float = INF
	var ways: int = 0
	for turn: float in [62.0, 62.5, 63.0, 63.5, 64.0, 64.5]:
		for wait: int in [0, 3, 6, 9, 12, 15]:
			for pause: int in [0, 3, 6]:
				var time: float = await _run(jumps, turn, 0.0, wait, pause)
				ways += 1 if time < INF else 0
				best = minf(best, time)
	print("%d ways out of the hook found" % ways)
	return best


## Runs right, jumping at each given spot. With "turn", turns back left there and climbs the hook.
## With "until", stops there and only says whether you made it along the top.
func _run(jumps: Array[float], turn: float, until: float = 0.0, wait: int = 0, pause: int = 0) -> float:
	for action: String in ["move_left", "move_right", "jump", "restart"]:
		Input.action_release(action)
	Input.action_press("restart")
	await get_tree().physics_frame
	Input.action_release("restart")
	for i: int in 3:
		await get_tree().physics_frame
	var next: int = 0
	var turned: int = -1
	var climbed: int = -1
	var turned_at: int = -1
	for step: int in 1200:
		var x: float = _player.position.x / TILE
		var low: bool = _player.position.y > 3.0 * TILE
		if turned < 0 and turn > 0.0 and low and x >= turn:
			turned = 0
			turned_at = step
		if turned < 0 or climbed >= 0:
			Input.action_release("move_left")
			Input.action_press("move_right")
		if turned >= 0 and climbed < 0:
			Input.action_release("move_right")
			Input.action_press("move_left")
			if turned == wait:
				Input.action_release("jump")
				Input.action_press("jump")
			turned += 1
			if turned > wait + 5 and _player.is_on_floor() and not low:
				climbed = 0
		if climbed >= 0:
			if climbed == 0:
				Input.action_release("jump")
			if climbed == pause:
				Input.action_press("jump")
			climbed += 1
		if turned < 0 and next < jumps.size() and x >= jumps[next] - EARLY:
			Input.action_release("jump")
			Input.action_press("jump")
			next += 1
		await get_tree().physics_frame
		if until > 0.0 and _player.position.x > until * TILE:
			return INF if _player.position.y > 0.0 else 0.0
		if turned_at >= 0 and step - turned_at > GIVE_UP:
			return INF
		if _course.finished:
			return _course.seconds()
	return INF


func _check(label: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("%s %s" % ["ok  " if ok else "FAIL", label])
