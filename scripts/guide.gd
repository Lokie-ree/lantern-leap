class_name Guide
extends Node2D
## In the dark, your best run in the light goes ahead of you. A shadow carries a lantern along the exact path you
## ran, at the exact speed, and lights the cave as it goes. Keep up and you can see. Fall behind and you're left
## with your own small lantern. It never waits, but it doesn't touch anything either: it's only a picture and light.
##
## The course writes down where you are on every fixed step, and this reads it back the same way. Both count the
## same steps as the clock, so when it's beside you, you're exactly level with your best.

const TILE: float = 16.0
## From the runner's middle to the lantern in its hand, facing right.
const HAND: Vector2 = Vector2(7.0, 1.5)

@export_group("Its light (tiles)")
@export var light_color: Color = Color(1.0, 0.78, 0.46)
## How far it lights the cave around it.
@export var reach: float = 17.0
@export var strength: float = 2.2
## A dimmer light follows this many fixed steps behind, so the cave takes a moment to go dark again.
@export var wake_steps: int = 42
@export var wake_reach: float = 9.0
@export var wake_strength: float = 1.0
@export_group("Its trail")
## How many fixed steps of its path stay glowing behind it. Lose sight of it and you can still follow this.
@export var trail_steps: int = 100
@export_group("The shadow")
## How wide the glow behind it is, in pixels.
@export var glow: float = 30.0
@export_range(0.0, 1.0, 0.05) var glow_strength: float = 0.7
## Seconds it takes to fade once you finish.
@export var leave_time: float = 0.3

var _course: CourseData
## The run it follows, or null if you haven't finished one in the light yet.
var _path: RunPath
## The run you're on, written down as you go.
var _now := RunPath.new()
var _light: PointLight2D
var _wake: PointLight2D
var _leaving: Tween

@onready var _shadow: AnimatedSprite2D = $Shadow
@onready var _trail: Line2D = $Trail


func _ready() -> void:
	_wake = Dark.make_light(light_color, wake_strength)
	_light = Dark.make_light(light_color, strength)
	for light: PointLight2D in [_wake, _light]:
		light.range_item_cull_mask = Dark.CAVE
		add_child(light)
	_wake.texture_scale = wake_reach * TILE * 2.0 / Dark.TEXTURE_SIZE
	_light.texture_scale = reach * TILE * 2.0 / Dark.TEXTURE_SIZE
	hide()


## Back at the start of this course, with your best run so far.
func prepare(course: CourseData) -> void:
	_course = course
	_path = Run.path(course)
	_now = RunPath.new()
	if _leaving != null:
		_leaving.kill()
	_set_presence(1.0)
	_trail.clear_points()
	if _path != null:
		_stand(0)
		_settle()


## True once there's a run to follow.
func leads() -> bool:
	return _path != null


## Call this every fixed step of the run. It writes down where you are.
func record(player: Player) -> void:
	if _now.size() <= RunPath.LONGEST:
		_now.add(player.position, player.pose(), player.faces_left())


## Call this every fixed step, moving or not. Step 1 is your first move.
func follow(steps: int, dark: bool) -> void:
	var hidden: bool = not visible
	visible = dark and leads()
	if visible:
		_stand(steps - 1)
		if hidden:
			_settle()


## You finished. A run in the light that counts becomes the one to follow, if it's the fastest yet.
func finish(keep: bool) -> void:
	if keep and _now.size() > 0 and _now.size() <= RunPath.LONGEST:
		Run.keep_path(_course, _now)
	_leaving = create_tween()
	_leaving.tween_method(_set_presence, 1.0, 0.0, leave_time)
	_leaving.tween_callback(hide)


## It just appeared somewhere new, so don't draw it sliding there.
func _settle() -> void:
	for part: Node2D in [_shadow, _light, _wake]:
		part.reset_physics_interpolation()


func _stand(step: int) -> void:
	_shadow.position = _path.spot(step)
	_shadow.flip_h = _path.faces_left(step)
	# At the gate it stops running, and holds up its light until you get there.
	_shadow.play(_path.pose(step) if step < _path.size() - 1 else &"idle")
	_light.position = _shadow.position
	_wake.position = _path.spot(step - wake_steps)
	var line := PackedVector2Array()
	for i: int in range(maxi(step - trail_steps, 0), mini(step, _path.size())):
		line.append(_path.spot(i))
	_trail.points = line
	queue_redraw()


## 1 is all there, 0 is gone. A light has no see-through color to fade, so its strength fades instead.
func _set_presence(share: float) -> void:
	modulate.a = share
	_light.energy = strength * share
	_wake.energy = wake_strength * share


## A dark figure needs a glow behind it to show up in a dark cave. The second, small one is its lantern.
func _draw() -> void:
	var hand: Vector2 = _shadow.position + HAND * Vector2(-1.0 if _shadow.flip_h else 1.0, 1.0)
	for size: float in [glow, glow / 3.0]:
		draw_texture_rect(Player.GLOW, Rect2(hand - Vector2.ONE * size, Vector2.ONE * size * 2.0), false, Color(light_color, glow_strength))
