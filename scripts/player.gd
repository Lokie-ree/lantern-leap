class_name Player
extends CharacterBody2D
## The runner. A small state machine: at any moment it is exactly one of IDLE, RUN, JUMP or FALL,
## and the state picks the animation. (Like a React reducer: one current state, clear rules for leaving it.)
##
## Speeds and heights are in tiles, the same units as the Brief. One tile is 16 pixels.

enum State { IDLE, RUN, JUMP, FALL }

signal jumped
## You kept holding jump long enough that this is no short hop.
signal jump_held
## from is where you last stood.
signal landed(from: Vector2)
## Your head hit rock on the way up.
signal bonked
## You fell below the floor you were on: a miss.
signal dropped
## A lantern on the fast way lit as you passed it. note is its place in the course's tune, or 0.
signal lantern_lit(note: int)
## Put back at a start, so anything counting your run begins again.
signal placed

const TILE: float = 16.0
## How crumbling floors find the runner.
const GROUP: String = "player"
## The same soft glow the lanterns have, drawn by tools/make_lanterns.gd.
const GLOW: Texture2D = preload("res://art/glow.png")

@export_group("Running (tiles, seconds)")
## Fastest you can run.
@export var top_speed: float = 9.0
## How quickly you build speed on the ground. 30 reaches top speed in 0.3 s.
@export var ground_acceleration: float = 30.0
## How quickly you stop or turn around on the ground.
@export var ground_braking: float = 60.0
## How quickly you can change speed in the air. Low, so a standing jump can't clear a running-jump gap.
@export var air_acceleration: float = 15.0

@export_group("Jumping (tiles, seconds)")
## The height the jump is designed around. Fixed steps make the real peak a little lower.
@export var jump_height: float = 3.5
## Seconds from take-off to the top of a full jump.
@export var jump_time: float = 0.4
## How much heavier you are on the way down.
@export var fall_multiplier: float = 1.5
## How much upward speed is left when you let go of jump early. Lower = shorter hops.
@export_range(0.0, 1.0, 0.05) var release_cut: float = 0.5
## Fastest you can fall.
@export var max_fall_speed: float = 30.0

@export_group("Forgiveness (fixed steps, 60 per second)")
## You can still jump this many steps after running off an edge.
@export var coyote_steps: int = 6
## A jump pressed this many steps before landing still fires when you land.
@export var buffer_steps: int = 6

@export_group("What counts (for sounds and effects)")
## Hold jump this many steps and it stops being a short hop.
@export var held_steps: int = 7
## Fall this many tiles below the floor you left and it's a miss.
@export var miss_drop: float = 1.0

@export_group("Lantern (the top-speed tell)")
@export var lantern_color: Color = Color(1.0, 0.72, 0.3)
## Glow size in pixels, standing still and at top speed.
@export var glow_slow: float = 9.0
@export var glow_fast: float = 20.0
## How many pixels wider the glow gets for each lantern you've lit.
@export var glow_per_note: float = 3.0

var state: State = State.IDLE
## How many notes of light you carry. The course counts it, and it never changes how you move.
var light: int = 0
## True once you've finished: the runner stops listening to you and slows down by itself.
var hands_off: bool = false
var _coyote_left: int = 0
var _buffer_left: int = 0
## Where you last stood.
var _floor_at: Vector2 = Vector2.ZERO
## True from take-off until you let go of jump or start to fall: letting go now cuts the jump short.
var _can_cut: bool = false
## Fixed steps since take-off, while the jump can still be cut short.
var _held: int = 0
var _has_dropped: bool = false
## Just placed: the first touch of the floor isn't a landing.
var _settling: bool = true

@onready var _sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	add_to_group(GROUP)
	_floor_at = position


func _physics_process(delta: float) -> void:
	_run(delta)
	_jump(delta)
	var was_on_floor: bool = is_on_floor()
	var was_rising: bool = velocity.y < 0.0
	move_and_slide()
	_choose_state()
	_tell(was_on_floor, was_rising)


## Stand still at a spot, for a fresh start.
func place(at: Vector2) -> void:
	position = at
	velocity = Vector2.ZERO
	reset_physics_interpolation()
	_floor_at = at
	_has_dropped = false
	_settling = true
	# A jump pressed just before this belongs to the run you left.
	_coyote_left = -1
	_buffer_left = -1
	_can_cut = false
	placed.emit()


