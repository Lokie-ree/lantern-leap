extends SceneTree
## Draws the runner: a small hooded figure with a cloak and a lantern. Every picture is the same figure
## in a different pose, so a change here changes the whole animation at once.
##
## The run is a circle. Each foot goes around one, with cos() moving it forward and back and sin()
## lifting it. The second foot is half a turn behind the first. The cloak's hem waves on the same
## angle, so it keeps time with the legs.
##
## Only the picture changes here. The hitbox is its own shape in scenes/player.tscn.
##
## To change the look, edit the numbers here, then run it twice with an import in between:
## godot --headless --path . --script res://tools/make_runner.gd -- picture
## godot --headless --path . --import
## godot --headless --path . --script res://tools/make_runner.gd -- frames

const PICTURE: String = "res://art/runner.png"
const FRAMES: String = "res://art/runner_frames.tres"
## One picture. It's wider than the 12 px hitbox so the cloak has room to trail.
const WIDTH: int = 28
const HEIGHT: int = 24
const MIDDLE: float = 14.0
## Where the hand is, matching the glow in scripts/player.gd.
const HAND := Vector2(21.0, 13.0)

const CLOAK := Color("5b6f9b")
const CLOAK_DARK := Color("435377")
const CLOAK_RIM := Color("8fa3cb")
const FACE := Color("141b2d")
const EYE := Color("dfe8fb")
const LEG := Color("5a6b92")
const LEG_BACK := Color("323e58")
const LAMP := Color("ffb84d")
const LAMP_CORE := Color("fff0c4")
const LAMP_FRAME := Color("6b7896")
## How far the lantern's light reaches onto the runner, in pixels, and how strong it is.
const LAMP_REACH: float = 8.0
const LAMP_LIGHT: float = 0.6

## Pixels a foot swings forward and back, and how high it lifts.
const STRIDE: float = 5.0
const LIFT: float = 4.0

## Each animation: its name, how many pictures, and pictures per second.
## Run is 8 pictures in the time the old one took for 4, so your steps still sound at the same pace.
const ANIMATIONS: Array[Array] = [[&"idle", 4, 4.0], [&"run", 8, 24.0], [&"jump", 2, 10.0], [&"fall", 2, 10.0]]

var _picture: Image
var _at: int = 0


func _init() -> void:
	if "frames" in OS.get_cmdline_user_args():
		_save_frames()
	else:
		_draw_picture()
	quit()


