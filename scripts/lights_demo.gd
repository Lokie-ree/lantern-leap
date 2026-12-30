extends Node
## Finishes a made-up run, so you can watch the end screen's lights go out without earning four medals first.
## It uses a save file of its own, so your real bests are safe. Reload the page to go back to them.

## Made-up times for each course, in fixed steps: silver, gold, silver and bronze.
@export var times: Array[int] = [576, 573, 716, 1012]

@onready var _course: Course = $Fork as Course


func _enter_tree() -> void:
	Run.save_path = "user://lights_demo.json"
	if FileAccess.file_exists(Run.save_path):
		DirAccess.remove_absolute(Run.save_path)
	Run.read_save()
	Run.lights_out = false
	Run.joined = true
	for i: int in times.size() - 1:
		Run.finish_course(Run.COURSES[i], false, times[i])
		Run.add_split(times[i], false, true)
	Run.begin()


func _ready() -> void:
	_course.steps = times.back()
	_course.finished = true
	_course._finish()
