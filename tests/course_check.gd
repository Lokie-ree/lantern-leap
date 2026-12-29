extends Node2D
## A scripted runner takes every route through a course and times it. Run it after changing a course:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/course_check.tscn
## To time one route, add "-- lit", "-- forward", "-- jump", "-- dark" or "-- early" to the end.

const TILE: float = 16.0
const LEDGE: PackedScene = preload("res://scenes/courses/ledge.tscn")
## Take off this many tiles before each spot in a list of jumps.
const EARLY: float = 0.35
## Jumps for the dark line, in tiles: the 2-tile gap, the rock, the 5-tile gap, the second rock. Then it drops in the wide
## gap. It leaves early for the first one, or it lands too close to the rock to clear it.
const DARK: Array[float] = [10.5, 18.2, 26.0, 41.6]
## Steps after turning back in the hook before a try counts as stuck.
const GIVE_UP: int = 300
## What the light has to win back, detour included.
const WORTH_IT: float = 0.5
## Cues, as [tile, way, jump]: once you pass that tile, go that way (1 right, -1 left, 0 let go) and
## hold or let go of jump.
const OPENING: Array[Array] = [[9.8, 1, true], [13.0, 1, false]]
## Stay low to touch the lantern in front of the rock, then jump late, brush the rock and climb over it.
const OVER_ROCK: Array[Array] = [[18.8, 1, true], [23.0, 1, false]]
## Drop in the wide gap, turn back, climb onto the shelf and jump out.
const HOOK: Array[Array] = [[63.0, -1, false], [63.7, -1, true], [63.5, 1, false], [63.6, 1, true], [66.0, 1, false]]
const FIRST_GAP: Array[Array] = [[25.3, 1, true], [28.7, 1, false], [34.2, 1, true], [37.6, 1, false]]
## Over the second rock and the bridge, down onto the ledge, and one more gap.
const BRIDGE: Array[Array] = [[41.2, 1, true], [44.6, 1, false], [60.2, 1, true], [63.4, 1, false]]
## Where to jump that last gap after landing the long jump, in tiles.
const LAST_GAP: float = 60.8

var _course: Course
var _player: Player
var _bridge: LightBridge
var _failed: bool = false
## Every sound since the last restart, except footsteps.
var _heard: Array[String] = []


