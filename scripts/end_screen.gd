class_name EndScreen
extends CanvasLayer
## What you see when you finish: your time, how it compares with your best, and each course's time and best medal,
## in front of the title's cave with the gate lit.
##
## Everything mirrors around the middle of the screen. The four columns decide where the rest goes: what's in
## the left corner lines up under the first lantern, and what's in the right corner under the last.
##
## The rules for type: three sizes (the total, then times, then everything else), every line starts with a
## capital, labels are quieter than what they label, and amber words only ever mean a new best.
##
## Three sheets lie on top of each other: a plain backdrop, the painted cave, and the words. Hiding a
## CanvasLayer doesn't hide another one inside it, so they're shown and hidden together here.

## You pressed jump or confirm, and the first second is over.
signal go_again

## One course's column: its lantern, name, time and best medal. Stamped out once per course, like a component
## you map over a list in React.
const SPLIT: PackedScene = preload("res://scenes/split.tscn")
## Shorter screens than this don't happen, because the window never shows less.
const SHORTEST: float = 288.0

## Fixed steps between finishing and the results, so you see the gate light up first.
@export var wait_steps: int = 30
## Fixed steps from finishing until a press counts, so jumping across the finish line never skips your time.
## It has to be longer than the wait.
@export var guard_steps: int = 60
## Seconds the results take to fade in over the course.
@export var fade_time: float = 0.35
@export_group("Layout")
## How wide a course's column gets, in pixels, and the most of the screen it may take.
@export var column_width: float = 128.0
@export_range(0.0, 0.25, 0.01) var column_share: float = 0.2
## On a taller screen, how much of the extra height goes above the lanterns.
@export_range(0.0, 1.0, 0.05) var drop: float = 0.35
@export_group("Colors")
## The lantern's amber, only for a new best.
@export var new_best_color: Color = Color(1.0, 0.72, 0.3)
@export var plain_color: Color = Color(0.75, 0.8, 0.9)

## Fixed steps since you finished.
var _steps: int = 0
## True from the finish until the next run.
var _on: bool = false

@onready var _back: CanvasLayer = $Back
@onready var _shade: ColorRect = %Shade
@onready var _cave: EndCave = $Cave
@onready var _words: Control = $Words
@onready var _splits: HBoxContainer = %Splits
@onready var _middle: CenterContainer = %Middle
@onready var _total: Label = %Total
@onready var _verdict: Label = %Verdict
@onready var _overall: Label = %Overall
@onready var _overall_pair: Control = %OverallPair
@onready var _route: Label = %Route
@onready var _route_pair: Control = %RoutePair
@onready var _run: Label = %RunLine
@onready var _input_line: Label = %InputLine
@onready var _again: Label = %Again
## Where the two moving parts sit on the shortest screen.
@onready var _splits_top: float = _splits.offset_top
@onready var _middle_top: float = _middle.offset_top


func _ready() -> void:
	# After the player, so the press that starts a new run can't also be a jump.
	process_physics_priority = 6
	put_away()
	_words.resized.connect(_arrange)
	# The containers move the lanterns when they settle, and their light has to follow.
	_splits.sort_children.connect(_arrange_cave, CONNECT_DEFERRED)


## Builds the cave ahead of time, so finishing never stutters. Only courses that can end a run need it.
func prepare() -> void:
	_cave.build()
	_arrange()


