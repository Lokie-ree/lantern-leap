extends CanvasLayer
## Autoload "Fade": the short dark moment between two courses. It shows how far ahead of or behind your best
## run you are, and swaps the courses while you can't see.
##
## A Tween is a to-do list that plays out over time, like a chain of awaits in JavaScript: wait, cover the
## screen, swap the scene, wait again, uncover it. This one counts fixed steps, so it lasts the same on every device.

@export_group("Seconds")
## Before the dark comes in, so you see the gate light up.
@export var wait_time: float = 0.5
@export var out_time: float = 0.3
## How long you get to read it.
@export var hold_time: float = 1.1
@export var in_time: float = 0.3
@export_group("Colors")
## The lantern's amber, because ahead means a new best is on.
@export var ahead_color: Color = Color(1.0, 0.72, 0.3)
@export var behind_color: Color = Color(0.55, 0.61, 0.72)

## True until the next course is in full view. Nobody can move before that.
var busy: bool = false
var _tween: Tween

@onready var _cover: ColorRect = %Cover
@onready var _gap: Label = %Gap
@onready var _total: Label = %Total
@onready var _course_best: Label = %CourseBest


## "beaten" is the name of the course you just set a new best on, or empty. "wait" is false if the gate has already
## had its moment.
func to_next_course(beaten: String, wait: bool = true) -> void:
	stop()
	var total: float = Run.in_seconds(Run.sum(Run.splits))
	var best: int = Run.best_so_far()
	_total.text = "%.2f so far" % total
	_gap.visible = best != -1
	if best != -1:
		# Subtract the times as they're shown, the same as the end screen.
		var gap: float = snappedf(total, 0.01) - snappedf(Run.in_seconds(best), 0.01)
		_gap.text = gap_text(gap)
		_gap.add_theme_color_override("font_color", ahead_color if gap < -0.001 else behind_color)
	_course_best.visible = beaten != ""
	_course_best.text = "New best on %s" % beaten
	_cover.modulate.a = 0.0
	busy = true
	show()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if wait:
		_tween.tween_interval(wait_time)
	_tween.tween_property(_cover, "modulate:a", 1.0, out_time)
	_tween.tween_callback(_swap)
	_tween.tween_interval(hold_time)
	_tween.tween_property(_cover, "modulate:a", 0.0, in_time)
	_tween.tween_callback(stop)


## The end of the fade, or a restart in the middle of one.
func stop() -> void:
	if _tween != null:
		_tween.kill()
	busy = false
	hide()


## A gap below zero is time in hand.
static func gap_text(gap: float) -> String:
	if is_zero_approx(gap):
		return "Level with your best"
	return "%.2f %s" % [absf(gap), "ahead" if gap < 0.0 else "behind"]


func _swap() -> void:
	get_tree().change_scene_to_file(Run.COURSES[Run.splits.size()].scene)
