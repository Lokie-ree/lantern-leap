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

	for damage: String in ["", "{\"courses\": {\"led", "[1, 2]", "{\"courses\": 5}", "{\"courses\": {\"ledge\": 5}}", "{\"courses\": {\"ledge\": {\"version\": 1, \"lit\": \"fast\"}}}", "{\"courses\": {\"ledge\": {\"version\": 1, \"lit\": -3}}}"]:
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


func _check(label: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("%s %s" % ["ok  " if ok else "FAIL", label])
