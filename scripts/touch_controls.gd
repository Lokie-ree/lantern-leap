extends CanvasLayer
## Autoload "Touch": turns fingers into the same named actions the keyboard and controller use,
## so no other script ever has to ask which one you're playing with. Carried over from Lantern Echo.
##
## Left half: drag to run. Right half: touch to jump, and keep holding to jump higher.
##
## It also holds the game still: while a phone is upright, and when you leave the page in the middle of a run.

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

@export_group("Calling (the end screen, once you've seen the dark)")
@export var calling_ink: Color = Color(1.0, 0.72, 0.3)
@export_range(0.0, 1.0, 0.05) var calling_glow: float = 0.35
@export var calling_reach: float = 26.0
## How much the glow swells and shrinks, and how many seconds that takes.
@export_range(0.0, 1.0, 0.05) var calling_swell: float = 0.4
@export var calling_time: float = 2.4
## The key's name under each symbol, for anyone without a touch screen.
@export var key_size: int = 12
@export var key_drop: float = 26.0

## True while the dark switch glows and both symbols show on every device, not only on touch screens.
var calling: bool = false
## True from when you leave the page mid-run until your next move. Everything waits: the clock, the runner, the
## crumbling floor and the shadow you're chasing.
var held: bool = false

var _stick_finger: int = -1
var _stick_home: Vector2 = Vector2.ZERO
var _stick_now: Vector2 = Vector2.ZERO
var _jump_finger: int = -1
var _canvas: Node2D
var _view: Vector2
var _time: float = 0.0
## True until your first tap after coming back.
var _just_returned: bool = false
## The browser's link back to _on_visibility_change. It stops working if nothing holds on to it.
var _visibility_callback: JavaScriptObject


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps working while the game is paused
	_measure()
	get_viewport().size_changed.connect(_measure)
	_canvas = Node2D.new()
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # for the key names
	_canvas.draw.connect(_draw_controls)
	add_child(_canvas)
	if OS.has_feature("web"):
		# The same document.addEventListener("visibilitychange", ...) you'd put in a React useEffect.
		_visibility_callback = JavaScriptBridge.create_callback(_on_visibility_change)
		JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _visibility_callback)


## The view's shape follows the screen, and it changes when the page goes full screen.
func _measure() -> void:
	_view = get_viewport().get_visible_rect().size


func _process(delta: float) -> void:
	_time += delta
	_pause_or_play()
	_canvas.queue_redraw()


## Autoloads go before the scene, so the press that ends the wait still counts as a move or a jump.
func _physics_process(_delta: float) -> void:
	if held and ["move_left", "move_right", "jump", "restart"].any(func(action: String) -> bool: return Input.is_action_just_pressed(action)):
		held = false
		_pause_or_play()


func _pause_or_play() -> void:
	get_tree().paused = held or _is_upright()


## The page was hidden (a locked phone, a call, another tab or app) or came back.
func _on_visibility_change(_args: Array) -> void:
	if JavaScriptBridge.get_interface("document").hidden:
		hold()


## Freezes a run in progress until your next move. Between runs there's no clock to protect.
func hold() -> void:
	var course := get_tree().get_first_node_in_group(Course.GROUP) as Course
	if course == null or not course.running:
		return
	held = true
	_just_returned = true
	_let_go()
	_pause_or_play()


## Leaving can drop the page out of full screen, and the page asks for it back on your next tap. That tap shouldn't
## also be a move. A home screen copy is always full screen, and an iPhone's browser never is, so there it plays.
func _tap_restores_full_screen() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval(
		"!window.fromHomeScreen && !document.fullscreenElement && !!(document.documentElement.requestFullscreen || document.documentElement.webkitRequestFullscreen)", true))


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
	if _just_returned:
		_just_returned = false  # only ever one tap, even if the browser says no to full screen
		if held and _tap_restores_full_screen():
			return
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
	if _tap_anywhere() or not (DisplayServer.is_touchscreen_available() or calling):
		return
	var at: Vector2 = _restart_at()
	_canvas.draw_arc(at, restart_radius, 0.6, TAU - 0.3, 24, ink, 1.5, true)
	var tip: Vector2 = at + Vector2.from_angle(0.6) * restart_radius
	_canvas.draw_colored_polygon([tip + Vector2(-5, 0), tip + Vector2(3, 2), tip + Vector2(1, -6)], ink)
	if _has_dark_switch():
		# Half light, half dark.
		var color: Color = calling_ink if calling else ink
		if calling:
			var box := Rect2(lights_inset - Vector2.ONE * calling_reach, Vector2.ONE * calling_reach * 2.0)
			_canvas.draw_texture_rect(Lantern.GLOW, box, false, Color(calling_ink, calling_glow * (1.0 + calling_swell * sin(_time * TAU / calling_time))))
		_canvas.draw_arc(lights_inset, restart_radius, 0.0, TAU, 32, color, 1.5, true)
		_canvas.draw_arc(lights_inset, restart_radius / 2.0, PI / 2.0, PI * 1.5, 16, color, restart_radius, false)
	if calling:
		_draw_keys()
	if _stick_finger != -1:
		_canvas.draw_arc(_stick_home, stick_radius + 12.0, 0.0, TAU, 48, ink, 1.0, true)
		_canvas.draw_circle(_stick_now, 12.0, ink)


## Which key or button each symbol is, for the device you used last. A finger just taps the symbol.
func _draw_keys() -> void:
	var names: Array[String] = []
	match Run.latest_input:
		"keyboard":
			names = ["L", "R"]
		"controller":
			names = ["Y", "Start"]
		_:
			return
	var font: Font = ThemeDB.fallback_font
	for i: int in 2:
		var at: Vector2 = [lights_inset, _restart_at()][i]
		var width: float = font.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, key_size).x
		var color: Color = calling_ink if i == 0 else Color(ink, 0.6)
		_canvas.draw_string(font, at + Vector2(-width / 2.0, key_drop), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, key_size, color)


func _draw_turn_phone() -> void:
	_canvas.draw_rect(Rect2(-_view * 4.0, _view * 9.0), Color.BLACK)
	var tilt: float = smoothstep(0.3, 0.7, fposmod(_time, 2.0) / 2.0) * PI / 2.0
	_canvas.draw_set_transform(_view / 2.0, tilt)
	_canvas.draw_rect(Rect2(-44, -80, 88, 160), Color.WHITE, false, 6.0)
	_canvas.draw_circle(Vector2(0, 66), 5.0, Color.WHITE)
	_canvas.draw_set_transform(Vector2.ZERO)
