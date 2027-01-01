extends Node
## Autoload "Run": the run you're on, your best run, your best time on each course, how many runs you've
## started, which input you're using, and the save file that keeps the bests and the count.
##
## A run is all the courses in a row, and its time is exactly the sum of their times: the splits.
##
## Courses get thrown away and loaded again, and an autoload stays the whole time the game is open, like
## context at the top of a React app. Saving writes a small JSON file, much like json.dump in Python.
## "user://" is a folder Godot gives each game. On the web it lives in the browser.

## The courses, in the order you run them.
const COURSES: Array[CourseData] = [
	preload("res://courses/ledge.tres"),
	preload("res://courses/low_roof.tres"),
	preload("res://courses/bridge.tres"),
	preload("res://courses/fork.tres"),
]

## Tests point this at a file of their own, so they never touch your real bests.
var save_path: String = "user://lantern_leap_save.json"
## True on a whole run. False when a course is opened on its own, as the checks and links like #fork do.
var joined: bool = false
## The courses you've finished on this run, in fixed steps. Its size is also which course you're on, from 0.
var splits: Array[int] = []
## Which of those splits beat an earlier best on their course.
var beaten: Array[bool] = []
## True while the dark switch is on. Kept here so it stays how you left it from one course to the next.
var lights_out: bool = false
## False once the dark switch has been flipped partway through this run. Such a run sets no best.
var counts: bool = true
## Whether this run's first course was run in the dark.
var _started_dark: bool = false
## Every run started on this device, saved. Unfinished ones count too.
var count: int = 0
## True once the end screen has shown you the dark, saved. It only happens once.
var dark_shown: bool = false
## The kind of device that was used last.
var latest_input: String = ""
## One entry per course: {"version": 1, "lit": 546, "dark": 592, "path": "..."}. Times are in fixed steps. The path
## is the run in the light that guides you through the dark.
var _courses: Dictionary = {}
## Your best runs, with every split, so you can be compared partway through:
## {"courses": "ledge 1, low_roof 1, ...", "lit": [546, 569, 676, 822], "dark": [...]}
var _best_run: Dictionary = {}
## Which ways in you've used since the last reset: "touch", "keyboard", "controller".
var _inputs: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	read_save()


## Notes which kind of device is playing, so a time on touch is only compared with others on touch.
## _input hears every raw press before the game does, like a listener on window in the browser.
func _input(event: InputEvent) -> void:
	if Touch.held:
		return  # it may only be the tap that brings back full screen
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
	if kind != "":
		latest_input = kind
	if kind != "" and not _inputs.has(kind):
		_inputs.append(kind)


## Back at the start line: forget the splits, and which inputs were used.
func reset() -> void:
	splits.clear()
	beaten.clear()
	counts = true
	_inputs.clear()


## Your first move. It counts right away, so runs you give up on count too.
func begin() -> void:
	count += 1
	_write_save()


## "touch", "keyboard + controller", and so on.
func inputs_label() -> String:
	return " + ".join(_inputs)


## Call this when you finish a course on a whole run. "clean" is false if the dark switch was flipped on it.
func add_split(steps: int, dark: bool, clean: bool, new_best: bool = false) -> void:
	if splits.is_empty():
		_started_dark = dark
	counts = counts and clean and dark == _started_dark
	splits.append(steps)
	beaten.append(new_best)


func is_over() -> bool:
	return splits.size() == COURSES.size()


## Your best run's clock after this many courses, in fixed steps. -1 means there isn't one.
func best_after(courses: int, dark: bool) -> int:
	var best_splits: Array[int] = _best_splits(dark)
	return -1 if best_splits.is_empty() else sum(best_splits.slice(0, courses))


## The same, at the point this run has reached. -1 too if this run doesn't count.
func best_so_far() -> int:
	return best_after(splits.size(), _started_dark) if counts else -1


## Call this after the last course. Saves your first or a faster run. Returns true if it beat an earlier best.
func finish_run() -> bool:
	var before: int = best_so_far()
	if not counts or (before != -1 and sum(splits) >= before):
		return false
	if _best_run.get("courses") != _version():
		_best_run = {"courses": _version()}
	_best_run[_way(_started_dark)] = splits.duplicate()
	_write_save()
	return before != -1


## Empty if there isn't a best run, or if a course has changed since.
func _best_splits(dark: bool) -> Array[int]:
	var found: Array[int] = []
	var saved: Variant = _best_run.get(_way(dark))
	if _best_run.get("courses") != _version() or not saved is Array:
		return found
	for split: Variant in saved:
		if _whole(split, -1) != -1:
			found.append(int(split))
	if found.size() != COURSES.size():
		found.clear()
	return found


## Every course with its version. Change one, and older runs can't be compared with new ones.
static func _version() -> String:
	var names: PackedStringArray = []
	for course: CourseData in COURSES:
		names.append("%s %d" % [course.key(), course.version])
	return ", ".join(names)


static func sum(steps: Array[int]) -> int:
	var total: int = 0
	for some: int in steps:
		total += some
	return total


static func in_seconds(steps: int) -> float:
	return steps / float(Engine.physics_ticks_per_second)


## Your best on this course, in fixed steps. -1 means there isn't one. Lit and dark are kept apart.
func best(course: CourseData, dark: bool) -> int:
	return _whole(_entry(course).get(_way(dark)), -1)


## The medal your best on this course earns. Bests save as you go, so medals add up across runs.
func medal(course: CourseData, dark: bool) -> CourseData.Medal:
	var steps: int = best(course, dark)
	return CourseData.Medal.NONE if steps == -1 else course.medal_for(in_seconds(steps))


## Your overall medal: the lowest of your four. Nothing extra is saved, because it follows from your bests, like
## a value you work out while rendering in React instead of keeping it in state. Lit and dark are kept apart.
func overall_medal(dark: bool) -> CourseData.Medal:
	var lowest: CourseData.Medal = CourseData.Medal.GOLD
	for course: CourseData in COURSES:
		lowest = mini(lowest, medal(course, dark)) as CourseData.Medal
	return lowest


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


## Your fastest run in the light that was written down, to follow in the dark. Null if there isn't one yet.
func path(course: CourseData) -> RunPath:
	return RunPath.unpack(_entry(course).get("path"))


## Call this after finish_course. Bests from before paths were saved have a time and no path, so this compares
## runs with the path, not with your best: the first one always counts.
func keep_path(course: CourseData, run: RunPath) -> void:
	var before: RunPath = path(course)
	var entry: Dictionary = _entry(course)
	if entry.is_empty() or (before != null and run.size() >= before.size()):
		return
	entry["path"] = run.pack()
	_write_save()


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


## The end screen has shown the dark, so it never has to again.
func remember_dark() -> void:
	dark_shown = true
	_write_save()


func _write_save() -> void:
	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("Couldn't write the save file (error %d)" % FileAccess.get_open_error())
		return
	file.store_string(JSON.stringify({"runs": count, "courses": _courses, "best_run": _best_run, "dark_shown": dark_shown}))
	file.close()


## Reads the save file again. A missing or damaged one just means no bests yet.
func read_save() -> void:
	count = 0
	dark_shown = false
	_courses = {}
	_best_run = {}
	if not FileAccess.file_exists(save_path):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(save_path)) != OK or not json.data is Dictionary:
		return
	count = _whole(json.data.get("runs"), 0)
	dark_shown = json.data.get("dark_shown") is bool and json.data["dark_shown"]
	var courses: Variant = json.data.get("courses")
	if courses is Dictionary:
		_courses = courses
	var best_run: Variant = json.data.get("best_run")
	if best_run is Dictionary:
		_best_run = best_run
