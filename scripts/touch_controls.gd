extends CanvasLayer
## Autoload "Touch": turns fingers into the same named actions the keyboard and controller use,
## so no other script ever has to ask which one you're playing with. Carried over from Lantern Echo.
##
## Left half: drag to run. Right half: touch to jump, and keep holding to jump higher.

@export_group("Thumbstick")
## How far your thumb moves before you run. Past this you're at full speed: there's no slow walk.
@export var dead_zone: float = 5.0
## When your thumb drags further than this, the center slides along behind it, so turning around
## never takes more than this plus the dead zone.
@export var stick_radius: float = 14.0
@export var ink: Color = Color(1, 1, 1, 0.3)

@export_group("Restart target")
## Distance from the top right corner.
@export var restart_inset: Vector2 = Vector2(24, 24)
@export var restart_radius: float = 8.0
## How close a tap has to land. Bigger than the picture, because thumbs are.
@export var restart_touch_radius: float = 22.0
@export_group("Dark switch target")
## Distance from the top left corner. Only shows in rooms that have a dark switch.
@export var lights_inset: Vector2 = Vector2(24, 24)

var _stick_finger: int = -1
var _stick_home: Vector2 = Vector2.ZERO
var _stick_now: Vector2 = Vector2.ZERO
var _jump_finger: int = -1
var _canvas: Node2D
var _view: Vector2
var _time: float = 0.0


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps working while the game is paused
	_measure()
	get_viewport().size_changed.connect(_measure)
	_canvas = Node2D.new()
	_canvas.draw.connect(_draw_controls)
	add_child(_canvas)


## The view's shape follows the screen, and it changes when the page goes full screen.
func _measure() -> void:
	_view = get_viewport().get_visible_rect().size


func _process(delta: float) -> void:
	_time += delta
	get_tree().paused = _is_upright()
	_canvas.queue_redraw()


func _notification(what: int) -> void:
	# The page may never hear a finger lift once you've switched away, so let go of everything.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_let_go()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_finger_down(touch.index, touch.position)
		else:
			_finger_up(touch.index)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _stick_finger:
			_stick_now = drag.position
			_steer()


func _finger_down(finger: int, at: Vector2) -> void:
	if _tap_anywhere():
		Input.action_press("confirm")
		Input.action_release("confirm")
	elif at.distance_to(_restart_at()) < restart_touch_radius:
		Input.action_press("restart")
		Input.action_release("restart")
	elif _has_dark_switch() and at.distance_to(lights_inset) < restart_touch_radius:
		Input.action_press("lights")
		Input.action_release("lights")
	elif at.x >= _view.x / 2.0:
		# A second thumb takes over from the first, so quick two-thumb taps all count.
		Input.action_release("jump")
		Input.action_press("jump")
		# Only menus listen for this one.
		Input.action_press("confirm")
		Input.action_release("confirm")
		_jump_finger = finger
	elif _stick_finger == -1:
		_stick_finger = finger
		_stick_home = at
		_stick_now = at


func _finger_up(finger: int) -> void:
	if finger == _stick_finger:
		_stick_finger = -1
		_stick_now = _stick_home
		_steer()
	if finger == _jump_finger:
		_jump_finger = -1
		Input.action_release("jump")


func _let_go() -> void:
	_stick_finger = -1
	_jump_finger = -1
	for action: String in ["move_left", "move_right", "jump"]:
		Input.action_release(action)


func _steer() -> void:
	var offset: Vector2 = _stick_now - _stick_home
	if offset.length() > stick_radius:
		# Drag the center along, the way a mouse drags a window: it keeps its distance from your thumb.
		_stick_home = _stick_now - offset.limit_length(stick_radius)
	var push: float = _stick_now.x - _stick_home.x
	_set_pressed("move_left", push < -dead_zone)
	_set_pressed("move_right", push > dead_zone)


func _set_pressed(action: String, pressed: bool) -> void:
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)


## True on the title screen, where the whole screen is one button and there's nothing to restart.
func _tap_anywhere() -> bool:
	return get_tree().get_first_node_in_group("tap_anywhere") != null


func _has_dark_switch() -> bool:
	return get_tree().get_first_node_in_group("dark_switch") != null


func _restart_at() -> Vector2:
	return Vector2(_view.x - restart_inset.x, restart_inset.y)


## Web pages can't turn an iPhone sideways, so an upright phone gets a picture asking for it.
func _is_upright() -> bool:
	var window: Vector2i = DisplayServer.window_get_size()
	return OS.has_feature("web") and DisplayServer.is_touchscreen_available() and window.y > window.x


func _draw_controls() -> void:
	if _is_upright():
		_draw_turn_phone()
		return
	if not DisplayServer.is_touchscreen_available() or _tap_anywhere():
		return
	var at: Vector2 = _restart_at()
	_canvas.draw_arc(at, restart_radius, 0.6, TAU - 0.3, 24, ink, 1.5, true)
	var tip: Vector2 = at + Vector2.from_angle(0.6) * restart_radius
	_canvas.draw_colored_polygon([tip + Vector2(-5, 0), tip + Vector2(3, 2), tip + Vector2(1, -6)], ink)
	if _has_dark_switch():
		# Half light, half dark.
		_canvas.draw_arc(lights_inset, restart_radius, 0.0, TAU, 32, ink, 1.5, true)
		_canvas.draw_arc(lights_inset, restart_radius / 2.0, PI / 2.0, PI * 1.5, 16, ink, restart_radius, false)
	if _stick_finger != -1:
		_canvas.draw_arc(_stick_home, stick_radius + 12.0, 0.0, TAU, 48, ink, 1.0, true)
		_canvas.draw_circle(_stick_now, 12.0, ink)


func _draw_turn_phone() -> void:
	_canvas.draw_rect(Rect2(-_view * 4.0, _view * 9.0), Color.BLACK)
	var tilt: float = smoothstep(0.3, 0.7, fposmod(_time, 2.0) / 2.0) * PI / 2.0
	_canvas.draw_set_transform(_view / 2.0, tilt)
	_canvas.draw_rect(Rect2(-44, -80, 88, 160), Color.WHITE, false, 6.0)
	_canvas.draw_circle(Vector2(0, 66), 5.0, Color.WHITE)
	_canvas.draw_set_transform(Vector2.ZERO)
