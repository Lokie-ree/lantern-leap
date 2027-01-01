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

## One course on its own, for building and testing. Open the page with #fork at the end of its address, or
## start the game with "-- fork", to play only the Fork. The others work the same way.
const ALONE: Dictionary[String, CourseData] = {
	"ledge": preload("res://courses/ledge.tres"),
	"roof": preload("res://courses/low_roof.tres"),
	"bridge": preload("res://courses/bridge.tres"),
	"fork": preload("res://courses/fork.tres"),
}
## The piece gym, for trying a new piece on a phone. It opens the same way, with #gym or "-- gym".
const GYM: String = "res://scenes/piece_gym.tscn"
## The end screen with four medals in hand, for watching the lights go out. It opens with #lights or "-- lights".
const LIGHTS: String = "res://scenes/lights_demo.tscn"

## Seconds the lantern takes to light. Presses don't count until it's done.
@export var light_time: float = 0.8

## True until the first tap on a touch screen.
var asleep: bool = false:
	set(value):
		asleep = value
		_show_prompt()
## True while the lantern lights up, and once the course is on its way.
var _busy: bool = false
## True once the lantern has caught.
var _lit: bool = false

## The course you asked for on its own, or null for the whole run.
@onready var _alone: CourseData = _course_asked_for()
@onready var _to_gym: bool = _asked_for("gym")
@onready var _cave: TitleCave = %Cave
@onready var _lines: Container = %Lines
## The gap in the layout where the lantern hangs.
@onready var _lantern: Control = %Lantern
@onready var _best: Label = %Best
@onready var _begin: Label = %Begin
## How to get full screen on an iPhone.
@onready var _home_screen: Label = %HomeScreen


func _ready() -> void:
	# The Touch autoload looks for this group: on the title, a tap anywhere counts.
	add_to_group("tap_anywhere")
	# The containers move the lantern's gap around when they settle, and whenever the window changes size.
	_lines.sort_children.connect(_arrange_cave, CONNECT_DEFERRED)
	resized.connect(_arrange_cave, CONNECT_DEFERRED)
	var best: int = Run.best(_alone, false) if _alone != null else Run.best_after(Run.COURSES.size(), false)
	_best.visible = best != -1 and not _to_gym
	if best != -1:
		_best.text = "Best %.2f" % Run.in_seconds(best)
	asleep = DisplayServer.is_touchscreen_available()
	_home_screen.visible = _in_iphone_browser()


func _physics_process(_delta: float) -> void:
	if _busy or not (Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("jump")):
		return
	if asleep:
		_light(_wake)
	elif not _lit:
		_light(_open_first_course)
	else:
		_busy = true
		Sfx.play_lantern(Sfx.SCALE[1])
		_open_first_course()


## Lights the lantern, then does what comes next.
func _light(next: Callable) -> void:
	_busy = true
	_lit = true
	_cave.light()
	Sfx.play_lantern(Sfx.SCALE[0])
	_begin.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_interval(light_time)
	tween.tween_callback(next)


func _wake() -> void:
	asleep = false
	_busy = false


func _show_prompt() -> void:
	_begin.modulate.a = 1.0
	if asleep:
		_begin.text = "Tap to light the lantern"
	else:
		_begin.text = "Tap to begin" if DisplayServer.is_touchscreen_available() else "Press jump to begin"


## True if the page's address ends in # and this word, or the game was started with it.
func _asked_for(place: String) -> bool:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("window.location.hash", true)) == "#" + place
	return place in OS.get_cmdline_user_args()


## True on an iPhone, unless the game was opened from the home screen. No web page can go full screen in an
## iPhone's browser, but a copy on the home screen opens without the address bar.
func _in_iphone_browser() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval("/iPhone|iPod/.test(navigator.userAgent) && !navigator.standalone", true))


func _course_asked_for() -> CourseData:
	for place: String in ALONE:
		if _asked_for(place):
			return ALONE[place]
	return null


func _open_first_course() -> void:
	# The press that got you here isn't part of the run.
	Run.reset()
	Run.joined = _alone == null and not _to_gym
	var first: CourseData = _alone if _alone != null else Run.COURSES[0]
	if _asked_for("lights"):
		get_tree().change_scene_to_file(LIGHTS)
		return
	get_tree().change_scene_to_file(GYM if _to_gym else first.scene)


func _arrange_cave() -> void:
	var lantern_at: Vector2 = _lantern.get_global_rect().get_center()
	_cave.arrange(size, lantern_at)
	# The loading screen's lantern shrinks into this one, so tell the page how far it is from the middle.
	if OS.has_feature("web"):
		var above_middle: float = (lantern_at.y / size.y - 0.5) * 100.0
		JavaScriptBridge.eval("document.documentElement.style.setProperty('--lantern-at', %f)" % above_middle, true)
