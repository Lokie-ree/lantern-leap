extends Node2D
## A scripted runner plays Low Roof: how forgiving each gap is for short, middling and full presses, then every
## route from start to finish. Run it after changing the player or Low Roof:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/roof_check.tscn
## To run one part, add "-- gaps", "-- top" or "-- falls" to the end.

const TILE: float = 16.0
const STEPS_PER_SECOND: float = 60.0
const ROOF: PackedScene = preload("res://scenes/courses/low_roof.tscn")
const FULL: int = 30
const HOLDS: Array[int] = [1, 4, 7, 10, 13, FULL]
## The gaps along the top: name, near edge, far edge, and how far down the far side is.
const GAPS: Array[Array] = [["Dip 1", 13, 16, 0], ["Dip 2", 21, 25, 0], ["The lip", 31, 36, 0], ["In the tunnel", 43, 47, 0], ["The half-press", 56, 62, 1], ["The last gap", 70, 75, 1]]
## A clean run: where to jump, in tiles, and how many steps to hold.
const TOP: Array[Array] = [[12.9, 4], [20.9, 4], [31.1, 10], [42.9, 4], [56.3, 10], [69.9, FULL]]
## Where to turn back in the hook, how many steps to wait before jumping, and how many to run on the shelf.
const HOOK: Array = [71.5, 9, 6]

var _course: Course
var _player: Player
var _failed: bool = false
var _heard: Array[String] = []


func _ready() -> void:
	Run.save_path = "user://roof_check_%d.json" % OS.get_process_id()
	Run.read_save()
	_course = ROOF.instantiate() as Course
	add_child(_course)
	_player = _course.get_node("Player") as Player
	_player.placed.connect(func() -> void: _heard.clear())
	Sfx.played.connect(func(sound: String) -> void: _heard.append(sound))
	var only: PackedStringArray = OS.get_cmdline_user_args()
	if only.is_empty() or "gaps" in only:
		await _check_gaps()
	if only.is_empty() or "top" in only:
		await _check_top()
	if only.is_empty() or "falls" in only:
		await _check_falls()
	if FileAccess.file_exists(Run.save_path):
		DirAccess.remove_absolute(Run.save_path)
	print("ROOF CHECK ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


func _check_gaps() -> void:
	for gap: Array in GAPS:
		var line: String = "%s:" % gap[0]
		var windows: Dictionary[int, float] = {}
		for hold: int in HOLDS:
			var clean: int = 0
			var spots: Array[int] = []
			for late: int in range(-16, 8):
				if await _clears(gap, late, hold):
					clean += 1
					spots.append(late)
			windows[hold] = clean / STEPS_PER_SECOND
			line += "  hold %d: %.2f s %s" % [hold, windows[hold], [spots.min(), spots.max()] if clean > 0 else []]
		print(line)
		var name_of: String = gap[0]
		if name_of in ["Dip 1", "Dip 2", "In the tunnel"]:
			_check("%s: a short hop beats a full press" % name_of, windows[4] >= 1.5 * windows[FULL])
		elif name_of == "The half-press":
			_check("The half-press: half a press beats a full one, and a tap falls short", windows[10] >= 1.5 * windows[FULL] and windows[1] == 0.0)


## One jump at full speed. "late" is how many steps after the last one on the floor. True if you land on the
## far side without losing speed.
func _clears(gap: Array, late: int, hold: int) -> bool:
	await _restart()
	var floor_y: float = 1.0 if gap[1] > 62 else 0.0
	_player.place(Vector2(gap[1] - 4.0, floor_y - 0.75) * TILE)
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
		if _player.position.y > (float(gap[3]) + 0.2) * TILE or _player.speed_share() < 0.9:
			return false
		if left == 0 and _player.is_on_floor() and _player.position.x / TILE + 0.375 > float(gap[2]):
			return true
		if left > 0 and _player.is_on_floor() and _player.position.x / TILE > float(gap[2]) + 0.5:
			return true
	return false


func _check_top() -> void:
	var clean: float = await _play(TOP)
	print("Clean along the top: %.2f s, notes %d, medal %s" % [clean, _player.light, CourseData.medal_name(_course.medal)])
	print("Heard: ", ", ".join(_heard.filter(func(sound: String) -> bool: return sound != "step")))
	_check("A clean run along the top finishes in 8 to 12 s", clean >= 8.0 and clean <= 12.0)
	_check("It lights every lantern", _course._gate_show.is_whole())
	var tune: Array = _heard.filter(func(sound: String) -> bool: return sound.begins_with("lantern_"))
	_check("Its own tune plays, in order", tune == _course.data.notes.map(func(note: int) -> String: return "lantern_%d" % note))
	_check("It earns gold", _course.medal == CourseData.Medal.GOLD)
	_check("The half-press plays its own chord, once", _heard.count("skip") == 1)
	_check("Nothing on it sounds like a fall", not "drop" in _heard)


func _check_falls() -> void:
	for count: int in [4, 3, 2]:
		var time: float = await _best_hook(TOP.slice(0, count))
		print("Fall at %s: %.2f s" % [GAPS[count][0], time])
		_check("It sounds like a fall, and the run still finishes", time < INF and "drop" in _heard)
		_check("The hook doesn't play the half-press's chord", not "skip" in _heard)
	await _jump_underneath()
	_check("Neither does a jump along the floor under it", not "skip" in _heard)
	print("Both dips dropped into, then a fall at the lip: %.2f s" % await _best_hook([[15.5, 12], [24.5, 12]] as Array[Array]))
	var mashed: float = await _play([] as Array[Array], true)
	print("Hold right and mash jump the whole way: %.2f s" % mashed)


## One full jump along the bottom route, right under the half-press.
func _jump_underneath() -> void:
	await _restart()
	_player.place(Vector2(56.0, 5.25) * TILE)
	Input.action_press("move_right")
	for step: int in 90:
		if _player.position.x >= 57.0 * TILE:
			Input.action_press("jump")
		await get_tree().physics_frame


## Tries a spread of timings on the hook, and ends on the best one.
func _best_hook(before: Array[Array]) -> float:
	var best: float = INF
	var way: Array = HOOK
	var ways: int = 0
	for turn: float in [71.0, 71.5, 72.0, 72.5, 73.0]:
		for wait: int in [6, 9, 12, 15]:
			for pause: int in [0, 6]:
				var time: float = await _play(before, false, [turn, wait, pause])
				ways += 1 if time < INF else 0
				if time < best:
					best = time
					way = [turn, wait, pause]
	print("%d of 40 ways out of the hook found, best %s" % [ways, way])
	return await _play(before, false, way)


## Plays a list of jumps to the finish. Drops into the hook, and jumps out of the low pit, by itself.
func _play(jumps: Array[Array], mash: bool = false, hook: Array = HOOK) -> float:
	await _restart()
	var next: int = 0
	var hold: int = 0
	var turned: int = -1
	var climbed: int = -1
	for step: int in 1500:
		var x: float = _player.position.x / TILE
		var feet: float = _player.position.y / TILE + 0.75
		var way: int = 1
		if next < jumps.size() and x >= jumps[next][0]:
			Input.action_release("jump")
			hold = jumps[next][1]
			next += 1
		# Out of the low pit.
		if feet > 8.9 and x > 53.0 and _player.is_on_floor() and hold == 0:
			hold = FULL
		if mash:
			hold = 2 if step % 34 < 30 else 0
		else:
			if turned < 0 and x >= hook[0] and x < 75.0 and feet > 4.5:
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
			if turned > 90 and climbed < 0 or climbed > 150:
				return INF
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
	return INF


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
