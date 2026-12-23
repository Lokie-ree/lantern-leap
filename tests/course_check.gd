extends Node2D
## A scripted runner takes every route through a course and times it. Run it after changing a course:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/course_check.tscn
## To time one route, add "-- fast", "-- tune", "-- skip", "-- hook" or "-- early" to the end.

const TILE: float = 16.0
const STEPS_PER_SECOND: float = 60.0
const LEDGE: PackedScene = preload("res://scenes/courses/ledge.tscn")
## Take off a little before each edge, in tiles: the 2-tile gap, the 5-tile gap, the skip, the gap after it.
const EDGES: Array[float] = [12.0, 26.0, 48.0, 61.0]
const EARLY: float = 0.35
## Steps after turning back in the hook before a try counts as stuck.
const GIVE_UP: int = 300
## Cues for the tune, as [tile, way, jump]: once you pass that tile, go that way (1 right, -1 left)
## and hold or let go of jump. The first three jumps and the last two are the same in both lines.
const TUNE_START: Array[Array] = [[9.8, 1, true], [13.0, 1, false], [25.0, 1, true], [28.4, 1, false], [34.2, 1, true], [37.6, 1, false]]
const TUNE_END: Array[Array] = [[55.5, 1, true], [58.5, 1, false], [62.7, 1, true], [66.0, 1, false], [69.8, 1, true], [73.0, 1, false]]
## Straight over the skip, past the high lantern before it.
const PASS_IT: Array[Array] = [[47.7, 1, true], [51.0, 1, false]]
## Jump for the high lantern, turn back in the air, then run up to the skip again.
const GO_BACK: Array[Array] = [[42.7, 1, true], [45.95, -1, true], [46.1, 1, false], [48.2, 1, true], [51.2, 1, false]]

var _course: Course
var _player: Player
var _failed: bool = false
## Every sound since the last restart, except footsteps.
var _heard: Array[String] = []
## Times the lantern on the hook's shelf played for a runner climbing out from below. It shouldn't.
var _climb_notes: int = 0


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
		_check("A clean run plays the skip's chord once", _heard.count("skip") == 1)
		_check("A clean run has no miss in it", not ("drop" in _heard or "thud" in _heard or "bonk" in _heard))
		_check("Only jumping the gaps leaves holes in the tune", _notes().size() < 6)
	if only.is_empty() or "tune" in only:
		await _check_tune()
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


## The numbers of the lanterns you heard, in order.
func _notes() -> Array[int]:
	var notes: Array[int] = []
	for sound: String in _heard:
		if sound.begins_with("lantern_"):
			notes.append(int(sound.trim_prefix("lantern_")))
	return notes


## Seven notes cost no time. The one before the skip does, so the clock and the tune pull apart.
func _check_tune() -> void:
	var seven: float = await _play(TUNE_START + PASS_IT + TUNE_END)
	print("Seven notes at full speed: %.2f s, notes %s" % [seven, _notes()])
	_check("All but the high lantern fit in the fastest time", _notes() == [1, 2, 3, 4, 6, 7, 8] and seven <= 9.05)
	_check("A hole in the tune gets no final chord", not "whole_tune" in _heard)
	var whole: float = await _play(TUNE_START + GO_BACK + TUNE_END)
	print("The whole tune: %.2f s, notes %s" % [whole, _notes()])
	_check("The whole tune plays in order, with its final chord", _notes() == [1, 2, 3, 4, 5, 6, 7, 8] and "whole_tune" in _heard)
	_check("The whole tune costs at least half a second", whole - seven >= 0.5)


## Follows a list of cues to the finish.
func _play(cues: Array[Array]) -> float:
	await _restart()
	Input.action_press("move_right")
	var next: int = 0
	for step: int in 1200:
		var x: float = _player.position.x / TILE
		if next < cues.size():
			var going_left: bool = next > 0 and cues[next - 1][1] < 0
			var at: float = cues[next][0]
			if (x <= at) if going_left else (x >= at):
				Input.action_release("move_left" if cues[next][1] > 0 else "move_right")
				Input.action_press("move_right" if cues[next][1] > 0 else "move_left")
				if not (going_left or cues[next][1] < 0) or not cues[next][2]:
					Input.action_release("jump")
				if cues[next][2]:
					Input.action_press("jump")
				next += 1
		await get_tree().physics_frame
		if _course.finished:
			return _course.seconds()
	return INF


func _restart() -> void:
	for action: String in ["move_left", "move_right", "jump", "restart"]:
		Input.action_release(action)
	Input.action_press("restart")
	await get_tree().physics_frame
	Input.action_release("restart")
	for i: int in 3:
		await get_tree().physics_frame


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
				# A runner who gets up top and falls back in did come from above, so only count clean climbs.
				if time < INF:
					_climb_notes += _notes().count(7)
				ways += 1 if time < INF else 0
				best = minf(best, time)
	print("%d ways out of the hook found, and the shelf's lantern played %d times" % [ways, _climb_notes])
	_check("Climbing out past the shelf's lantern is quiet", _climb_notes == 0)
	return best


## Runs right, jumping at each given spot. With "turn", turns back left there and climbs the hook.
## With "until", stops there and only says whether you made it along the top.
func _run(jumps: Array[float], turn: float, until: float = 0.0, wait: int = 0, pause: int = 0) -> float:
	await _restart()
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
