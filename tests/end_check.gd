extends Node
## Finishes Ledge a few times and checks the end screen: what it says, its one-second guard, and going
## again on a keyboard, a controller and a touch screen. Run it after changing the end screen or input:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/end_check.tscn
##
## Without --headless, add "-- C:/some/folder" to save a picture of each end screen there.

const TILE: float = 16.0
const LEDGE: PackedScene = preload("res://scenes/courses/ledge.tscn")

var _course: Course
var _player: Player
var _end: EndScreen
var _failed: bool = false


func _ready() -> void:
	Run.save_path = "user://end_check_%d.json" % OS.get_process_id()
	Run.read_save()
	_course = LEDGE.instantiate() as Course
	add_child(_course)
	_player = _course.get_node("Player") as Player
	_end = _course.get_node("EndScreen") as EndScreen
	await _wait(10)

	# These finishes press actions, not real keys, so only the events sent here count as input. They're
	# ones the game doesn't use, so they change nothing else.
	await _press(_key(KEY_T))
	await _finish(620)
	_check("A first finish says so", "Your first time" in _verdict())
	_check("It's run 1, on keyboard", _run_line() == "Run 1, Keyboard")
	_check("No medal, so its lantern stays unlit", (_split("Medal") as Label).text == "No medal yet" and (_split("Lantern") as MedalLantern).medal == CourseData.Medal.NONE)
	await _go_again("Enter", _key(KEY_ENTER))
	_check("The gate is dark again for the next run", not _course._gate._lantern.lit)
	await _press(_button(JOY_BUTTON_X))
	var drag := InputEventScreenDrag.new()
	drag.index = 9
	await _press([drag])
	await _finish(540)
	_check("A faster run is a new best", "New best" in _verdict() and "1.33 faster" in _verdict())
	_check("Run 2 lists its own inputs, not the last run's", _run_line() == "Run 2, Controller + touch")
	_check("The medal shows", (_split("Medal") as Label).text == "Best: silver" and (_split("Lantern") as MedalLantern).medal == CourseData.Medal.SILVER)
	_check("A course on its own has one split, and no overall medal", _end.get_node("%Splits").get_child_count() == 1 and not (_end.get_node("%OverallPair") as Control).visible)
	_check("Its time is amber, because it beat an earlier best", _amber("Time"))
	await _go_again("Space", _key(KEY_SPACE))
	await _finish(540)
	_check("The same time matches your best", "matched" in _verdict() and not _amber("Time"))
	await _go_again("Up", _key(KEY_UP))
	await _finish(555)
	_check("A slower run says how far off", "0.25 off your best" in _verdict())
	_check("The lantern keeps your best medal", (_split("Medal") as Label).text == "Best: silver")
	await _go_again("Controller A", _button(JOY_BUTTON_A))
	await _finish(520)
	await _flip("L", _key(KEY_L))
	await _flip("Controller Y", _button(JOY_BUTTON_Y))
	await _flip("A tap in the top left corner", _tap_at(Touch.lights_inset))
	_end._steps = 0  # that took more than the first second, so start it over
	_check("A course on its own never puts the lights out by itself", not Run.dark_shown and not Touch.calling)
	await _go_again("A tap on the right half", _tap(0.75))
	await _restart_early()

	DirAccess.remove_absolute(Run.save_path)
	print("END CHECK ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


## Starts near the finish with this much on the clock, and jumps across the line.
func _finish(clock: int) -> void:
	_player.place(Vector2(76.0 * TILE, _player.position.y))
	Input.action_press("move_right")
	await _wait(2)
	_course.steps = clock
	Input.action_press("jump")
	for i: int in 200:
		await _wait(1)
		if _course.finished:
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	_check("The gate lights first, and the results wait", _course._gate._lantern.lit and not _end.visible)
	while _course._gate_show.playing:
		await _wait(1)
	await _wait(_end.wait_steps + 1)
	_check("The end screen shows, and the clock on top hides", _all_shown(true) and not _course.get_node("Hud").visible)
	await _take_picture(clock)


## Restarting before the results are up must not let them come up over the new run.
func _restart_early() -> void:
	_player.place(Vector2(78.0 * TILE, _player.position.y))
	for i: int in 200:
		Input.action_press("move_right")
		await _wait(1)
		if _course.finished:
			break
	Input.action_release("move_right")
	_check("It finished, to restart early", _course.finished)
	_course._restart()
	await _wait(_end.wait_steps * 2)
	_check("Restarting early keeps the results away", _all_shown(false) and not _course.finished)


## The dark switch shows the other cave, and comes back.
func _flip(label: String, events: Array[InputEvent]) -> void:
	var total: String = (_end.get_node("%Total") as Label).text
	await _press(events)
	_check("%s shows the dark, where there's no time yet" % label, Run.lights_out and (_end.get_node("%Total") as Label).text == "" and _all_shown(true))
	await _press(events)
	_check("%s again brings this run back" % label, not Run.lights_out and total != "" and (_end.get_node("%Total") as Label).text == total and (_split("Time") as Label).text == total)


## The same press twice: inside the first second it does nothing, and after it a new run is ready.
func _go_again(label: String, events: Array[InputEvent]) -> void:
	await _press(events)
	_check("%s in the first second does nothing" % label, _end.visible and _course.finished)
	await _wait(_end.guard_steps)
	await _press(events)
	_check("%s goes again, without jumping or starting the clock" % label, _all_shown(false) and _course.steps == 0 and not _course.running and _player.is_on_floor())


func _press(events: Array[InputEvent]) -> void:
	for event: InputEvent in events:
		Input.parse_input_event(event)
		await _wait(8)


func _key(code: Key) -> Array[InputEvent]:
	var events: Array[InputEvent] = []
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		events.append(event)
	return events


func _button(index: JoyButton) -> Array[InputEvent]:
	var events: Array[InputEvent] = []
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = index
		event.pressed = down
		events.append(event)
	return events


## "across" is how far over the screen the finger lands, from 0 to 1.
func _tap(across: float) -> Array[InputEvent]:
	return _tap_at(get_viewport().get_visible_rect().size * Vector2(across, 0.6))


## A finger down and up again, at this spot on the game's own screen.
func _tap_at(spot: Vector2) -> Array[InputEvent]:
	var events: Array[InputEvent] = []
	# Real taps arrive in the window's pixels.
	var at: Vector2 = get_viewport().get_screen_transform() * spot
	for down: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = down
		events.append(event)
	return events


func _take_picture(clock: int) -> void:
	var folder: PackedStringArray = OS.get_cmdline_user_args()
	if folder.is_empty():
		return
	await _wait(_end.guard_steps + 2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/end_%d.png" % [folder[0], clock])
	_end._steps = 0


func _wait(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _verdict() -> String:
	return (_end.get_node("%Verdict") as Label).text


## The backdrop, the cave and the words are three sheets, and they have to come and go together.
func _all_shown(shown: bool) -> bool:
	return _end.visible == shown and (_end.get_node("Back") as CanvasLayer).visible == shown and (_end.get_node("Cave") as CanvasLayer).visible == shown


func _run_line() -> String:
	return "%s, %s" % [(_end.get_node("%RunLine") as Label).text, (_end.get_node("%InputLine") as Label).text]


func _amber(part: String) -> bool:
	return _split(part).get_theme_color("font_color") == _end.new_best_color


## A part of the first course's column.
func _split(part: String) -> Control:
	return _end.get_node("%Splits").get_child(0).get_node(part) as Control


func _check(label: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("%s %s" % ["ok  " if ok else "FAIL", label])
