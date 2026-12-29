class_name CourseData
extends Resource
## The facts about one course: its name, scene, trick and medal times. One file per course, in courses/.
##
## A custom Resource is a data type you design yourself. This script is the shape, like a TypeScript
## interface or a Python dataclass, and each .tres file is one saved object of that shape. You edit it
## by clicking the file and typing in the Inspector.

enum Medal { NONE, BRONZE, SILVER, GOLD }

@export var title: String = "Course"
## The course's scene. Kept as a path, because the scene already points at this file and the two
## would load each other in a circle.
@export_file("*.tscn") var scene: String = ""
## The one trick this course teaches.
@export var trick: String = ""
## Raise this by 1 whenever the course gets easier or harder. Bests from other versions stop counting.
@export var version: int = 1
## The course's tune: one note for each lantern you have to reach, from left to right. Each is a number of
## half steps from the lantern chime's own note, so 0 is the chime, 12 is an octave up and -3 is a little below.
@export var notes: Array[int] = []
@export_group("Medal times (seconds, this or faster)")
@export var gold: float = 0.0
@export var silver: float = 0.0
@export var bronze: float = 0.0


## The name this course is saved under: its scene's file name, such as "ledge".
func key() -> String:
	return scene.get_file().get_basename()


func medal_for(seconds: float) -> Medal:
	if _beats(seconds, gold):
		return Medal.GOLD
	if _beats(seconds, silver):
		return Medal.SILVER
	if _beats(seconds, bronze):
		return Medal.BRONZE
	return Medal.NONE


## Compares the times as the screen shows them, to two decimals. A run that reads 9.10 earns a 9.10
## medal, even if it really took 9.1001.
static func _beats(seconds: float, target: float) -> bool:
	return roundi(seconds * 100.0) <= roundi(target * 100.0)


## "gold", "silver", "bronze", or nothing at all.
static func medal_name(medal: Medal) -> String:
	return "" if medal == Medal.NONE else (Medal.keys()[medal] as String).to_lower()


## The same for the end screen: "Gold", "Silver", "Bronze" or "No medal yet".
static func medal_label(medal: Medal) -> String:
	return "No medal yet" if medal == Medal.NONE else medal_name(medal).capitalize()
