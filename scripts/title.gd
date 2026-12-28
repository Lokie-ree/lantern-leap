class_name Title
extends Control
## The first thing you see: the dark, the name, your best, and an unlit lantern. Begin, and it lights up,
## then the first course opens.
##
## On a touch screen that takes two taps. Browsers only turn on sound and full screen when you tap, so the
## first tap does that and lights the lantern, and the second one begins.
##
## Swapping one scene for another works like changing routes in React: the old one is thrown away and the
## new one starts fresh. Autoloads such as Run sit outside the scenes, so they carry on.

const FIRST: CourseData = preload("res://courses/ledge.tres")
## The rough Fork, until the courses are joined. Open the page with #fork at the end of its address, or
## start the game with "-- fork", to begin there instead.
const FORK: CourseData = preload("res://courses/fork.tres")
## The same for Low Roof, with #roof or "-- roof".
const ROOF: CourseData = preload("res://courses/low_roof.tres")
## And for Bridge, with #bridge or "-- bridge".
const BRIDGE: CourseData = preload("res://courses/bridge.tres")
## The piece gym, for trying a new piece on a phone. It opens the same way, with #gym or "-- gym".
const GYM: String = "res://scenes/piece_gym.tscn"

## Seconds the lantern takes to light. Presses don't count until it's done.
@export var light_time: float = 0.5
@export_group("Lantern")
@export var warm: Color = Color(1.0, 0.72, 0.3)
@export var unlit: Color = Color(0.23, 0.26, 0.35)
@export var glow_size: float = 34.0

## True until the first tap on a touch screen.
var asleep: bool = false:
	set(value):
		asleep = value
		_show_prompt()
## True while the lantern lights up, and once the course is on its way.
var _busy: bool = false
## 0 is dark, 1 is fully lit.
var _lit: float = 0.0

@onready var _course: CourseData = FORK if _asked_for("fork") else ROOF if _asked_for("roof") else BRIDGE if _asked_for("bridge") else FIRST
@onready var _to_gym: bool = _asked_for("gym")
@onready var _lantern: Control = %Lantern
@onready var _best: Label = %Best
@onready var _begin: Label = %Begin


func _ready() -> void:
	# The Touch autoload looks for this group: on the title, a tap anywhere counts.
	add_to_group("tap_anywhere")
	_lantern.draw.connect(_draw_lantern)
	var best: int = Run.best(_course, false)
	_best.visible = best != -1 and not _to_gym
	if best != -1:
		_best.text = "best %.2f" % (best / float(Engine.physics_ticks_per_second))
	asleep = DisplayServer.is_touchscreen_available()


func _physics_process(_delta: float) -> void:
	if _busy or not (Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("jump")):
		return
	if asleep:
		_light(_wake)
	elif _lit < 1.0:
		_light(_open_first_course)
	else:
		_busy = true
		Sfx.play_lantern(2)
		_open_first_course()


## Lights the lantern, then does what comes next.
func _light(next: Callable) -> void:
	_busy = true
	Sfx.play_lantern(1)
	_begin.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_method(_set_lit, 0.0, 1.0, light_time)
	tween.tween_callback(next)


func _wake() -> void:
	asleep = false
	_busy = false


func _show_prompt() -> void:
	_begin.modulate.a = 1.0
	if asleep:
		_begin.text = "tap to light the lantern"
	else:
		_begin.text = "tap to begin" if DisplayServer.is_touchscreen_available() else "press jump to begin"


## True if the page's address ends in # and this word, or the game was started with it.
func _asked_for(place: String) -> bool:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("window.location.hash", true)) == "#" + place
	return place in OS.get_cmdline_user_args()


func _open_first_course() -> void:
	# The press that got you here isn't part of the run.
	Run.reset()
	get_tree().change_scene_to_file(GYM if _to_gym else _course.scene)


func _set_lit(amount: float) -> void:
	_lit = amount
	_lantern.queue_redraw()


func _draw_lantern() -> void:
	var middle: Vector2 = _lantern.size / 2.0
	for ring: int in 4:
		_lantern.draw_circle(middle, glow_size * _lit * (1.0 - ring * 0.22), Color(warm, 0.1 * _lit))
	_lantern.draw_rect(Rect2(middle - Vector2(4.0, 5.0), Vector2(8.0, 10.0)), unlit.lerp(warm, minf(_lit * 4.0, 1.0)))