func _draw_picture() -> void:
	var count: int = 0
	for animation: Array in ANIMATIONS:
		count += animation[1]
	_picture = Image.create_empty(count * WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
	var i: int = 0
	for animation: Array in ANIMATIONS:
		for picture: int in animation[1] as int:
			_at = i * WIDTH
			_draw_pose(animation[0], TAU * picture / float(animation[1]))
			i += 1
	_picture.save_png(PICTURE)


## angle is how far around its loop the animation is.
func _draw_pose(pose: StringName, angle: float) -> void:
	var feet: Array[Vector2] = [Vector2(-1.5, 0.0), Vector2(2.0, 0.0)]
	var bob: float = 0.0
	var lean: float = 0.0
	# How far the hem streams behind, and how far it lifts.
	var trail: float = 1.0
	var rise: float = 0.0
	match pose:
		&"idle":
			bob = 0.0 if sin(angle) < 0.5 else 1.0
		&"run":
			for foot: int in 2:
				var turn: float = angle + PI * foot
				feet[foot] = Vector2(cos(turn) * STRIDE, -maxf(-sin(turn), 0.0) * LIFT)
			bob = -roundf(absf(sin(angle)))
			lean = 2.0
			trail = 6.0
			rise = 3.0
		&"jump":
			feet = [Vector2(-4.0, -1.0), Vector2(3.0, -4.0)]
			lean = 1.0
			trail = 3.0
			rise = -1.0
		&"fall":
			feet = [Vector2(-3.0, -2.0), Vector2(3.0, -1.0)]
			trail = 5.0
			rise = 6.0
	_leg(feet[0], LEG_BACK)
	_cloak(angle, bob, lean, trail, rise)
	_leg(feet[1], LEG)
	_cloak_front(bob, lean)
	_hood(bob, lean)
	_lamp()


func _leg(foot: Vector2, color: Color) -> void:
	var hip := Vector2(MIDDLE, 16.0)
	var ankle := Vector2(MIDDLE + foot.x, HEIGHT - 2.0 + foot.y)
	# The knee bends forward as the foot comes up.
	var knee: Vector2 = (hip + ankle) / 2.0 + Vector2(1.0 - foot.y * 0.5, 0.0)
	for step: int in 9:
		var t: float = step / 8.0
		var spot: Vector2 = hip.lerp(knee, t).lerp(knee.lerp(ankle, t), t)
		_dot(spot, color)
		_dot(spot + Vector2.LEFT, color)
	for toe: int in 3:
		_dot(ankle + Vector2(toe - 1.0, 1.0), color)


## One row at a time, from the shoulders to the hem. t runs from 0 to 1 on the way down.
func _cloak(angle: float, bob: float, lean: float, trail: float, rise: float) -> void:
	for row: int in 11:
		var t: float = row / 10.0
		var front: float = MIDDLE + 3.0 + lean * (0.6 - t)
		var back: float = MIDDLE - 3.0 + lean * (1.0 - t) - t * 1.5 - trail * t * t
		back += sin(angle * 2.0 - t * 4.0) * t * minf(trail * 0.25, 1.2)
		for x: int in range(roundi(back), roundi(front) + 1):
			# The further behind you, the more the hem lifts.
			var behind: float = clampf((MIDDLE - x) / 9.0, 0.0, 1.0)
			var y: float = 8.0 + row + bob - behind * rise
			var color: Color = CLOAK if x > MIDDLE - 1.0 + lean * (1.0 - t) else CLOAK_DARK
			if x == roundi(back):
				color = CLOAK_RIM.lerp(CLOAK, 0.45)
			_dot(Vector2(x, y), color)


## The arm that holds the lantern out.
func _cloak_front(bob: float, lean: float) -> void:
	var shoulder := Vector2(MIDDLE + 1.0 + lean * 0.5, 11.0 + bob)
	for step: int in 7:
		var spot: Vector2 = shoulder.lerp(HAND + Vector2(-1.0, -2.0), step / 6.0)
		_dot(spot, CLOAK_RIM.lerp(CLOAK, 0.3))
		_dot(spot + Vector2.DOWN, CLOAK)


## A circle with a drooping point behind it, and the dark opening where the face is.
func _hood(bob: float, lean: float) -> void:
	var middle := Vector2(MIDDLE + lean, 5.0 + bob)
	for y: int in range(-5, 5):
		for x: int in range(-8, 6):
			if not _in_hood(x, y):
				continue
			var color: Color = CLOAK_DARK if x < -1 else CLOAK
			if not _in_hood(x, y - 1):
				color = CLOAK_RIM
			_dot(middle + Vector2(x, y), color)
	for y: int in range(-2, 4):
		for x: int in range(0, 5):
			if Vector2(x - 1.5, y - 0.5).length() < 2.3:
				_dot(middle + Vector2(x, y), FACE)
	_dot(middle + Vector2(2.0, 0.0), EYE)


func _in_hood(x: int, y: int) -> bool:
	var in_circle: bool = Vector2(x, y).length() < 4.6
	# Two lines that meet behind the head: y = x / -3 - 4 above, and y = x / 3 + 2 below.
	var in_point: bool = x < 0 and x > -7 and y > x / -3.0 - 4.0 and y < x / 3.0 + 2.0
	return in_circle or in_point


## The lantern, and the warm light it throws on whatever part of the runner is close to it.
func _lamp() -> void:
	for y: int in HEIGHT:
		for x: int in WIDTH:
			var color: Color = _picture.get_pixel(_at + x, y)
			if color.a > 0.0 and not color.is_equal_approx(FACE):
				var near: float = clampf(1.0 - Vector2(x, y).distance_to(HAND) / LAMP_REACH, 0.0, 1.0)
				_picture.set_pixel(_at + x, y, color.lerp(LAMP, near * LAMP_LIGHT))
	for y: int in range(-2, 4):
		for x: int in range(-1, 2):
			var edge: bool = y == -2 or y == 3
			if y == -2 and x != 0:
				continue
			_dot(HAND + Vector2(x, y), LAMP_FRAME if edge else (LAMP_CORE if x == 0 and y in [0, 1] else LAMP))


func _dot(spot: Vector2, color: Color) -> void:
	var x: int = roundi(spot.x)
	var y: int = roundi(spot.y)
	if x >= 0 and x < WIDTH and y >= 0 and y < HEIGHT:
		_picture.set_pixel(_at + x, y, color)


## Tells Godot which part of the picture belongs to which animation.
func _save_frames() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var i: int = 0
	for animation: Array in ANIMATIONS:
		var title: StringName = animation[0]
		frames.add_animation(title)
		frames.set_animation_speed(title, animation[2] as float)
		for picture: int in animation[1] as int:
			var part := AtlasTexture.new()
			part.atlas = load(PICTURE) as Texture2D
			part.region = Rect2(i * WIDTH, 0, WIDTH, HEIGHT)
			frames.add_frame(title, part)
			i += 1
	ResourceSaver.save(frames, FRAMES)
