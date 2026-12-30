extends Node2D
## A scripted runner takes the rough Fork's routes from start to finish, times them, and checks the route
## label on the end screen. Run it after changing the player or the Fork:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/fork_check.tscn
## To run one part, add "-- top", "-- light", "-- safe", "-- falls", "-- crumble", "-- bottom" or "-- roof" to the end.

const TILE: float = 16.0
const FORK: PackedScene = preload("res://scenes/courses/fork.tscn")
const FULL: int = 30
## What to do and where, in order: jump at a tile and hold for some steps, or push left from a tile for some
## steps, or let go ("wait") from a tile for some steps. The runner holds right the rest of the time.
const GAP_1: Array = [["jump", 14.55, 9]]
const PIT: Array = [["jump", 24.45, 10]]
## The second gap, then the hop over the hole in the crumbling bridge.
const GAP_2_ONLY: Array = [["jump", 32.55, FULL]]
const GAP_2: Array = GAP_2_ONLY + [["jump", 42.5, 6]]
const ROCKS: Array = [["jump", 59.4, FULL]]
const LAST_ROCK: Array = [["jump", 73.4, FULL]]
## The top route up to the big gap, with no lanterns.
const TOP: Array = GAP_1 + PIT + GAP_2 + ROCKS + LAST_ROCK
## Where to turn back in the hook, how many steps to wait before jumping, and how many to run on the shelf.
const HOOK: Array = [103.0, 11, 6]
## The same stretches, reaching for the lantern in each one.
const GAP_1_LANTERN: Array = [["jump", 12.84, 24]]
const LOW_ROCK_LANTERN: Array = [["jump", 52.76, 24]]
## The middle's gap, with a press short enough to slip under the low ceiling.
const DIP: Array = [["jump", 63.6, 10]]
## Where to jump on the bottom tier: up to the shelf, then up to the way out.
const CLIMBS: Array = [99.4, 70.6]

var _course: Course
var _player: Player
var _bridge: LightBridge
var _last_bridge: LightBridge
var _failed: bool = false
var _pit_lantern: Array = []
var _rocks_lantern: Array = []
var _heard: Array[String] = []


