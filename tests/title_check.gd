extends Node
## Begins the game from the title screen with every kind of press, and checks that Ledge opens with the
## clock at zero. Run it after changing the title or any input:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/title_check.tscn
##
## Without --headless, add "-- C:/some/folder" to save pictures there.

const LEDGE: CourseData = preload("res://courses/ledge.tres")

var _failed: bool = false


func _ready() -> void:
	Run.save_path = "user://title_check_%d.json" % OS.get_process_id()
	Run.read_save()
	# Step out of the way, so the game can swap scenes without throwing this away.
	await get_tree().process_frame
	reparent(get_tree().root)
	get_tree().current_scene = null

	var title: Title = await _open_title()
	_check("The iPhone line stays hidden everywhere else", not title.get_node("%HomeScreen").visible)
	_check("With no best, there's no best line", not title.get_node("%Best").visible)
	await _take_picture("title_first")
	await _begin("Enter", _key(KEY_ENTER))
	Run.finish_course(LEDGE, false, 546)
	title = await _open_title()
	_check("A best on one course isn't a best run", not title.get_node("%Best").visible)
	for steps: int in [546, 570, 684, 840]:
		Run.add_split(steps, false, true)
	Run.finish_run()
	title = await _open_title()
	_check("Your best run shows", (title.get_node("%Best") as Label).text == "Best 44.00" and title.get_node("%Best").visible)
	await _take_picture("title_best")
	await _begin("Space", _key(KEY_SPACE))
	await _open_title()
	await _begin("Up", _key(KEY_UP))
	await _open_title()
	await _begin("Controller A", _button(JOY_BUTTON_A))
	for across: float in [0.05, 0.25, 0.75, 0.97]:
		var label: String = "A tap %d%% across" % roundi(across * 100.0)
		title = await _open_title()
		title.asleep = true  # as it is on a phone
		await _take_picture("title_asleep")
		await _press(_tap(across))
		await _press(_tap(across))
		await _wait(60)
		_check("%s only lights the lantern, and a quick double tap does no more" % label, get_tree().current_scene == title and not title.asleep)
		await _take_picture("title_awake")
		await _begin(label, _tap(across))

	if FileAccess.file_exists(Run.save_path):
		DirAccess.remove_absolute(Run.save_path)
	print("TITLE CHECK ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


func _open_title() -> Title:
	get_tree().change_scene_to_file("res://scenes/title.tscn")
	await _wait(10)
	return get_tree().current_scene as Title


func _press(events: Array[InputEvent]) -> void:
	for event: InputEvent in events:
		Input.parse_input_event(event)
		await _wait(5)


func _begin(label: String, events: Array[InputEvent]) -> void:
	await _press(events)
	if label == "Space":
		await _wait(8)
		await _take_picture("title_lighting")
	await _wait(60)
	var course := get_tree().current_scene as Course
	_check("%s opens Ledge" % label, course != null and course.data == LEDGE)
	if course != null:
		_check("%s isn't a jump, and the run hasn't started" % label, course.steps == 0 and not course.running and Run.inputs_label() == "")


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


## "across" is how far over the screen the finger lands, from 0 to 1. It lands near the top, where the
## corner targets sit during a run.
func _tap(across: float) -> Array[InputEvent]:
	var events: Array[InputEvent] = []
	for down: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = Vector2(get_window().size) * Vector2(across, 0.08)
		event.pressed = down
		events.append(event)
	return events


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
