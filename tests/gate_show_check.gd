extends "res://tests/course_check.gd"
## Finishes Ledge with a scripted runner and listens to the gate play the run back: the same notes, the same
## rhythm, the same holes. Run it after changing scripts/gate_show.gd:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/gate_show_check.tscn

## Jumps the rock late enough to touch the lantern in front of it, so all five light.
const ALL_FIVE: float = 19.2
## Falls at the first gap, then takes the hook. Two lanterns light and three don't.
const TWO: Array[float] = [10.5, 18.2, 38.6]
## How far off the rhythm may be, in seconds.
const OFF_BEAT: float = 0.035

## When each note played, in fixed steps since the last restart.
var _beats: Array[int] = []
var _step: int = 0
var _show: GateShow


func _ready() -> void:
	Run.save_path = "user://gate_show_check_%d.json" % OS.get_process_id()
	Run.read_save()
	_course = LEDGE.instantiate() as Course
	add_child(_course)
	_player = _course.get_node("Player") as Player
	_bridge = _course.get_node("Bridge") as LightBridge
	_show = _course.get_node("GateShow") as GateShow
	_player.placed.connect(_forget)
	Sfx.played.connect(_on_sound)

	await _watch("All five lit", await _play(OPENING + _over_rock(ALL_FIVE) + FIRST_GAP + BRIDGE), 5)
	await _watch("Two lit", await _run(TWO, 63.0, 0.0, 4, 6), 2)
	await _watch("In the dark", await _in_the_dark(), 2)
	Run.lights_out = false
	await _leave_early()

	DirAccess.remove_absolute(Run.save_path)
	print("GATE SHOW CHECK ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


func _physics_process(_delta: float) -> void:
	_step += 1


func _forget() -> void:
	_heard.clear()
	_beats.clear()
	_step = 0


func _on_sound(sound: String) -> void:
	super(sound)
	if sound.begins_with("lantern_"):
		_beats.append(_step)


func _in_the_dark() -> float:
	await _restart()
	Input.action_press("lights")
	await get_tree().physics_frame
	Input.action_release("lights")
	return await _run(TWO, 63.0, 0.0, 4, 6)


## Call it right as a run finishes.
func _watch(label: String, seconds: float, lit: int) -> void:
	var notes: Array[int] = _notes()
	var beats: Array[int] = _beats.duplicate()
	var falls: int = _heard.count("drop")
	var steps: int = _course.steps
	_check("%s: finished in %.2f s with %d notes" % [label, seconds, lit], seconds < INF and notes.size() == lit and _show.playing)
	_check("%s: the chord waits for the end of the show" % label, not "whole_tune" in _heard)
	_forget()
	while _show.playing and _step < 600:
		await get_tree().physics_frame
	print("%s: the show takes %.2f s" % [label, _step / 60.0])
	_check("%s: it plays the notes you lit, and no others" % label, _notes() == notes)
	_check("%s: and the falls" % label, _heard.count("drop") == falls)
	_check("%s: the deep chord only if every lantern is lit" % label, ("whole_tune" in _heard) == (lit == 5))
	var faster: float = seconds / _show.play_time
	var on_beat: bool = _beats.size() == beats.size()
	for i: int in range(1, mini(beats.size(), _beats.size())):
		on_beat = on_beat and absf((_beats[i] - _beats[0]) - (beats[i] - beats[0]) / faster) / 60.0 <= OFF_BEAT
	_check("%s: in your rhythm" % label, on_beat)
	_check("%s: every lantern is left as you left it" % label, _course._tune.filter(func(lantern: Lantern) -> bool: return lantern.lit).size() == lit)
	_check("%s: your time doesn't move" % label, _course.steps == steps and _course.finished)
	var end := _course.get_node("EndScreen") as EndScreen
	for i: int in end.wait_steps + 2:
		await get_tree().physics_frame
	_check("%s: then the end screen comes up" % label, end.visible)


## Restarting at any point has to put the whole stage back.
func _leave_early() -> void:
	var camera := _course.get_node("Camera") as FollowCamera
	for after: int in [1, 40, 70, 150, 190]:
		await _run(TWO, 63.0, 0.0, 4, 6)
		for i: int in after:
			await get_tree().physics_frame
		await _restart()
		var back: bool = camera.zoom == Vector2.ONE and camera.limit_enabled and not _show.visible and not _show.playing
		for lantern: Lantern in _course._tune:
			back = back and not lantern.lit and lantern.scale == Vector2.ONE
		for i: int in 260:
			await get_tree().physics_frame
		_check("Restarting %.2f s in puts everything back, and nothing comes after" % (after / 60.0), back and not (_course.get_node("EndScreen") as EndScreen).visible and not _course.finished)
