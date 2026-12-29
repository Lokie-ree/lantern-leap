class_name EndScreen
extends CanvasLayer
## What you see when you finish: your time, how it compares with your best, and each course's time and medal.
##
## The layout is made of containers. A VBoxContainer stacks its children and an HBoxContainer puts them
## side by side, like flex-direction: column and row in CSS. Nothing here has a fixed position, so it
## stays centered on every screen.

## You pressed jump or confirm, and the first second is over.
signal go_again

## One course's column: its name, time and medal. Stamped out once per course, like a component you map over
## a list in React.
const SPLIT: PackedScene = preload("res://scenes/split.tscn")

## Fixed steps between finishing and the results, so you see the gate light up first.
@export var wait_steps: int = 30
## Fixed steps from finishing until a press counts, so jumping across the finish line never skips your time.
## It has to be longer than the wait.
@export var guard_steps: int = 60
## Seconds the results take to fade in over the cave.
@export var fade_time: float = 0.35
@export_group("Colors")
## The lantern's amber, only for a new best.
@export var new_best_color: Color = Color(1.0, 0.72, 0.3)
@export var quiet_color: Color = Color(0.55, 0.61, 0.72)

## Fixed steps since you finished.
var _steps: int = 0
## True from the finish until the next run.
var _on: bool = false

@onready var _shade: ColorRect = $Shade
@onready var _middle: CenterContainer = $Middle
@onready var _total: Label = %Total
@onready var _verdict: Label = %Verdict
@onready var _route: Label = %Route
@onready var _splits: HBoxContainer = %Splits
@onready var _overall: Label = %Overall
@onready var _run: Label = %RunLine
@onready var _again: Label = %Again


func _ready() -> void:
	# After the player, so the press that starts a new run can't also be a jump.
	process_physics_priority = 6
	hide()


## "splits" has one time for each course, and "best" is the best total you had when you started this run, or -1
## for none. Both are in fixed steps. A run that doesn't count (the dark switch was flipped partway) sets no
## best. "route" is empty on a course without tiers. "overall" is the line about your overall medal, and it's
## empty on a course played on its own.
func show_run(courses: Array[CourseData], splits: Array[int], best: int, counts: bool, route: String = "", overall: String = "") -> void:
	_steps = 0
	var seconds: float = Run.in_seconds(Run.sum(splits))
	var before: float = Run.in_seconds(best) if best != -1 else -1.0
	_total.text = "%.2f" % seconds
	_verdict.text = _compare(seconds, before, counts)
	var beaten: bool = counts and before >= 0.0 and seconds < before
	_verdict.add_theme_color_override("font_color", new_best_color if beaten else quiet_color)
	_route.text = route
	_route.visible = route != ""
	_overall.text = overall
	_overall.visible = overall != ""
	for old: Node in _splits.get_children():
		old.free()
	for i: int in splits.size():
		_splits.add_child(_make_split(courses[i], Run.in_seconds(splits[i])))
	_run.text = "run %d   %s" % [Run.count, Run.inputs_label()]
	_again.modulate.a = 0.0
	_on = true


## Puts the results away, even if they were still waiting to come up.
func put_away() -> void:
	_on = false
	hide()


## A CanvasLayer has no color of its own to fade, so its two children fade instead.
func _fade_in() -> void:
	show()
	for part: Control in [_shade, _middle]:
		part.modulate.a = 0.0
		create_tween().tween_property(part, "modulate:a", 1.0, fade_time)


## Your overall medal, and the courses to improve for the next one up.
static func overall_line(dark: bool) -> String:
	var medal: CourseData.Medal = Run.overall_medal(dark)
	var line: String = "overall medal"
	if medal != CourseData.Medal.NONE:
		line = "overall %s" % CourseData.medal_name(medal)
	if dark:
		line += " in the dark"
	if medal == CourseData.Medal.GOLD:
		return line
	var titles: PackedStringArray = []
	for course: CourseData in Run.holding_back(dark):
		titles.append(course.title)
	var which: String = "every course" if titles.size() == Run.COURSES.size() else ", ".join(titles)
	return "%s   %s needs %s" % [line, CourseData.medal_name((medal + 1) as CourseData.Medal), which]


func _make_split(course: CourseData, seconds: float) -> Node:
	var medal: CourseData.Medal = course.medal_for(seconds)
	var split: Node = SPLIT.instantiate()
	(split.get_node("Course") as Label).text = course.title
	(split.get_node("Time") as Label).text = "%.2f" % seconds
	(split.get_node("Medal") as Label).text = CourseData.medal_name(medal)
	(split.get_node("Lantern") as MedalLantern).medal = medal
	return split


func _compare(seconds: float, before: float, counts: bool) -> String:
	if not counts:
		return "you flipped the dark switch, so this one doesn't count"
	if before < 0.0:
		return "your first time, saved as your best"
	# Subtract the times as they're shown, so the numbers on screen always add up.
	var gap: float = snappedf(seconds, 0.01) - snappedf(before, 0.01)
	if seconds < before:
		return "NEW BEST   %.2f faster" % -gap
	if is_zero_approx(gap):
		return "you matched your best"
	return "%.2f off your best, %.2f" % [gap, before]


func _physics_process(_delta: float) -> void:
	if not _on:
		return
	_steps += 1
	if _steps == wait_steps:
		_fade_in()
	if _steps < guard_steps:
		return
	_again.modulate.a = 1.0
	if Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("jump"):
		go_again.emit()