func _ready() -> void:
	Run.save_path = "user://fork_check_%d.json" % OS.get_process_id()
	Run.read_save()
	_load_fork()
	Sfx.played.connect(func(sound: String) -> void: _heard.append(sound))
	await _checks(OS.get_cmdline_user_args())
	if FileAccess.file_exists(Run.save_path):
		DirAccess.remove_absolute(Run.save_path)
	print("FORK CHECK ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


func _load_fork() -> void:
	_course = FORK.instantiate() as Course
	add_child(_course)
	_player = _course.get_node("Player") as Player
	_bridge = _course.get_node("Bridge") as LightBridge
	_last_bridge = _course.get_node("LastBridge") as LightBridge
	_player.placed.connect(func() -> void: _heard.clear())


func _checks(only: PackedStringArray) -> void:
	if only.is_empty() or "top" in only:
		await _check_top()
	if only.is_empty() or "light" in only:
		await _check_light()
	if only.is_empty() or "safe" in only:
		await _check_safe()
	if only.is_empty() or "falls" in only:
		await _check_falls()
	if only.is_empty() or "crumble" in only:
		await _check_crumble()
	if only.is_empty() or "bottom" in only:
		await _check_bottom()
	if only.is_empty() or "roof" in only:
		await _check_roof()


## The long jump with no light, then the hook.
func _check_top() -> void:
	var jumps: Array[float] = await _long_jumps(TOP)
	print("The long jump lands from %d take-off steps" % jumps.size())
	_check("The long jump can be landed, but only just", jumps.size() >= 2 and jumps.size() <= 5)
	var time: float = await _best_hook(TOP + [["jump", jumps[0], FULL]])
	print("No lanterns, long jump, hook: %.2f s" % time)
	_check("The last bridge stays dark without light", not _last_bridge.is_open)
	_check("The hook and the drop to the finish still read as fast", _label() == "fast" and not "drop" in _heard)


## True if you heard the Fork's notes in order, without the one you skipped (counted from 1, 0 for none).
func _tune_plays(skipped: int = 0) -> bool:
	var written: Array = _course.data.notes.map(func(note: int) -> String: return "lantern_%d" % note)
	if skipped > 0:
		written.remove_at(skipped - 1)
	return _heard.filter(func(sound: String) -> bool: return sound.begins_with("lantern_")) == written


## Every set of three lanterns, then the long jump and the last bridge, each in one continuous run.
func _check_light() -> void:
	var best: float = INF
	for skipped: int in [1, 2, 3, 4]:
		await _find_ways(GAP_1 if skipped == 1 else GAP_1_LANTERN)
		var run: Array = _lantern_run([skipped])
		var jumps: Array[float] = await _long_jumps(run)
		var time: float = await _play(run + [["jump", jumps[0] if not jumps.is_empty() else 79.4, FULL]])
		best = minf(best, time)
		print("Three lanterns, skipping lantern %d, long jump, last bridge: %.2f s from %d take-off steps" % [skipped, time, jumps.size()])
		_check("Three lanterns leave the big bridge dark and light the last one", _player.light == 3 and not _bridge.is_open and _last_bridge.is_open and _label() == "fast")
		_check("The pocket doesn't spoil the long jump", jumps.size() >= 2 and jumps.size() <= 5)
		_check("The tune has a hole where that lantern was", _tune_plays(skipped))
	print("The best line: %.2f s" % best)
	await _play(_lantern_run([2]))
	_check("Three lanterns and no jump drops you to the middle", _course.route() == Course.Route.TRIED_THE_TOP)


## All four lanterns: across the big bridge, which spends them, or over it, which doesn't.
func _check_safe() -> void:
	await _find_ways(GAP_1_LANTERN)
	var run: Array = _lantern_run([])
	var time: float = await _best_hook(run)
	print("All four lanterns, across the big bridge, hook: %.2f s" % time)
	_check("Crossing the big bridge spends your light, and the last one goes dark", _bridge.spent and _player.light == 0 and not _last_bridge.is_open)
	_check("You can hear it go", "spent" in _heard)
	_check("Its own tune plays, in order", _tune_plays())
	_check("The safe line reads as fast", _label() == "fast")
	var kept: Array[float] = []
	for late: int in 20:
		var over: float = await _play(run + [["jump", 79.4 + late * 0.15, FULL]])
		if not _bridge.spent and _player.light == 4 and _last_bridge.is_open and over < INF:
			kept.append(over)
	print("All four lanterns, jumping over the big bridge: light kept from %d take-off steps, %.2f s" % [kept.size(), kept.min() if not kept.is_empty() else INF])
	_check("Jumping over the lit bridge keeps your light", kept.size() >= 2)
	await _restart()
	_check("A restart takes the light, both bridges and the route away", _player.light == 0 and not _bridge.is_open
			and not _bridge.spent and not _last_bridge.is_open and _course.route() == Course.Route.FAST)
	await _play(run)
	_course.queue_free()
	await get_tree().physics_frame
	_load_fork()
	await get_tree().physics_frame
	_check("Coming into the Fork fresh starts with no light and dark bridges", _player.light == 0 and not _bridge.is_open and not _last_bridge.is_open)


## Nothing gets you over the last gap without light: every take-off spot with short, middling and full presses.
func _check_roof() -> void:
	var over: int = 0
	for hold: int in [1, 3, 5, 8, 12, 20, FULL]:
		for spot: int in 30:
			await _restart()
			_player.place(Vector2(90.0, 0.2) * TILE)
			Input.action_press("move_right")
			var left: int = -1
			for step: int in 160:
				if left < 0 and _player.position.x >= (97.0 + spot * 0.15) * TILE:
					Input.action_press("jump")
					left = hold
				elif left > 0:
					left -= 1
				elif left == 0:
					Input.action_release("jump")
				await get_tree().physics_frame
				if _player.position.y > 2.0 * TILE or _player.position.x > 105.5 * TILE:
					break
			over += 1 if _player.position.x > 105.5 * TILE and _player.position.y < 2.0 * TILE else 0
	_check("The last gap can't be jumped without light (%d of 210 tries)" % over, over == 0)


## The take-off spots that land the long jump after this run-up.
func _long_jumps(before: Array) -> Array[float]:
	var landed: Array[float] = []
	for late: int in 14:
		var from: float = 79.4 + late * 0.15
		if await _play(before + [["jump", from, FULL]], false, 92.0) < INF:
			landed.append(from)
	return landed


## Tries a spread of timings on the hook, and ends on the best one.
func _best_hook(before: Array) -> float:
	var best: float = INF
	var way: Array = []
	var ways: int = 0
	for turn: float in [102.0, 103.0, 104.0]:
		for wait: int in [6, 10, 14, 16, 18, 20]:
			for pause: int in [0, 4, 8]:
				var time: float = await _play(before, false, INF, [turn, wait, pause])
				ways += 1 if time < INF else 0
				if time < best:
					best = time
					way = [turn, wait, pause]
	print("%d of 54 ways out of the hook found, best %s" % [ways, way])
	return await _play(before, false, INF, way)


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
	var last: float = await _play(TOP)
	print("Fall at the big gap: %.2f s" % last)
	_check("Falling at the big gap reads as tried the top", _label() == "tried the top")
	var dipped: float = await _play([])
	print("Fall at the first gap, then to the bottom: %.2f s" % dipped)
	_check("Falling twice before the tunnel reads as safe", _label() == "safe")
	var tried: float = await _play(GAP_1 + PIT)
	print("Fall at the second gap, then to the bottom: %.2f s" % tried)
	_check("The bottom after trying the top still reads as tried the top", _label() == "tried the top")
	# The Brief's target is 8 s over the 13.70 s top route, give or take 1 s.
	_check("The bottom takes about as long as the Brief wants", absf(dipped - 21.7) <= 1.0)
	var mashed: float = await _play([], true)
	print("Hold right and mash jump the whole way: %.2f s, %s" % [mashed, _label()])
	_check("Every fall still finishes", maxf(maxf(first, second), maxf(last, maxf(dipped, mashed))) < INF)


## The crumbling bridge: how long you can let go on it, and what stopping costs.
func _check_crumble() -> void:
	var tiles := _course.get_node("Crumble") as Crumble
	var whole: int = tiles.get_used_cells().size()
	var longest: int = 0
	for steps: int in range(1, 41):
		if await _play(GAP_1 + PIT + GAP_2 + [["wait", 50.5, steps]], false, 58.0) == INF:
			break
		longest = steps
	print("Longest you can let go on the crumbling bridge and stay up: %.2f s" % (longest / 60.0))
	_check("A short slip is forgiven, stopping isn't", longest >= 3 and longest < 40)
	for hold: int in [3, 6, FULL]:
		var spots: int = 0
		for late: int in 40:
			if await _play(GAP_1 + PIT + GAP_2_ONLY + [["jump", 39.0 + late * 0.15, hold]], false, 56.0) < INF:
				spots += 1
		print("Hop the hole, holding for %.2f s: a window of %.2f s" % [hold / 60.0, spots / 60.0])
		_check("The hop is fair", spots >= 8)
	_check("Running straight on drops you", await _play(GAP_1 + PIT + GAP_2_ONLY, false, 56.0) == INF)
	var stopped: float = await _play(GAP_1 + PIT + GAP_2 + [["wait", 50.5, 40]] + DIP)
	print("Stop on the crumbling bridge: %.2f s" % stopped)
	_check("Stopping drops you to the middle and you still finish", stopped < INF and _label() == "tried the top" and "drop" in _heard)
	_check("Some of the floor is gone", tiles.get_used_cells().size() < whole)
	await _restart()
	_check("A restart puts the whole floor back", tiles.get_used_cells().size() == whole)


## How forgiving the middle's gap and the bottom's two climbs are.
func _check_bottom() -> void:
	for hold: int in [3, 6, 10, FULL]:
		var spots: int = 0
		for late: int in 30:
			await _play([["jump", 60.6 + late * 0.15, hold]], false, 75.0)
			spots += 1 if _player.position.y < 7.0 * TILE else 0
		print("Jump the middle's gap, holding for %.2f s: a window of %.2f s" % [hold / 60.0, spots / 60.0])
		_check("The middle's gap is forgiving", spots >= 10)
	var best: float = INF
	var ways: Array[int] = [0, 0]
	# From the near edge of each hole to standing against the wall behind it.
	for spot: int in 7:
		var up: float = await _play([], false, INF, HOOK, [98.4 + spot * 0.2, CLIMBS[1]])
		var out: float = await _play([], false, INF, HOOK, [CLIMBS[0], 71.6 - spot * 0.2])
		best = minf(best, minf(up, out))
		print("  up from %.1f: %.2f   out from %.1f: %.2f" % [98.4 + spot * 0.2, up, 71.6 - spot * 0.2, out])
		ways[0] += 1 if up < INF else 0
		ways[1] += 1 if out < INF else 0
	print("Climbs that work: %d of 7 spots up to the shelf, %d of 7 to the way out. Best %.2f s" % [ways[0], ways[1], best])
	# The runner always retries from the same spot, so one bad spot can trap it. A person would move.
	_check("Both climbs work from nearly anywhere in the hole", mini(ways[0], ways[1]) >= 6)


## Plays a list of moves to the finish, or only as far as "until" on the top. Gives the time, or INF if the
## runner never got there.
func _play(moves: Array, mash: bool = false, until: float = INF, hook: Array = HOOK, climbs: Array = CLIMBS) -> float:
	await _restart()
	var next: int = 0
	var hold: int = 0
	var left: int = 0
	var still: int = 0
	var back: bool = false
	var turned: int = -1
	var climbed: int = -1
	var climbing: int = 0
	for step: int in 1500:
		var x: float = _player.position.x / TILE
		var feet: float = _player.position.y / TILE + 0.75
		if left == 0 and still == 0 and next < moves.size() and x >= moves[next][1]:
			if moves[next][0] == "jump":
				Input.action_release("jump")
				hold = moves[next][2]
			elif moves[next][0] == "wait":
				still = moves[next][2]
			else:
				left = moves[next][2]
			next += 1
		# Turning around on the middle's way back.
		if feet > 8.9 and feet < 9.1 and x > 84.0 and x < 96.0:
			back = true
		elif feet > 12.9:
			back = false
		if mash:
			hold = 2 if step % 34 < 30 else 0
		var way: int = -1 if back or left > 0 else 1
		left = maxi(left - 1, 0)
		# The bottom tier: run right, jump and turn onto the shelf, run back left, jump and turn onto the way out.
		if not mash and feet > 13.1:
			if _player.is_on_floor() and feet > 18.9 and x >= climbs[0]:
				hold = FULL
				climbing = 1
			elif _player.is_on_floor() and feet < 16.1 and x <= climbs[1]:
				hold = FULL
				climbing = 2
			elif _player.is_on_floor() and hold == 0:
				# Missed a climb: line up and try again.
				climbing = 0 if feet > 18.9 else 1
			way = -1 if climbing == 1 else 1
		if not mash:
			if turned < 0 and x >= hook[0] and x < 105.0 and feet > 4.5 and feet < 6.2:
				turned = 0
			if turned >= 0 and climbed < 0:
				way = -1
				if turned == hook[1]:
					hold = FULL
				turned += 1
				if turned > hook[1] + 5 and _player.is_on_floor() and feet < 3.1:
					climbed = 0
					hold = 0
			if climbed >= 0:
				way = 1
				if climbed == hook[2] + 1:
					hold = FULL
				climbed += 1
			if turned > 90 and climbed < 0 or climbed > 200:
				return INF
		Input.action_release("move_right" if way < 0 else "move_left")
		if still > 0:
			still -= 1
			Input.action_release("move_right")
		else:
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
	return line.text.to_lower() if (_course.get_node("EndScreen/%RoutePair") as Control).visible else ""


func _check(label: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("%s %s" % ["ok  " if ok else "FAIL", label])
