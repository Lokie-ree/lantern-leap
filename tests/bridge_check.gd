extends Node2D
## A scripted runner plays Bridge: how forgiving each gap is, then every route from start to finish. Run it
## after changing the player, the crumbling tiles or Bridge:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/bridge_check.tscn
## To run one part, add "-- gaps", "-- top", "-- drop", "-- miss" or "-- falls" to the end.

const TILE: float = 16.0
const STEPS_PER_SECOND: float = 60.0
const BRIDGE: PackedScene = preload("res://scenes/courses/bridge.tscn")
const FULL: int = 30
const HOLDS: Array[int] = [1, 4, 7, 10, FULL]
## The gaps along the top: name, near edge, far edge.
const GAPS: Array[Array] = [["The dip", 18, 21], ["Onto the bridge", 28, 33], ["Under the rock", 38, 42], ["The gap after the ledge", 53, 58], ["The trapdoor", 70, 77], ["The hole after it", 83, 86]]
## A clean run: where to jump, in tiles, and how many steps to hold.
const TOP: Array[Array] = [[17.9, 4], [27.9, FULL], [37.9, 4], [52.9, FULL], [70.1, FULL], [82.7, FULL]]
## Where the crumbling floor before the trapdoor starts and ends, and how low the ground under each part is.
const TRAPDOOR: Vector2 = Vector2(62.0, 70.0)
const NEVER: float = INF

var _course: Course
var _player: Player
var _failed: bool = false
var _heard: Array[String] = []


