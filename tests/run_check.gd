extends Node
## Plays whole runs, title to end screen, and checks the splits, the fade between courses, ahead or behind,
## and restarting. Each course is only run for its last few tiles, with the clock set by hand. Run it after
## changing the run, the fade or a course's finish:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/run_check.tscn
##
## Without --headless, add "-- C:/some/folder" to save pictures there.

const TILE: float = 16.0

var _failed: bool = false


func _ready() -> void:
	Run.save_path = "user://run_check_%d.json" % OS.get_process_id()
	Run.read_save()
	# Step out of the way, so the game can swap scenes without throwing this away.
	await get_tree().process_frame
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/title.tscn")
	await _wait(10)
	await _press("confirm")
	await _wait(60)
	_check("The title opens the first course, on a whole run", _course().data == Run.COURSES[0] and Run.joined)

	await _first_run()
	await _second_run()
	await _restarts()
	await _dark_runs()

	if FileAccess.file_exists(Run.save_path):
		DirAccess.remove_absolute(Run.save_path)
	print("RUN CHECK ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


func _first_run() -> void:
	for i: int in 3:
		await _finish(540 + 60 * i)
		await _wait(60)
		_check("First run: the fade shows only the time so far", _shown("Total") == "%.2f so far" % [[9.0, 19.0, 30.0][i]] and _shown("Gap") == "")
		await _take_picture("fade_first_%d" % i)
		await _cross(i + 1)
	_check("The clock on top shows the run too", "run 30." in (_course().get_node("Hud/Time") as Label).text)
	await _finish(840)
	var end := _course().get_node("EndScreen") as EndScreen
	await _wait(end.wait_steps + 1)
	_check("The last course ends the run, with no fade", end.visible and not Fade.busy)
	_check("The total is the sum of the splits", (end.get_node("%Total") as Label).text == "44.00")
	_check("Four splits, in order", _columns(end) == ["Ledge 9.00", "Low Roof 10.00", "Bridge 11.00", "The Fork 14.00"])
	_check("The overall medal is the lowest of the four", _overall(end) == "Silver")
	_check("It's one run, not four", Run.count == 1)
	_check("It's saved as your best", Run.best_after(4, false) == 2640)
	await _take_picture("end_first")
	await _lights_go_out(end)
	await _press("confirm")
	await _wait(5)
	_check("The glow stays behind on the end screen", not Touch.calling)
	_check("Go again skips the title and starts a new run", _course().data == Run.COURSES[0] and Run.splits.is_empty() and _course().steps == 0 and not _course().running)


func _second_run() -> void:
	await _finish(516)
	await _wait(60)
	_check("0.40 faster on Ledge is 0.40 ahead, and a new best there", _shown("Gap") == "0.40 ahead" and _shown("CourseBest") == "New best on Ledge")
	await _take_picture("fade_ahead")
	await _cross(1)
	await _finish(624)
	await _wait(60)
	_check("Losing exactly that much makes you level", _shown("Gap") == "Level with your best")
	await _take_picture("fade_level")
	await _cross(2)
	await _finish(690)
	await _wait(60)
	_check("Then behind, with no course best", _shown("Gap") == "0.50 behind" and _shown("CourseBest") == "")
	await _take_picture("fade_behind")
	await _cross(3)
	await _finish(780)
	var end := _course().get_node("EndScreen") as EndScreen
	_check("A fast Fork wins it back", "New best   0.50 faster" == (end.get_node("%Verdict") as Label).text)
	_check("Only the courses that beat a best are amber", Run.beaten == ([true, false, false, true] as Array[bool]))
	await _wait(end.guard_steps + 5)
	_check("The dark only shows itself once, but the switch still glows", (end.get_node("%Total") as Label).text != "" and not end._revealing and Touch.calling)
	await _take_picture("end_best")
	await _press("confirm")
	await _wait(5)


func _restarts() -> void:
	var started: int = Run.count
	await _finish(540, false)
	await _press("restart")
	await _wait(5)
	_check("Restarting as the gate lights takes you back to the start", _at_the_start())
	await _wait(300)
	_check("And the fade never comes", _at_the_start())
	await _finish(540, false)
	await _wait(100)
	await _press("restart")
	await _wait(5)
	_check("Restarting while the gate plays your run back takes you back to the start", _at_the_start())
	await _wait(300)
	_check("And no fade follows that either", _at_the_start())
	await _finish(540)
	await _wait(5)
	await _press("restart")
	await _wait(5)
	_check("Restarting as the screen goes dark takes you back to the start", _at_the_start())
	await _wait(150)
	_check("And no late swap follows", _at_the_start())
	await _finish(540)
	await _wait(60)
	await _press("restart")
	await _wait(5)
	_check("Restarting while it's dark does too", _at_the_start())
	await _finish(540)
	await _cross(1)
	Input.action_press("move_right")
	await _wait(20)
	Input.action_release("move_right")
	_check("The second course doesn't count as another run", Run.count == started + 5 and _course().running)
	await _press("restart")
	await _wait(5)
	_check("Restarting on a later course restarts the whole run", _at_the_start())


func _dark_runs() -> void:
	await _press("lights")
	await _finish(540)
	await _wait(60)
	_check("A dark run isn't compared with a lit one", _shown("Gap") == "")
	await _cross(1)
	_check("The dark stays on for the next course", (_course().get_node("Dark") as Dark).on)
	await _press("lights")
	await _finish(600)
	_check("Switching it between courses spoils the run", not Run.counts)
	await _cross(2)
	await _finish(660)
	await _cross(3)
	await _finish(840)
	var end := _course().get_node("EndScreen") as EndScreen
	_check("The end screen says so, and nothing's saved", "doesn't count" in (end.get_node("%Verdict") as Label).text and Run.best_after(4, true) == -1)
	_check("Each course's time still counts on its own, so the overall medal shows", _overall(end) == "Silver")


## Four medals in the light, for the first time ever, so the dark shows itself.
func _lights_go_out(end: EndScreen) -> void:
	var cues: Array[int] = end._cues.keys()
	_check("The switch doesn't glow before you've seen the dark", not Touch.calling and not Run.dark_shown)
	await _until(end, cues[2] + 1)
	await _press("confirm")
	_check("A press doesn't skip it", end.visible and _course().finished and end._revealing)
	await _take_picture("end_going_out")
	await _until(end, cues[5] + 1)
	_check("Then it's all dark, with four unlit lanterns and no times", (end.get_node("%Total") as Label).text == "" and _columns(end) == ["Ledge ", "Low Roof ", "Bridge ", "The Fork "])
	_check("It's not remembered until you've seen them all", not Run.dark_shown)
	await _until(end, cues.back() + 60)
	_check("The switch glows, and it's remembered", Touch.calling and Run.dark_shown)
	await _take_picture("end_dark")
	await _wait(300)
	_check("The dark waits for you", end._waiting and (end.get_node("%Total") as Label).text == "")
	await _press("jump")
	_check("A press lights the lanterns and brings your run back, without going again", (end.get_node("%Total") as Label).text == "44.00" and end.visible and not Run.lights_out)
	await _wait(end.guard_steps)
	_check("They're all burning again", end.get_node("%Splits").get_children().all(func(split: Node) -> bool: return (split.get_node("Lantern") as MedalLantern).burn == 1.0))


func _until(end: EndScreen, step: int) -> void:
	while end._steps < step:
		await _wait(1)


## Starts near the finish with this much on the clock, and runs across the line. The clock ends on "steps".
func _finish(steps: int, wait_for_show: bool = true) -> void:
	var course: Course = _course()
	var player := course.get_node("Player") as Player
	player.place(Vector2((course.finish - 2.5) * TILE, course.finish_floor * TILE - 12.0))
	await _wait(3)
	for i: int in 200:
		# Pressed again every step, because a real controller's resting stick lets go of it.
		Input.action_press("move_right")
		await _wait(1)
		if course.finished:
			break
		# How far there is to go doesn't matter: hold the clock just short until you're over the line.
		if course.running:
			course.steps = steps - 1
	Input.action_release("move_right")
	_check("%s finishes at %.2f" % [course.data.title, Run.in_seconds(steps)], course.finished and course.steps == steps)
	while wait_for_show and course._gate_show != null and course._gate_show.playing:
		await _wait(1)


## Holds right through the rest of the fade. The next course has to stay frozen until it's in full view, and
## then go.
func _cross(next: int) -> void:
	var early: bool = false
	for i: int in 200:
		Input.action_press("move_right")
		if not Fade.busy:
			break
		await _wait(1)
		var arriving: Course = _course()
		if Fade.busy and arriving != null and arriving.data == Run.COURSES[next]:
			early = early or arriving.running or arriving.steps > 0
	_check("%s is next" % Run.COURSES[next].title, not Fade.busy and _course().data == Run.COURSES[next])
	_check("It stays frozen while the fade lifts", not early)
	for i: int in 3:
		Input.action_press("move_right")
		await _wait(1)
	_check("Then it goes, and its clock starts at zero", _course().running and _course().steps <= 3)
	Input.action_release("move_right")
	await _wait(10)


func _at_the_start() -> bool:
	var course: Course = _course()
	return course.data == Run.COURSES[0] and course.steps == 0 and not course.running and Run.splits.is_empty() and not Fade.busy and not Fade.visible


func _course() -> Course:
	return get_tree().current_scene as Course


## What one line of the fade says, or nothing if it's hidden.
func _shown(line: String) -> String:
	var label := Fade.get_node("%" + line) as Label
	return label.text if label.is_visible_in_tree() else ""


func _columns(end: EndScreen) -> Array[String]:
	var found: Array[String] = []
	for column: Node in end.get_node("%Splits").get_children():
		found.append("%s %s" % [(column.get_node("Course") as Label).text, (column.get_node("Time") as Label).text])
	return found


func _overall(end: EndScreen) -> String:
	var label := end.get_node("%Overall") as Label
	return label.text if label.visible else ""


func _press(action: String) -> void:
	Input.action_press(action)
	await _wait(2)
	Input.action_release(action)
	await _wait(2)


func _take_picture(label: String) -> void:
	var folder: PackedStringArray = OS.get_cmdline_user_args()
	if folder.is_empty():
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder[0], label])


func _wait(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(label: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("%s %s" % ["ok  " if ok else "FAIL", label])