## "splits" has one time for each course, and "beaten" says which of them beat an earlier best. "best" is the best
## total you had when you started this run, or -1 for none. Times are in fixed steps. A run that doesn't count
## (the dark switch was flipped partway) sets no best. "route" is empty on a course without tiers.
func show_run(courses: Array[CourseData], splits: Array[int], beaten: Array[bool], best: int, counts: bool, dark: bool, route: String = "") -> void:
	_steps = 0
	var seconds: float = Run.in_seconds(Run.sum(splits))
	var before: float = Run.in_seconds(best) if best != -1 else -1.0
	_total.text = "%.2f" % seconds
	_verdict.text = _compare(seconds, before, counts, dark)
	_color(_verdict, counts and before >= 0.0 and seconds < before)
	_route.text = _first_capital(route)
	_route_pair.visible = route != ""
	# A course on its own has no overall medal.
	_overall.text = CourseData.medal_label(Run.overall_medal(dark))
	_overall_pair.visible = courses.size() == Run.COURSES.size()
	for old: Node in _splits.get_children():
		old.free()
	var lights: Array[Color] = []
	for i: int in splits.size():
		var split: Control = _make_split(courses[i], Run.in_seconds(splits[i]), beaten[i], dark)
		_splits.add_child(split)
		lights.append((split.get_node("Lantern") as MedalLantern).light_color())
	_run.text = "Run %d" % Run.count
	_input_line.text = _first_capital(Run.inputs_label())
	_again.modulate.a = 0.0
	# Dark sets this to match, so the backdrop is the same sky the course had.
	_shade.color = RenderingServer.get_default_clear_color()
	_cave.light(lights, dark)
	_arrange()
	_on = true


## Puts the results away, even if they were still waiting to come up.
func put_away() -> void:
	_on = false
	_set_shown(false)


func _set_shown(shown: bool) -> void:
	for sheet: CanvasLayer in [self, _back, _cave]:
		sheet.visible = shown


## A CanvasLayer has no color of its own to fade, so what's on it fades instead.
func _fade_in() -> void:
	_set_shown(true)
	for part: CanvasItem in [_shade, _cave.floor_art(), _words]:
		part.modulate.a = 0.0
		create_tween().tween_property(part, "modulate:a", 1.0, fade_time)


## Every column is the same width, and the two corners are as wide as a column too, so they line up.
func _arrange() -> void:
	var screen: Vector2 = _words.size
	var column: float = roundf(minf(screen.x * column_share, column_width))
	for node: Node in _splits.get_children() + get_tree().get_nodes_in_group("end_corner").filter(is_ancestor_of):
		(node as Control).custom_minimum_size.x = column
	for node: Node in get_tree().get_nodes_in_group("end_between").filter(is_ancestor_of):
		(node as Control).custom_minimum_size.x = column * (Run.COURSES.size() - 2)
	var lower: float = roundf(maxf(screen.y - SHORTEST, 0.0) * drop)
	_splits.offset_top = _splits_top + lower
	_middle.offset_top = _middle_top + lower
	_arrange_cave()


func _arrange_cave() -> void:
	if _cave.floor_art() == null:
		return  # this course never shows an end screen, so it has no cave
	var lanterns: Array[Vector2] = []
	for split: Node in _splits.get_children():
		lanterns.append((split.get_node("Lantern") as Control).get_global_rect().get_center())
	_cave.arrange(_words.size, lanterns)


## The time is this run's. The lantern is your best medal on the course, whichever run it came from.
func _make_split(course: CourseData, seconds: float, beaten: bool, dark: bool) -> Control:
	var medal: CourseData.Medal = Run.medal(course, dark)
	var split: Control = SPLIT.instantiate()
	(split.get_node("Course") as Label).text = course.title
	(split.get_node("Time") as Label).text = "%.2f" % seconds
	_color(split.get_node("Time") as Label, beaten)
	var label: String = CourseData.medal_label(medal)
	(split.get_node("Medal") as Label).text = label if medal == CourseData.Medal.NONE else "Best: " + label.to_lower()
	(split.get_node("Lantern") as MedalLantern).medal = medal
	return split


## "controller + touch" becomes "Controller + touch".
static func _first_capital(line: String) -> String:
	return line.left(1).to_upper() + line.substr(1)


func _color(label: Label, new_best: bool) -> void:
	label.add_theme_color_override("font_color", new_best_color if new_best else plain_color)


func _compare(seconds: float, before: float, counts: bool, dark: bool) -> String:
	if not counts:
		return "You flipped the dark switch, so this one doesn't count"
	if before < 0.0:
		return "Your first time in the dark" if dark else "Your first time, saved as your best"
	# Subtract the times as they're shown, so the numbers on screen always add up.
	var gap: float = snappedf(seconds, 0.01) - snappedf(before, 0.01)
	if seconds < before:
		return "New best   %.2f faster" % -gap
	if is_zero_approx(gap):
		return "You matched your best"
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