func _ready() -> void:
	Run.save_path = "user://bridge_check_%d.json" % OS.get_process_id()
	Run.read_save()
	_course = BRIDGE.instantiate() as Course
	add_child(_course)
	_player = _course.get_node("Player") as Player
	_player.placed.connect(func() -> void: _heard.clear())
	Sfx.played.connect(func(sound: String) -> void: _heard.append(sound))
	var only: PackedStringArray = OS.get_cmdline_user_args()
	if only.is_empty() or "gaps" in only:
		await _check_gaps()
	if only.is_empty() or "top" in only:
		await _check_top()
	if only.is_empty() or "drop" in only:
		await _check_drop()
	if only.is_empty() or "miss" in only:
		await _check_miss()
	if only.is_empty() or "falls" in only:
		await _check_falls()
	if FileAccess.file_exists(Run.save_path):
		DirAccess.remove_absolute(Run.save_path)
	print("BRIDGE CHECK ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


func _check_gaps() -> void:
	for gap: Array in GAPS:
		var line: String = "%s:" % gap[0]
		var windows: Dictionary[int, float] = {}
		for hold: int in HOLDS:
			var clean: int = 0
			for late: int in range(-24, 8):
				if await _clears(gap, late, hold):
					clean += 1
			windows[hold] = clean / STEPS_PER_SECOND
			line += "  hold %d: %.2f s" % [hold, windows[hold]]
		print(line)
		var name_of: String = gap[0]
		if name_of in ["The dip", "Under the rock"]:
			_check("%s: a short hop beats a full press" % name_of, windows[4] >= 1.5 * windows[FULL])
		elif name_of == "The trapdoor":
			_check("The trapdoor is as hard as a skip", absf(windows[FULL] - 0.14) <= 0.03)
		else:
			_check("%s: the window is easy (0.3 s or more)" % name_of, windows[FULL] >= 0.3)


## One jump at full speed. "late" is how many steps after the last one on the floor. True if you land on the
## far side without losing speed.
func _clears(gap: Array, late: int, hold: int) -> bool:
	await _restart()
	_player.place(Vector2(gap[1] - 4.5, -0.75) * TILE)
	_player.velocity.x = _player.top_speed * TILE
	Input.action_press("move_right")
	var per_step: float = _player.top_speed / STEPS_PER_SECOND
	var left: int = -1
	for step: int in 110:
		var x: float = _player.position.x / TILE
		if left < 0 and x - 0.375 + per_step >= float(gap[1]) + late * per_step:
			Input.action_press("jump")
			left = hold
		elif left > 0:
			left -= 1
		if left == 0:
			Input.action_release("jump")
		await get_tree().physics_frame
		if _player.position.y > 0.2 * TILE or _player.speed_share() < 0.9:
			return false
		if left >= 0 and _player.is_on_floor() and _player.position.x / TILE + 0.375 > float(gap[2]):
			return true
	return false


func _check_top() -> void:
	var clean: float = await _play(TOP)
	_tell("Clean along the top", clean)
	print("Heard: ", ", ".join(_heard.filter(func(sound: String) -> bool: return not sound in ["step", "crackle", "crumble"])))
	_check("A clean run along the top finishes in 8 to 12 s", clean >= 8.0 and clean <= 12.0)
	_check("It lights every lantern", _course._gate_show.is_whole())
	var tune: Array = _heard.filter(func(sound: String) -> bool: return sound.begins_with("lantern_"))
	_check("Its own tune plays, in order", tune == _course.data.notes.map(func(note: int) -> String: return "lantern_%d" % note))
	_check("It earns gold", _course.medal == CourseData.Medal.GOLD)
	_check("The trapdoor jump plays its own chord, once", _heard.count("skip") == 1)
	_check("Nothing on it sounds like a fall, not even the way down at the end", not "drop" in _heard)
	var again: float = await _play(TOP)
	_check("Every tile grows back when you restart", is_equal_approx(again, clean))


## Stops on the crumbling floor before the trapdoor, and lets it drop you into the tunnel.
func _check_drop() -> void:
	var clean: float = await _play(TOP)
	var drops: Array[float] = []
	for stop: float in [62.5, 63.5, 64.5, 65.5, 66.5, 67.5]:
		drops.append(await _play(TOP.slice(0, 4), {"stop": stop}))
	print("Clean, then let the trapdoor drop you: %.2f to %.2f s" % [drops.min(), drops.max()])
	_check("Stop anywhere on it and you still finish", drops.max() < INF)
	_check("It costs 0.5 s or more against the jump", drops.min() - clean >= 0.5)


## Runs off the end of the trapdoor's floor, and takes the switchback.
func _check_miss() -> void:
	var clean: float = await _play(TOP)
	var drop: float = await _play(TOP.slice(0, 4), {"stop": 62.5})
	var best: float = INF
	var ways: int = 0
	for turn: float in [90.0, 90.6, 91.2]:
		for wait: int in [6, 10, 14]:
			for back: float in [84.4, 85.2, 86.0]:
				var time: float = await _play(TOP.slice(0, 4), {"turn": turn, "wait": wait, "back": back})
				ways += 1 if time < INF else 0
				best = minf(best, time)
	print("Clean, then miss the trapdoor jump: %.2f s (%d of 27 ways out found)" % [best, ways])
	_check("There's a way out of a miss", best < INF)
	_check("A miss costs at least 1 s more than letting it drop you", best - drop >= 1.0)
	if best < INF:
		print("The jump is the better bet if you land it more than %.0f%% of the time" % (100.0 * (best - drop) / (best - clean)))


func _check_falls() -> void:
	var clean: float = await _play(TOP)
	for count: int in [1, 2]:
		var best: float = INF
		var hook: Dictionary = {}
		for turn: float in [54.0, 54.5, 55.0, 55.5, 56.0]:
			for wait: int in [6, 9, 12, 15]:
				for run: int in [0, 6]:
					var ways: Dictionary = {"hook_turn": turn, "hook_wait": wait, "hook_run": run}
					var time: float = await _play(_after_hook(count), ways)
					if time < best:
						best = time
						hook = ways
		print("Fall at %s, then land the trapdoor jump: %.2f s, %s" % [str(GAPS[count][0]).to_lower(), best, hook])
		_check("There's a way back up, and it costs 0.5 s or more", best < INF and best - clean >= 0.5)
		if best < INF:
			hook["stop"] = 62.5
			_tell("The same fall, then let the trapdoor drop you", await _play(_after_hook(count).slice(0, count), hook))
	var dips: float = await _play(TOP.slice(1))
	_tell("Run into the dip and climb out, clean after that", dips)
	_check("Dropping into the dip costs time, never the run", dips < INF and dips > clean)
	var stopped: float = await _play(TOP, {"pause": 9.5})
	_tell("Stop on the first crumbling tiles and climb out, clean after that", stopped)
	_check("Stopping on the first ones costs time, never the run", stopped < INF and stopped > clean)


## The jumps up to this one, then only the trapdoor's.
func _after_hook(count: int) -> Array[Array]:
	return TOP.slice(0, count) + TOP.slice(4)


func _tell(what: String, time: float) -> void:
	print("%s: %.2f s, medal %s" % [what, time, CourseData.medal_name(_course.medal)])


## Plays a list of jumps to the finish, holding right. "ways" says what else to do: where to stop and let the
## floor drop you, and how to climb out of the hook and the switchback.
func _play(jumps: Array[Array], ways: Dictionary = {}) -> float:
	await _restart()
	var stop: float = ways.get("stop", NEVER)
	var pause: float = ways.get("pause", NEVER)
	var next: int = 0
	var hold: int = 0
	var hooked: int = -1
	var hook_up: int = -1
	var turned: int = -1
	var back_up: int = -1
	for step: int in 1800:
		var x: float = _player.position.x / TILE
		var feet: float = _player.position.y / TILE + 0.75
		var way: int = 1
		if next < jumps.size() and x >= jumps[next][0]:
			Input.action_release("jump")
			hold = jumps[next][1]
			next += 1
		if feet < 0.5 and (x >= stop and x < TRAPDOOR.y or x >= pause and x < 12.0):
			way = 0
		if feet > 0.9:
			pause = NEVER  # once is enough
		# In one of the two shallow dips and up against its side: jump out.
		if x < 23.0 and feet > 0.9 and hold == 0 and _player.is_on_floor() and is_zero_approx(_player.velocity.x):
			hold = 12
		# The hook under the ledge: turn back, up onto the shelf, then right.
		if hooked < 0 and x >= float(ways.get("hook_turn", NEVER)) and x < 58.0 and feet > 4.5:
			hooked = 0
		if hooked >= 0 and hook_up < 0:
			way = -1
			if hooked == int(ways["hook_wait"]):
				hold = FULL
			hooked += 1
			if hooked > int(ways["hook_wait"]) + 5 and _player.is_on_floor() and feet < 2.1:
				hook_up = 0
				hold = 0
		if hook_up >= 0:
			if x < 58.0:
				way = 1
			if hook_up == int(ways["hook_run"]) + 1:
				hold = FULL
			hook_up += 1
		# The switchback after the trapdoor: turn back, up onto the shelf, run left, then up to the right.
		if turned < 0 and x >= float(ways.get("turn", NEVER)) and feet > 5.0:
			turned = 0
		if turned >= 0 and back_up < 0:
			way = -1
			if turned == int(ways["wait"]):
				hold = FULL
			turned += 1
			if _player.is_on_floor() and feet < 3.1 and x <= float(ways["back"]):
				back_up = 0
				hold = 0
				way = 1
		elif back_up >= 0:
			back_up += 1
			if back_up == 7:
				hold = FULL
		if hooked > 90 and hook_up < 0 or turned > 150 and back_up < 0:
			return INF
		_press("move_left", way < 0)
		_press("move_right", way > 0)
		if hold > 0:
			_press("jump", true)
			hold -= 1
		else:
			_press("jump", false)
		await get_tree().physics_frame
		if _course.finished:
			return _course.seconds()
	return INF


func _press(action: String, down: bool) -> void:
	if down and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not down:
		Input.action_release(action)


func _restart() -> void:
	for action: String in ["move_left", "move_right", "jump", "restart"]:
		Input.action_release(action)
	Input.action_press("restart")
	await get_tree().physics_frame
	Input.action_release("restart")
	for i: int in 3:
		await get_tree().physics_frame


func _check(label: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("%s %s" % ["ok  " if ok else "FAIL", label])