## The bottom edge of the hitbox, in the world: what you're standing on is right under it.
func feet() -> Rect2:
	var shape := $Shape as CollisionShape2D
	var size: Vector2 = (shape.shape as RectangleShape2D).size
	return Rect2(shape.global_position + Vector2(-size.x, size.y) / 2.0, Vector2(size.x, 0.0))


## Says what just happened. Nothing here changes how you move.
func _tell(was_on_floor: bool, was_rising: bool) -> void:
	if was_rising and is_on_ceiling():
		bonked.emit()
	if is_on_floor():
		if not was_on_floor and not _settling:
			landed.emit(_floor_at)
		_settling = false
		_has_dropped = false
	elif not _has_dropped and position.y - _floor_at.y > miss_drop * TILE:
		_has_dropped = true
		dropped.emit()


## Where you last stood on a floor.
func last_floor() -> Vector2:
	return _floor_at


## Which animation is playing, and which way the runner faces: enough to draw it again later.
func pose() -> StringName:
	return _sprite.animation


func faces_left() -> bool:
	return _sprite.flip_h


## 0 at a standstill, 1 at top speed.
func speed_share() -> float:
	return clampf(absf(velocity.x) / (top_speed * TILE), 0.0, 1.0)


func _run(delta: float) -> void:
	# sign() turns a half-pushed stick into a full push. The deadzone in the Input Map
	# has already thrown away tiny nudges.
	var direction: float = 0.0 if hands_off else signf(Input.get_axis("move_left", "move_right"))
	var target: float = direction * top_speed * TILE
	var rate: float = air_acceleration
	if is_on_floor():
		var speeding_up: bool = direction != 0.0 and velocity.x * direction >= 0.0
		rate = ground_acceleration if speeding_up else ground_braking
	velocity.x = move_toward(velocity.x, target, rate * TILE * delta)
	if direction != 0.0:
		_sprite.flip_h = direction < 0.0


func _jump(delta: float) -> void:
	# Two countdowns make jumping forgiving: one remembers the floor, one remembers the button.
	if is_on_floor():
		_floor_at = position
	_coyote_left = coyote_steps if is_on_floor() else maxi(_coyote_left - 1, -1)
	var pressed: bool = Input.is_action_just_pressed("jump") and not hands_off
	_buffer_left = buffer_steps if pressed else maxi(_buffer_left - 1, -1)

	# Jump math: pick a height and a time, and gravity and take-off speed follow from them.
	var gravity: float = 2.0 * jump_height * TILE / (jump_time * jump_time)
	if _coyote_left >= 0 and _buffer_left >= 0:
		# A late jump starts from the edge's height, not from the few pixels you've already dropped,
		# so being forgiven never costs you height.
		move_and_collide(Vector2(0.0, minf(_floor_at.y - position.y, 0.0)))
		velocity.y = -2.0 * jump_height * TILE / jump_time
		_coyote_left = -1
		_buffer_left = -1
		_can_cut = true
		_held = 0
		_settling = false
		jumped.emit()
	if velocity.y >= 0.0:
		_can_cut = false
	elif _can_cut and not Input.is_action_pressed("jump"):
		velocity.y *= release_cut
		_can_cut = false
	elif _can_cut:
		_held += 1
		if _held == held_steps:
			jump_held.emit()

	if velocity.y >= 0.0:
		gravity *= fall_multiplier
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed * TILE)


func _choose_state() -> void:
	if not is_on_floor():
		state = State.JUMP if velocity.y < 0.0 else State.FALL
	elif absf(velocity.x) > 1.0:
		state = State.RUN
	else:
		state = State.IDLE
	match state:
		State.IDLE:
			_sprite.play("idle")
		State.RUN:
			# Feet speed up with you.
			_sprite.play("run", lerpf(0.5, 1.0, speed_share()))
		State.JUMP:
			_sprite.play("jump")
		State.FALL:
			_sprite.play("fall")


func _process(_delta: float) -> void:
	queue_redraw()


## Drawn behind the sprite: a soft glow that grows as you reach top speed.
func _draw() -> void:
	var share: float = pow(speed_share(), 3.0)
	var hand := Vector2(-7.0 if _sprite.flip_h else 7.0, 1.5)
	var glow: float = lerpf(glow_slow, glow_fast, share) + glow_per_note * light
	# The soft picture fades toward its rim, so it's stretched a little to look as wide as it says.
	var reach: Vector2 = Vector2.ONE * glow * 1.4
	draw_texture_rect(GLOW, Rect2(hand - reach, reach * 2.0), false, Color(lantern_color, lerpf(0.35, 0.7, share)))
