extends Node
## Checks every course file in courses/: its medal times are in order, its scene exists and points back at it,
## and its tune has a note for every lantern and is unlike the other courses' tunes. Run it after changing a course file:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/medal_check.tscn

const FOLDER: String = "res://courses/"
## The smallest difference the clock can show.
const TICK: float = 0.01

var _failed: bool = false
var _tunes: Array[Array] = []


func _ready() -> void:
	var count: int = 0
	for file: String in DirAccess.get_files_at(FOLDER):
		if file.ends_with(".tres"):
			count += 1
			_check_course(file)
	_check("There's at least one course file", count > 0)
	print("MEDAL CHECK ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


func _check_course(file: String) -> void:
	var data := load(FOLDER + file) as CourseData
	_check("%s is a CourseData" % file, data != null)
	if data == null:
		return
	_check("%s: gold is faster than silver, and silver than bronze" % file, 0.0 < data.gold and data.gold < data.silver and data.silver < data.bronze)
	_check("%s: a time right on the line earns the medal" % file, _medals(data, 0.0) == [CourseData.Medal.GOLD, CourseData.Medal.SILVER, CourseData.Medal.BRONZE])
	_check("%s: a hundredth slower earns the next one down" % file, _medals(data, TICK) == [CourseData.Medal.SILVER, CourseData.Medal.BRONZE, CourseData.Medal.NONE])
	_check("%s: a difference too small to see doesn't count" % file, _medals(data, TICK * 0.4) == _medals(data, 0.0))
	_check("%s: every note is one the chime can play" % file, data.notes.all(func(note: int) -> bool: return note >= Sfx.LOWEST_NOTE and note <= Sfx.HIGHEST_NOTE))
	_check("%s: no other course has its tune" % file, not data.notes in _tunes)
	_tunes.append(data.notes)
	var there: bool = ResourceLoader.exists(data.scene)
	_check("%s: its scene exists" % file, there)
	if there:
		var course := (load(data.scene) as PackedScene).instantiate() as Course
		_check("%s: its scene uses this file" % file, course != null and course.data == data)
		if course != null:
			var lanterns: int = 0
			for lantern: Node in course.get_node("Lanterns").get_children():
				if lantern is Lantern and not (lantern as Lantern).steady:
					lanterns += 1
			_check("%s: one note for each lantern (%d)" % [file, lanterns], lanterns > 0 and data.notes.size() == lanterns)
			course.free()


## The medals for times this much slower than gold, silver and bronze.
func _medals(data: CourseData, slower: float) -> Array[CourseData.Medal]:
	return [data.medal_for(data.gold + slower), data.medal_for(data.silver + slower), data.medal_for(data.bronze + slower)]


func _check(label: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("%s %s" % ["ok  " if ok else "FAIL", label])
