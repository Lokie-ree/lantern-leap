extends Node
## Autoload "Run": your best time on each course, how many runs you've started, which input you're
## using, and the save file that keeps the first two.
##
## Courses get thrown away and loaded again, and an autoload stays the whole time the game is open, like
## context at the top of a React app. Saving writes a small JSON file, much like json.dump in Python.
## "user://" is a folder Godot gives each game. On the web it lives in the browser.

## Tests point this at a file of their own, so they never touch your real bests.
var save_path: String = "user://lantern_leap_save.json"
## One entry per course: {"version": 1, "lit": 546, "dark": 592}. Times are in fixed steps.
var _courses: Dictionary = {}
## Every run started on this device, saved. Unfinished ones count too.
var count: int = 0
## Which ways in you've used since the last reset: "touch", "keyboard", "controller".
var _inputs: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	read_save()


## Notes which kind of device is playing, so a time on touch is only compared with others on touch.
## _input hears every raw press before the game does, like a listener on window in the browser.
func _input(event: InputEvent) -> void:
	# Only presses count. Otherwise letting go of the press that went again would count for the new run.
	var kind: String = ""
	if event is InputEventScreenDrag or (event is InputEventScreenTouch and event.is_pressed()):
		kind = "touch"
	elif event is InputEventKey and event.is_pressed():
		kind = "keyboard"
	elif event is InputEventJoypadButton and event.is_pressed():
		kind = "controller"
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.2:
		kind = "controller"
	if kind != "" and not _inputs.has(kind):
		_inputs.append(kind)


## Back at the start line: forget which inputs were used.
func reset() -> void:
	_inputs.clear()


## Your first move. It counts right away, so runs you give up on count too.
func begin() -> void:
	count += 1
	_write_save()


## "touch", "keyboard + controller", and so on.
func inputs_label() -> String:
	return " + ".join(_inputs)


## Your best on this course, in fixed steps. -1 means there isn't one. Lit and dark are kept apart.
func best(course: CourseData, dark: bool) -> int:
	return _whole(_entry(course).get(_way(dark)), -1)


## Call this when you finish a course. A faster time saves right away, even if you quit the run later.
## Returns true if it beat an earlier best. Your first time doesn't count: there was nothing to beat.
func finish_course(course: CourseData, dark: bool, steps: int) -> bool:
	var before: int = best(course, dark)
	if before != -1 and steps >= before:
		return false
	var entry: Dictionary = _entry(course)
	entry["version"] = course.version
	entry[_way(dark)] = steps
	_courses[course.key()] = entry
	_write_save()
	return before != -1


## This course's entry, or an empty one if it's from another version of the course.
func _entry(course: CourseData) -> Dictionary:
	var entry: Variant = _courses.get(course.key())
	if entry is Dictionary and _whole(entry.get("version"), 0) == course.version:
		return entry
	return {}


func _way(dark: bool) -> String:
	return "dark" if dark else "lit"


## JSON has only one kind of number, so whole numbers come back as floats. Anything that isn't a number
## above zero gives the fallback instead.
static func _whole(value: Variant, fallback: int) -> int:
	if (value is float or value is int) and value > 0:
		return int(value)
	return fallback


func _write_save() -> void:
	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("Couldn't write the save file (error %d)" % FileAccess.get_open_error())
		return
	file.store_string(JSON.stringify({"runs": count, "courses": _courses}))
	file.close()


## Reads the save file again. A missing or damaged one just means no bests yet.
func read_save() -> void:
	count = 0
	_courses = {}
	if not FileAccess.file_exists(save_path):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(save_path)) != OK or not json.data is Dictionary:
		return
	count = _whole(json.data.get("runs"), 0)
	var courses: Variant = json.data.get("courses")
	if courses is Dictionary:
		_courses = courses
