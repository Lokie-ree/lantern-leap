extends Node2D
## A scripted runner takes the rough Fork's routes from start to finish, times them, and checks the route
## label on the end screen. Run it after changing the player or the Fork:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/fork_check.tscn
## To run one part, add "-- top", "-- light" or "-- falls" to the end.

const TILE: float = 16.0
const FORK: PackedScene = preload("res://scenes/courses/fork.tscn")
const FULL: int = 30
## What to do and where, in order: jump at a tile and hold for some steps, or push left from a tile for some
## steps. The runner holds right the rest of the time.
const GAP_1: Array = [["jump", 14.55, 9]]
const PIT: Array = [["jump", 24.45, 10]]
const GAP_2: Array = [["jump", 32.55, FULL]]
const ROCKS: Array = [["jump", 59.4, FULL]]
const LAST_ROCK: Array = [["jump", 73.4, FULL]]
## The same stretches, reaching for the lantern in each one.
const GAP_1_LANTERN: Array = [["jump", 12.84, 24]]
const LOW_ROCK_LANTERN: Array = [["jump", 52.76, 24]]
## The middle's dip, with a press short enough to slip under the low ceiling.
const DIP: Array = [["jump", 63.6, 10]]

var _course: Course
var _player: Player
var _bridge: LightBridge
var _failed: bool = false
var _pit_lantern: Array = []
var _rocks_lantern: Array = []
var _heard: Array[String] = []


