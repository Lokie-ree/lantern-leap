extends "res://tests/gate_show_check.gd"
## Runs every course in the light, then in the dark, and checks that the best lit run goes ahead as a guide: the same path, step
## for step, and only when it should. Run it after changing scripts/guide.gd, scripts/run_path.gd or scripts/run.gd:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/guide_check.tscn
## To run one course, add "-- ledge", "-- roof", "-- bridge" or "-- fork" to the end.

const LEDGE: CourseData = preload("res://courses/ledge.tres")

var _guide: Guide
var _player: Player
var _spots := PackedVector2Array()
## The furthest the guide ever was from the spot it should be on, in pixels.
var _off: float = 0.0
var _watching: bool = false
var _writing: bool = false


func _ready() -> void:
	process_physics_priority = 20  # after the course has moved the guide
	Run.save_path = "user://guide_check_%d.json" % OS.get_process_id()
	Run.read_save()
	var only: PackedStringArray = OS.get_cmdline_user_args()
	if only.is_empty() or "ledge" in only:
		await _check_ledge()
	if only.is_empty() or "roof" in only:
		_open(RoofRunner.new(), RoofRunner.SCENE)
		await _check_led(["clean", "fall"])
	if only.is_empty() or "bridge" in only:
		_open(BridgeRunner.new(), BridgeRunner.SCENE)
		await _check_led(["clean", "fall"])
	if only.is_empty() or "fork" in only:
		_open(ForkRunner.new(), ForkRunner.SCENE)
		await _check_led(["best", "all_four", "bottom"])
	if FileAccess.file_exists(Run.save_path):
		DirAccess.remove_absolute(Run.save_path)
	print("GUIDE CHECK ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


func _open(runner: Node, scene: String) -> void:
	Run.lights_out = false
	super(runner, scene)
	_guide = _course.get_node("Guide") as Guide
	_player = _course.get_node("Player") as Player


## Takes each route in the light and then in the dark, from the slowest to the fastest, so every one gets to lead.
func _check_led(ways: Array[String]) -> void:
	ways.reverse()
	for way: String in ways:
		_spots.clear()
		_off = 0.0
		_writing = true
		var lit: float = await _runner.call(way)
		_writing = false
		var course: CourseData = _course.data
		_check("%s, %s: the run in the light is the one to follow" % [course.title, way], lit < INF and Run.path(course) != null and Run.path(course).size() == _spots.size())
		await _turn_lights()
		_watching = true
		var dark: float = await _runner.call(way)
		_watching = false
		_check("%s, %s: it leads the way in the dark, exactly on your path (%.3f)" % [course.title, way, _off], _guide.leads() and _off < 0.1)
		_check("%s, %s: your run is the same with it, %.2f s" % [course.title, way, dark], is_equal_approx(lit, dark))
		await _turn_lights()
	await _close()


func _check_ledge() -> void:
	_open(LedgeRunner.new(), LedgeRunner.SCENE)
	var dark := _course.get_node("Dark") as Dark

	await _turn_lights()
	_check("No run in the light yet, so nobody guides you and your light is what it always was", dark.on and not _guide.visible and not dark.guided)
	var alone: float = await _runner.call("fall")
	_check("A run in the dark isn't one to follow", Run.path(LEDGE) == null)
	await _turn_lights()

	# A best from before paths were saved: a time that can't be beaten, and no path.
	Run.finish_course(LEDGE, false, 300)
	_writing = true
	var slow: float = await _runner.call("fall")
	_writing = false
	_check("The first run in the light is kept, even with a faster time saved from before", Run.path(LEDGE) != null and Run.best(LEDGE, false) == 300)
	_check("It has one spot for every step of the clock", Run.path(LEDGE).size() == roundi(slow * 60.0) and _spots.size() == Run.path(LEDGE).size())
	Run.read_save()
	_check("It comes back from the file", Run.path(LEDGE) != null and Run.path(LEDGE).size() == _spots.size())
	await _runner.call("_restart")
	_check("It stays out of the light", not _guide.visible and not dark.on)

	await _turn_lights()
	_check("In the dark it waits at the start line, and your own light gets smaller", _guide.visible and dark.guided and _shadow_at().distance_to(_player.position) < 1.0)
	_watching = true
	var led: float = await _runner.call("fall")
	_watching = false
	_check("It's never more than a sixteenth of a pixel off your path (%.3f)" % _off, _off < 0.1)
	_check("It changes nothing about your run: %.2f s with it, %.2f s without" % [led, alone], is_equal_approx(led, alone))
	for i: int in 30:
		await get_tree().physics_frame
	_check("Once you finish, it's gone", not _guide.visible)

	await _turn_lights()
	var fast: float = await _runner.call("all_five")
	_check("A faster run in the light takes over", Run.path(LEDGE).size() == roundi(fast * 60.0) and fast < slow)
	await _runner.call("fall")
	_check("A slower one doesn't", Run.path(LEDGE).size() == roundi(fast * 60.0))
	await _turn_lights()
	await _runner.call("fall")
	_check("And it's there in the dark, at the gate before a slower you", _shadow_at().is_equal_approx(Run.path(LEDGE).spot(99999)))

	var newer := LEDGE.duplicate() as CourseData
	newer.version += 1
	_check("A changed course forgets the path", Run.path(newer) == null)
	for damage: Variant in [null, 5, "", "nope!", "AAAA", "AAAAAAU=", "////////"] as Array[Variant]:
		_check("Damaged path, no guide: %s" % damage, RunPath.unpack(damage) == null)

	await _close()


func _physics_process(delta: float) -> void:
	super(delta)
	if not is_instance_valid(_course) or not _course.running and not _course.finished:
		return
	if _writing and _spots.size() < _course.steps:
		_spots.append(_player.position)
	if _watching and _course.running:
		_off = maxf(_off, _shadow_at().distance_to(_spots[mini(_course.steps, _spots.size()) - 1]))


## A few steps more, so everything has seen the switch.
func _turn_lights() -> void:
	await super()
	for i: int in 3:
		await get_tree().physics_frame


func _shadow_at() -> Vector2:
	return (_guide.get_node("Shadow") as Node2D).position
