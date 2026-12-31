extends CanvasLayer
## Autoload "Fade": the way from one course to the next. The dark closes in on the gate until only its flame is
## left. The flame leaps over your time and lands in your lantern, and the next course opens out of its light.
## The courses are swapped while you can't see.
##
## The leap is a parabola, the same curve as your own jump. The dark is one big rectangle with a hole in it, and
## the hole is cut by a shader, art/iris.gdshader: a tiny program the graphics card runs for every pixel.
##
## A Tween is a to-do list that plays out over time, like a chain of awaits in JavaScript: wait, close the hole,
## swap the scene. These count fixed steps, so they last the same on every device.

@export_group("Seconds")
## Before the dark closes in, so you see the gate light up. Skipped if the gate has played your run back.
@export var wait_time: float = 0.5
@export var close_time: float = 0.45
## How long the flame is in the air. You read your time underneath it.
@export var leap_time: float = 1.0
@export var open_time: float = 0.45
## How long the words take to come and go.
@export var words_time: float = 0.15
## How far into the leap the words start to go, so the flame never crosses them on its way down.
@export_range(0.0, 1.0, 0.01) var words_leave: float = 0.68
@export_group("The leap")
## The top of the leap, as a share of the screen's height from the top. It has to clear the words.
@export_range(0.0, 1.0, 0.01) var peak: float = 0.16
## How big the flame's glow is, in pixels.
@export var flame_size: float = 26.0
## How wide the soft edge of the dark is, in pixels.
@export var soft_edge: float = 70.0
@export_group("Loading")
## A big course can freeze a phone for a moment. The flame waits for this many smooth frames in a row before it
## leaps, so the freeze never spills into your run.
@export var smooth_frames: int = 6
## A frame longer than this, in seconds, isn't smooth.
@export var slow_frame: float = 0.05
## Stop waiting after this many seconds, for a device that's never smooth.
@export var longest_wait: float = 1.0
@export_group("Colors")
## The lantern's amber, because ahead means a new best is on.
@export var ahead_color: Color = Color(1.0, 0.72, 0.3)
@export var behind_color: Color = Color(0.55, 0.61, 0.72)

## True until the next course is in full view. Nobody can move before that.
var busy: bool = false
var _tween: Tween
## True from the swap until the leap.
var _loading: bool = false
var _smooth: int = 0
var _waited: float = 0.0
var _frame_at: int = 0
## Where the leap starts and lands, on the screen.
var _from: Vector2
var _to: Vector2

@onready var _cover: ColorRect = %Cover
@onready var _words: Control = %Middle
@onready var _gap: Label = %Gap
@onready var _total: Label = %Total
@onready var _course_best: Label = %CourseBest
@onready var _trail: Line2D = %Trail
@onready var _flame: Node2D = %Flame


func _ready() -> void:
	_flame.draw.connect(_draw_flame)


## The shader that cuts the hole, so the title can get it ready ahead of time.
func cover_look() -> Material:
	return _cover.material


## "beaten" is the name of the course you just set a new best on, or empty. "wait" is false if the gate has already
## had its moment.
func to_next_course(beaten: String, wait: bool = true) -> void:
	stop()
	_write(beaten)
	_words.modulate.a = 0.0
	_flame.modulate.a = 0.0
	_trail.modulate.a = 1.0
	_cover.color = Dark.sky(Run.lights_out)
	_look("soft", soft_edge)
	busy = true
	_from = (get_tree().current_scene as Course).gate_light()
	_flame.position = _from
	_flame.reset_physics_interpolation()
	_open_around(1.0, _from)
	show()
	_tween = _new_tween()
	if wait:
		_tween.tween_interval(wait_time)
	_tween.tween_method(_open_around.bind(_from), 1.0, 0.0, close_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_flame, "modulate:a", 1.0, close_time)
	_tween.parallel().tween_property(_words, "modulate:a", 1.0, words_time).set_delay(close_time - words_time)
	_tween.tween_callback(_swap)


## The end of the way across, or a restart in the middle of it.
func stop() -> void:
	if _tween != null:
		_tween.kill()
	_loading = false
	busy = false
	_trail.clear_points()
	hide()


## A gap below zero is time in hand.
static func gap_text(gap: float) -> String:
	if is_zero_approx(gap):
		return "Level with your best"
	return "%.2f %s" % [absf(gap), "ahead" if gap < 0.0 else "behind"]


func _write(beaten: String) -> void:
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


func _new_tween() -> Tween:
	return create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)


func _swap() -> void:
	get_tree().change_scene_to_file(Run.COURSES[Run.splits.size()].scene)
	_loading = true
	_smooth = 0
	_waited = 0.0
	_frame_at = Time.get_ticks_usec()


## This runs once for every frame that's drawn, so the real time between two calls is how long that frame took.
func _process(_delta: float) -> void:
	if not _loading:
		return
	var now: int = Time.get_ticks_usec()
	var took: float = (now - _frame_at) / 1000000.0
	_frame_at = now
	_waited += took
	_smooth = _smooth + 1 if took <= slow_frame else 0
	var course := get_tree().current_scene as Course
	if course != null and (_smooth >= smooth_frames or _waited >= longest_wait):
		_loading = false
		_leap(course.runner_light())


func _leap(to: Vector2) -> void:
	_to = to
	_tween = _new_tween()
	_tween.tween_method(_fly, 0.0, 1.0, leap_time)
	_tween.parallel().tween_property(_words, "modulate:a", 0.0, words_time).set_delay(leap_time * words_leave)
	_tween.tween_method(_open_around.bind(_to), 0.0, 1.0, open_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(_flame, "modulate:a", 0.0, open_time)
	_tween.parallel().tween_property(_trail, "modulate:a", 0.0, open_time)
	_tween.tween_callback(stop)


## Where the flame is, from 0 at the gate to 1 in your hand. Across at a steady speed, and up and down on a parabola:
## 4 * share * (1 - share) is 0 at both ends and 1 in the middle.
func _fly(share: float) -> void:
	var top: float = _screen().y * peak
	var height: float = maxf((_from.y + _to.y) / 2.0 - top, 0.0)
	# One step behind, so the line never sticks out in front of the flame.
	_trail.add_point(_flame.position)
	_flame.position = _from.lerp(_to, share) + Vector2.UP * height * 4.0 * share * (1.0 - share)


## 0 is shut, and 1 is wide enough that no dark is left on the screen.
func _open_around(share: float, middle: Vector2) -> void:
	var corners: Array[Vector2] = [Vector2.ZERO, Vector2(_screen().x, 0.0), Vector2(0.0, _screen().y), _screen()]
	var farthest: float = 0.0
	for corner: Vector2 in corners:
		farthest = maxf(farthest, middle.distance_to(corner))
	_look("middle", middle)
	_look("radius", lerpf(-soft_edge, farthest, share))


func _look(setting: String, value: Variant) -> void:
	(_cover.material as ShaderMaterial).set_shader_parameter(setting, value)


func _screen() -> Vector2:
	return _cover.size


## A wide glow, and a small bright one inside it.
func _draw_flame() -> void:
	for size: float in [flame_size, flame_size / 2.5]:
		_flame.draw_texture_rect(Player.GLOW, Rect2(-Vector2.ONE * size, Vector2.ONE * size * 2.0), false, ahead_color)