func _ready() -> void:
	Run.save_path = "user://fork_check_%d.json" % OS.get_process_id()
	Run.read_save()
	_course = FORK.instantiate() as Course
	add_child(_course)
	_player = _course.get_node("Player") as Player
	_bridge = _course.get_node("Bridge") as LightBridge
	_player.placed.connect(func() -> void: _heard.clear())
	Sfx.played.connect(func(sound: String) -> void: _heard.append(sound))
	await _checks(OS.get_cmdline_user_args())
	if FileAccess.file_exists(Run.save_path):
		DirAccess.remove_absolute(Run.save_path)
	print("FORK CHECK ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


func _checks(only: PackedStringArray) -> void:
	if only.is_empty() or "top" in only:
		await _check_top()
	if only.is_empty() or "light" in only:
		await _check_light()
	if only.is_empty() or "falls" in only:
		await _check_falls()


func _check_top() -> void:
	var landed: int = 0
	var best: float = INF
	for late: int in 14:
		var time: float = await _play(GAP_1 + PIT + GAP_2 + ROCKS + LAST_ROCK + [["jump", 79.4 + late * 0.15, FULL]])
		if _course.route() != Course.Route.FAST:
			continue
		landed += 1
		best = minf(best, time)
		_check("Landing the long jump reads as fast, and the drop to the finish isn't a fall", _label() == "fast" and not "drop" in _heard)
	print("The long jump lands from %d take-off steps. Best run: %.2f s" % [landed, best])
	_check("The long jump can be landed, but only just", landed >= 2 and landed <= 5)


## Every set of three lanterns, each in one continuous run.
func _check_light() -> void:
	var best: float = INF
	for skipped: int in [1, 2, 3, 4]:
		await _find_ways(GAP_1 if skipped == 1 else GAP_1_LANTERN)
		var time: float = await _play(_lantern_run([skipped]))
		best = minf(best, time)
		print("Light, skipping lantern %d: %.2f s" % [skipped, time])
		_check("Three lanterns light the bridge", _bridge.is_open and _player.light == 3 and _label() == "fast")
	print("The cheapest light: %.2f s" % best)
	# Leaving the pocket costs speed. There has to be room to get it back before the long jump.
	await _find_ways(GAP_1)
	var landed: int = 0
	for late: int in 14:
		await _play(_lantern_run([1, 2]) + [["jump", 79.4 + late * 0.15, FULL]])
		landed += 1 if _course.route() == Course.Route.FAST and not _bridge.is_open else 0
	print("Straight out of the pocket, the long jump lands from %d take-off steps" % landed)
	_check("The pocket doesn't spoil the long jump", landed >= 2 and landed <= 5)
	await _play(_lantern_run([2, 4]))
	_check("Two lanterns don't light it, and the runner falls through", not _bridge.is_open and _course.route() == Course.Route.TRIED_THE_TOP)
	await _restart()
	_check("A restart takes the light, the bridge and the route away", _player.light == 0 and not _bridge.is_open and _course.route() == Course.Route.FAST)


## The pit and the pocket need you to turn back, so try a few timings of each and keep the best.
func _find_ways(opening: Array) -> void:
	var quickest: Array[float] = [INF, INF]
	for turn: float in [23.7, 23.8, 23.9]:
		for out: float in [25.4, 25.8]:
			for push: int in [25, 31]:
				var way: Array = [["left", turn, push], ["jump", out, 18]]
				var time: float = await _play(opening + way + GAP_2 + LOW_ROCK_LANTERN + ROCKS + LAST_ROCK, false, 60.0)
				if _player.light == (2 if opening == GAP_1 else 3) and time < quickest[0]:
					quickest[0] = time
					_pit_lantern = way
	for turn: float in [63.2, 63.5]:
		for out: float in [64.6, 64.9]:
			for push: int in [18, 22]:
				var way: Array = [["jump", 59.4, 24], ["left", turn, push], ["jump", out, 20]]
				var time: float = await _play(opening + PIT + GAP_2 + LOW_ROCK_LANTERN + way + LAST_ROCK, false, 79.0)
				if _player.light == (2 if opening == GAP_1 else 3) and time < quickest[1]:
					quickest[1] = time
					_rocks_lantern = way


## The top route, reaching for every lantern except these.
func _lantern_run(skipped: Array) -> Array:
	return ((GAP_1 if 1 in skipped else GAP_1_LANTERN) + (PIT if 2 in skipped else _pit_lantern) + GAP_2
			+ ([] if 3 in skipped else LOW_ROCK_LANTERN) + (ROCKS if 4 in skipped else _rocks_lantern) + LAST_ROCK)


func _check_falls() -> void:
	var first: float = await _play(DIP)
	print("Fall at the first gap: %.2f s" % first)
	_check("Falling before the tunnel reads as middle", _label() == "middle")
	_check("Falling sounds like one", "drop" in _heard)
	var second: float = await _play(GAP_1 + PIT + DIP)
	print("Fall at the second gap: %.2f s" % second)
	_check("Falling after the tunnel entrance reads as tried the top", _label() == "tried the top")
	var last: float = await _play(GAP_1 + PIT + GAP_2 + ROCKS + LAST_ROCK)
	print("Fall at the big gap: %.2f s" % last)
	_check("Falling at the big gap reads as tried the top", _label() == "tried the top")
	var dipped: float = await _play([])
	print("Fall at the first gap, then drop into the dip: %.2f s" % dipped)
	var mashed: float = await _play([], true)
	print("Hold right and mash jump the whole way: %.2f s, %s" % [mashed, _label()])
	_check("Every fall still finishes", maxf(maxf(first, second), maxf(last, maxf(dipped, mashed))) < INF)


## Plays a list of moves to the finish, or only as far as "until" on the top. Gives the time, or INF if the
## runner never got there.
func _play(moves: Array, mash: bool = false, until: float = INF) -> float:
	await _restart()
	var next: int = 0
	var hold: int = 0
	var left: int = 0
	var back: bool = false
	for step: int in 1500:
		var x: float = _player.position.x / TILE
		var feet: float = _player.position.y / TILE + 0.75
		if left == 0 and next < moves.size() and x >= moves[next][1]:
			if moves[next][0] == "jump":
				Input.action_release("jump")
				hold = moves[next][2]
			else:
				left = moves[next][2]
			next += 1
		# Off the dip's floor, and turning around on the way back.
		if x > 65.5 and x < 69.0 and feet > 8.9 and _player.is_on_floor():
			hold = FULL
		if feet > 8.9 and feet < 9.1 and x > 98.0:
			back = true
		elif feet > 12.9:
			back = false
		if mash:
			hold = 2 if step % 34 < 30 else 0
		var way: int = -1 if back or left > 0 else 1
		left = maxi(left - 1, 0)
		Input.action_release("move_right" if way < 0 else "move_left")
		Input.action_press("move_left" if way < 0 else "move_right")
		if hold > 0:
			if not Input.is_action_pressed("jump"):
				Input.action_press("jump")
			hold -= 1
		else:
			Input.action_release("jump")
		await get_tree().physics_frame
		if _course.finished:
			return _course.seconds()
		if _player.position.x >= until * TILE:
			return _course.seconds() if _course.route() == Course.Route.FAST else INF
	return INF


func _restart() -> void:
	for action: String in ["move_left", "move_right", "jump", "restart"]:
		Input.action_release(action)
	Input.action_press("restart")
	await get_tree().physics_frame
	Input.action_release("restart")
	for i: int in 3:
		await get_tree().physics_frame


func _label() -> String:
	var line := _course.get_node("EndScreen/%Route") as Label
	return line.text if line.visible else ""


func _check(label: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("%s %s" % ["ok  " if ok else "FAIL", label])
