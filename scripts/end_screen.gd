class_name EndScreen
extends CanvasLayer
## What you see when you finish: your time, how it compares with your best, and your medal.
##
## The layout is made of containers. A VBoxContainer stacks its children and an HBoxContainer puts them
## side by side, like flex-direction: column and row in CSS. Nothing here has a fixed position, so it
## stays centered on every screen.

## You pressed jump or confirm, and the first second is over.
signal go_again

## Fixed steps before a press counts, so jumping across the finish line never skips your time.
@export var guard_steps: int = 60
@export_group("Colors")
## The lantern's amber, only for a new best.
@export var new_best_color: Color = Color(1.0, 0.72, 0.3)
@export var quiet_color: Color = Color(0.55, 0.61, 0.72)
@export var gold: Color = Color(1.0, 0.72, 0.3)
@export var silver: Color = Color(0.75, 0.8, 0.9)
@export var bronze: Color = Color(0.62, 0.4, 0.28)

## Fixed steps since the screen came up.
var _steps: int = 0

@onready var _total: Label = %Total
@onready var _verdict: Label = %Verdict
@onready var _route: Label = %Route
@onready var _medal: Panel = %Medal
@onready var _split: Label = %Split
@onready var _run: Label = %RunLine
@onready var _again: Label = %Again


func _ready() -> void:
	# After the player, so the press that starts a new run can't also be a jump.
	process_physics_priority = 6
	hide()


## "before" is the best you had when you started this run, or -1 for none. A run that doesn't count
## (the dark switch was flipped partway) sets no best. "route" is empty on a course without tiers.
func show_run(course: String, seconds: float, before: float, counts: bool, medal: CourseData.Medal, route: String = "") -> void:
	_steps = 0
	_total.text = "%.2f" % seconds
	_verdict.text = _compare(seconds, before, counts)
	var beaten: bool = counts and before >= 0.0 and seconds < before
	_verdict.add_theme_color_override("font_color", new_best_color if beaten else quiet_color)
	_route.text = route
	_route.visible = route != ""
	_split.text = "%s   %.2f" % [course, seconds]
	_medal.visible = medal != CourseData.Medal.NONE
	if _medal.visible:
		_split.text += "   " + CourseData.medal_name(medal)
		_medal.self_modulate = {CourseData.Medal.GOLD: gold, CourseData.Medal.SILVER: silver, CourseData.Medal.BRONZE: bronze}[medal]
	_run.text = "run %d   %s" % [Run.count, Run.inputs_label()]
	_again.modulate.a = 0.0
	show()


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
	if not visible:
		return
	_steps += 1
	if _steps < guard_steps:
		return
	_again.modulate.a = 1.0
	if Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("jump"):
		go_again.emit()