func _ready() -> void:
	# The scripted runner's times must never become your saved bests. Each route runs in its own file,
	# so several can go at once.
	Run.save_path = "user://course_check_%d.json" % OS.get_process_id()
	Run.read_save()
	_course = LEDGE.instantiate() as Course
	add_child(_course)
	_player = _course.get_node("Player") as Player
	_bridge = _course.get_node("Bridge") as LightBridge
	_player.placed.connect(func() -> void: _heard.clear())
	Sfx.played.connect(_on_sound)
	await _check_clock()
	var only: PackedStringArray = OS.get_cmdline_user_args()
	if only.is_empty() or "lit" in only:
		await _check_lit()
	if only.is_empty() or "forward" in only:
		await _check_forward()
	if only.is_empty() or "jump" in only:
		await _check_jump()
	if only.is_empty() or "dark" in only:
		var dark: float = await _best_dark()
		print("Dark, straight to the hook: %.2f s" % dark)
		_check("The dark line is 8 to 12 s", dark >= 8.0 and dark <= 12.0)
		_check("Without the light, the bridge stays open air", not _bridge.is_open)
		await _run(DARK, -1.0, 55.0)
		var caught: int = _notes().size()
		_check("A miss shrinks your light", caught > 0 and _player.light == maxi(caught - _course.miss_cost, 0))
		var lit: float = await _best_lit()
		print("Lit saves %.2f s, detour included" % (dark - lit))
		_check("Lighting the bridge wins back at least half a second", dark - lit >= WORTH_IT)
	if only.is_empty() or "early" in only:
		var early: float = await _best_hook([DARK[0], DARK[1], 38.6])
		print("Fall at the first gap, then the pit and the hook: %.2f s" % early)
		_check("Falling at the first gap still finishes", early < INF)
	if FileAccess.file_exists(Run.save_path):
		DirAccess.remove_absolute(Run.save_path)
	print("COURSE CHECK ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


func _on_sound(sound: String) -> void:
	if sound != "step":
		_heard.append(sound)


## The lantern notes you heard, in order, in half steps.
func _notes() -> Array[int]:
	var notes: Array[int] = []
	for sound: String in _heard:
		if sound.begins_with("lantern_"):
			notes.append(int(sound.trim_prefix("lantern_")))
	return notes


## Runs first, before any restart, because a freshly loaded course settles onto its floor.
func _check_clock() -> void:
	for i: int in 60:
		await get_tree().physics_frame
	_check("A fresh course waits for your first move", _course.steps == 0 and not _course.running)
	for action: String in ["jump", "move_left", "move_right"]:
		await _restart()
		Input.action_press(action)
		for i: int in 5:
			await get_tree().physics_frame
		_check("%s starts the clock" % action, _course.running)
	await _restart()


func _check_lit() -> void:
	var lit: float = await _best_lit()
	print("Lit, jumping late at the rock: %.2f s, notes %s" % [lit, _notes()])
	print("Heard: ", ", ".join(_heard))
	_check("Every note plays in order, with the final chord", _notes() == _course.data.notes and "whole_tune" in _heard)
	_check("The bridge's chord plays once", _heard.count("skip") == 1)
	_check("Stepping down off the bridge doesn't sound like a fall", not "drop" in _heard)
	_check("A clean lit run earns silver, because gold is for the long jump", _course.medal == CourseData.Medal.SILVER)
	await _restart()
	_check("A restart takes your light and the bridge away", _player.light == 0 and not _bridge.is_open)
	_check("A restart takes the medal away", _course.medal == CourseData.Medal.NONE)


## Someone who only runs forward, and jumps the rock wherever they happen to. Early jumps sail over the lantern,
## and late ones light it.
func _check_forward() -> void:
	var early: float = await _play(OPENING + _over_rock(17.6) + FIRST_GAP + BRIDGE)
	_check("The fast jump over the rock misses the lantern", early == INF and not _bridge.is_open)
	var worst: float = 0.0
	for spot: float in [18.8, 19.2, 19.6, 20.0, 20.4]:
		worst = maxf(worst, await _play(OPENING + _over_rock(spot) + FIRST_GAP + BRIDGE))
		_check("Jumping the rock from %.1f lights the bridge and earns silver" % spot, _bridge.is_open and _course.medal == CourseData.Medal.SILVER)
	print("Lit, jumping as late as you can: %.2f s" % worst)


func _over_rock(spot: float) -> Array[Array]:
	var way: Array[Array] = OVER_ROCK.duplicate(true)
	way[0][0] = spot
	return way


## The best time over a spread of jumps at the rock. Replays it, so the sounds are from that run.
func _best_lit() -> float:
	var best: float = INF
	var best_spot: float = OVER_ROCK[0][0]
	var ways: int = 0
	for late: int in 20:
		var spot: float = 17.6 + late * 0.15
		var time: float = await _play(OPENING + _over_rock(spot) + FIRST_GAP + BRIDGE, 660)
		if _bridge.is_open and time < INF:
			ways += 1
			if time < best and _notes().size() == 5:
				best = time
				best_spot = spot
	print("%d of 20 spots to jump the rock from light the bridge, best %.2f" % [ways, best_spot])
	return await _play(OPENING + _over_rock(best_spot) + FIRST_GAP + BRIDGE)


## The best dark time: clear every jump at full speed, drop, then try many timings on the hook.
func _best_dark() -> float:
	var way: Array[Array] = []
	for spot: float in DARK:
		way.append_array([[spot - EARLY, 1, true], [spot + 2.8, 1, false]])
	var best: float = await _best_hook(DARK)
	for turn: float in [62.6, 62.8, 63.0, 63.2]:
		for jump: float in [63.5, 63.7, 63.9]:
			for back: float in [62.7, 63.1, 63.4]:
				for out: float in [63.0, 63.3, 63.6, 64.0]:
					var hook: Array[Array] = HOOK.duplicate(true)
					hook[0][0] = turn
					hook[1][0] = jump
					hook[2][0] = back
					hook[3][0] = out
					best = minf(best, await _play(way + hook, 660, 9.0))
	return best


## The long jump without the light: hard, but there. Each try leaves one step later than the last.
func _check_jump() -> void:
	var landed: int = 0
	var best: float = INF
	for late: int in range(-8, 14):
		var jumps: Array[float] = DARK.duplicate()
		jumps.append(48.0 + late * 0.15)
		if await _run(jumps, -1.0, 58.0) == INF:
			continue
		landed += 1
		_check("Landing it plays its chord, with the bridge still open air", "skip" in _heard and not _bridge.is_open)
		jumps.append(LAST_GAP)
		best = minf(best, await _run(jumps, -1.0))
	print("The long jump lands from %d take-off steps, about %.2f s. Best run: %.2f s" % [landed, landed / 60.0, best])
	_check("The long jump can be landed, but only just", landed >= 2 and landed <= 5)
	_check("Landing it is the fastest line, and earns gold", best < 9.1 and _course.data.medal_for(best) == CourseData.Medal.GOLD)


## Follows a list of cues to the finish. Falling more than "low" tiles ends the try.
func _play(cues: Array[Array], limit: int = 1200, low: float = 2.5) -> float:
	await _restart()
	Input.action_press("move_right")
	var next: int = 0
	for step: int in limit:
		var x: float = _player.position.x / TILE
		if next < cues.size():
			var at: float = cues[next][0]
			# After a cue to go left, a tile further back means "once you've come back this far". A tile
			# further on means you're only braking, and stopping short of it counts too.
			var left: bool = next > 0 and cues[next - 1][1] < 0
			var back: bool = left and at < cues[next - 1][0]
			if (x <= at) if back else (x >= at or (left and _player.velocity.x <= 0.0)):
				var way: int = cues[next][1]
				Input.action_release("move_left")
				Input.action_release("move_right")
				if way != 0:
					Input.action_press("move_right" if way > 0 else "move_left")
				var held: bool = next > 0 and cues[next - 1][2]
				if not cues[next][2]:
					Input.action_release("jump")
				elif not held:
					Input.action_press("jump")
				next += 1
		await get_tree().physics_frame
		if _course.finished:
			return _course.seconds()
		if _player.position.y > low * TILE:
			return INF
	return INF


func _restart() -> void:
	for action: String in ["move_left", "move_right", "jump", "restart"]:
		Input.action_release(action)
	Input.action_press("restart")
	await get_tree().physics_frame
	Input.action_release("restart")
	for i: int in 3:
		await get_tree().physics_frame


## The same timings the piece check tries on the hook. Ends on the best one's light and bridge.
func _best_hook(jumps: Array[float]) -> float:
	var best: float = INF
	var ways: int = 0
	for turn: float in [62.5, 62.75, 63.0, 63.25, 63.5, 64.0, 64.5]:
		for wait: int in [0, 2, 4, 6, 8, 10, 12, 15]:
			for pause: int in [0, 3, 6]:
				var time: float = await _run(jumps, turn, 0.0, wait, pause)
				ways += 1 if time < INF else 0
				best = minf(best, time)
	print("%d ways out of the hook found" % ways)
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
			return INF if _player.position.y > TILE else 0.0
		if turned_at >= 0 and step - turned_at > GIVE_UP:
			return INF
		if _course.finished:
			return _course.seconds()
	return INF


func _check(label: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("%s %s" % ["ok  " if ok else "FAIL", label])
