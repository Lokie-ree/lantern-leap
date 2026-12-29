extends Node
## Checks that bests save, come back, and survive a damaged file. It uses a save file of its own.
## Run it after changing scripts/run.gd:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/save_check.tscn

const LEDGE: CourseData = preload("res://courses/ledge.tres")

var _failed: bool = false


func _ready() -> void:
	Run.save_path = "user://save_check_%d.json" % OS.get_process_id()
	Run.read_save()
	_check("No save file means no best", Run.best(LEDGE, false) == -1)

	_check("A first time isn't a new best", not Run.finish_course(LEDGE, false, 600))
	_check("But it's kept", Run.best(LEDGE, false) == 600)
	_check("A slower time changes nothing", not Run.finish_course(LEDGE, false, 601) and Run.best(LEDGE, false) == 600)
	_check("Matching your best isn't beating it", not Run.finish_course(LEDGE, false, 600))
	_check("A faster time is a new best", Run.finish_course(LEDGE, false, 546) and Run.best(LEDGE, false) == 546)
	_check("Dark has no best yet", Run.best(LEDGE, true) == -1)
	Run.finish_course(LEDGE, true, 592)
	Run.read_save()
	_check("Both come back from the file", Run.best(LEDGE, false) == 546 and Run.best(LEDGE, true) == 592)

	var other := LEDGE.duplicate() as CourseData
	other.scene = "res://scenes/courses/other.tscn"
	_check("Another course has its own best", Run.best(other, false) == -1)
	Run.finish_course(other, false, 700)
	Run.read_save()
	_check("Saving one course keeps the others", Run.best(LEDGE, false) == 546 and Run.best(other, false) == 700)

	var changed := LEDGE.duplicate() as CourseData
	changed.version = LEDGE.version + 1
	_check("A changed course starts with no best", Run.best(changed, false) == -1)
	Run.finish_course(changed, false, 800)
	Run.read_save()
	_check("Its new best replaces the old ones", Run.best(changed, false) == 800 and Run.best(changed, true) == -1)

	_check("No runs counted yet", Run.count == 0)
	Run.begin()
	Run.begin()
	Run.read_save()
	_check("Runs are counted and saved, and bests stay", Run.count == 2 and Run.best(changed, false) == 800)

	_check("No best run yet", Run.best_after(4, false) == -1)
	_check("A first run isn't a new best", not _run_all([600, 600, 700, 900]))
	Run.read_save()
	_check("But it comes back from the file, split by split", Run.best_after(1, false) == 600 and Run.best_after(3, false) == 1900 and Run.best_after(4, false) == 2800)
	_check("A slower run changes nothing", not _run_all([500, 600, 700, 1001]) and Run.best_after(1, false) == 600)
	_check("A faster run is a new best, even with a slower course in it", _run_all([610, 590, 700, 890]) and Run.best_after(1, false) == 610)
	_check("A dark run is kept apart", not _run_all([700, 700, 800, 999], true) and Run.best_after(4, false) == 2790 and Run.best_after(4, true) == 3199)
	Run.reset()
	Run.add_split(100, false, true)
	Run.add_split(100, true, true)
	_check("Half lit and half dark doesn't count", not Run.counts and Run.best_so_far() == -1)
	Run._best_run["courses"] = "ledge 0"
	_check("Best runs from other versions of the courses stop counting", Run.best_after(4, false) == -1)
	for splits: String in ["5", "[1, 2]", "[600, 600, \"x\", 900]"]:
		Run._best_run = {"courses": Run._version(), "lit": JSON.parse_string(splits)}
		_check("Damaged best run, no best: %s" % splits, Run.best_after(4, false) == -1)

	Run._courses = {}
	var golds: Array[int] = []
	for course: CourseData in Run.COURSES:
		golds.append(floori(course.gold * 60.0))
	for i: int in 3:
		Run.finish_course(Run.COURSES[i], false, golds[i])
	_check("Three golds and no Fork is no overall medal, and the Fork is what's missing", Run.overall_medal(false) == CourseData.Medal.NONE and Run.holding_back(false) == [Run.COURSES[3]])
	Run.finish_course(Run.COURSES[3], false, floori(Run.COURSES[3].bronze * 60.0))
	_check("The overall medal is the lowest of the four", Run.overall_medal(false) == CourseData.Medal.BRONZE and EndScreen.overall_line(false) == "overall bronze   silver needs The Fork")
	Run.finish_course(Run.COURSES[3], false, golds[3])
	Run.finish_course(Run.COURSES[0], false, 900)
	Run.read_save()
	_check("Four golds from different runs add up to gold, and a slow run later doesn't take it away", Run.overall_medal(false) == CourseData.Medal.GOLD and Run.holding_back(false).is_empty() and EndScreen.overall_line(false) == "overall gold")
	_check("The dark has medals of its own", Run.overall_medal(true) == CourseData.Medal.NONE and EndScreen.overall_line(true) == "overall medal in the dark   bronze needs every course")

	for damage: String in ["","{\"courses\": {\"led", "[1, 2]", "{\"courses\": 5}", "{\"courses\": {\"ledge\": 5}}", "{\"courses\": {\"ledge\": {\"version\": 1, \"lit\": \"fast\"}}}", "{\"courses\": {\"ledge\": {\"version\": 1, \"lit\": -3}}}"]:
		var file: FileAccess = FileAccess.open(Run.save_path, FileAccess.WRITE)
		file.store_string(damage)
		file.close()
		Run.read_save()
		_check("Damaged file, no best: %s" % damage, Run.best(LEDGE, false) == -1)
	Run.finish_course(LEDGE, false, 650)
	Run.read_save()
	_check("And the next finish saves again", Run.best(LEDGE, false) == 650)

	DirAccess.remove_absolute(Run.save_path)
	print("SAVE CHECK ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


## A whole run with these splits. True if it's a new best.
func _run_all(splits: Array[int], dark: bool = false) -> bool:
	Run.reset()
	for steps: int in splits:
		Run.add_split(steps, dark, true)
	return Run.finish_run()


func _check(label: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("%s %s" % ["ok  " if ok else "FAIL", label])
