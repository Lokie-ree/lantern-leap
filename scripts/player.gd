class_name Player
extends CharacterBody2D
## The runner. A small state machine: at any moment it is exactly one of IDLE, RUN, JUMP or FALL,
## and the state picks the animation. (Like a React reducer: one current state, clear rules for leaving it.)
##
## Speeds and heights are in tiles, the same units as the Brief. One tile is 16 pixels.

enum State { IDLE, RUN, JUMP, FALL }

const TILE: float = 16.0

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

@export_group("Lantern (the top-speed tell)")
@export var lantern_color: Color = Color(1.0, 0.72, 0.3)
## Glow size in pixels, standing still and at top speed.
@export var glow_slow: float = 9.0
@export var glow_fast: float = 20.0

var state: State = State.IDLE
var _coyote_left: int = 0
var _buffer_left: int = 0
## Height of the last floor you stood on.
var _floor_y: float = 0.0
## True from take-off until you let go of jump or start to fall: letting go now cuts the jump short.
var _can_cut: bool = false

@onready var _sprite: AnimatedSprite2D = $Sprite


func _physics_process(delta: float) -> void:
	_run(delta)
	_jump(delta)
	move_and_slide()
	_choose_state()


## 0 at a standstill, 1 at top speed.
func speed_share() -> float:
	return clampf(absf(velocity.x) / (top_speed * TILE), 0.0, 1.0)


func _run(delta: float) -> void:
	# sign() turns a half-pushed stick into a full push. The deadzone in the Input Map
	# has already thrown away tiny nudges.
	var direction: float = signf(Input.get_axis("move_left", "move_right"))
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
		_floor_y = position.y
	_coyote_left = coyote_steps if is_on_floor() else maxi(_coyote_left - 1, -1)
	_buffer_left = buffer_steps if Input.is_action_just_pressed("jump") else maxi(_buffer_left - 1, -1)

	# Jump math: pick a height and a time, and gravity and take-off speed follow from them.
	var gravity: float = 2.0 * jump_height * TILE / (jump_time * jump_time)
	if _coyote_left >= 0 and _buffer_left >= 0:
		# A late jump starts from the edge's height, not from the few pixels you've already dropped,
		# so being forgiven never costs you height.
		move_and_collide(Vector2(0.0, minf(_floor_y - position.y, 0.0)))
		velocity.y = -2.0 * jump_height * TILE / jump_time
		_coyote_left = -1
		_buffer_left = -1
		_can_cut = true
	if velocity.y >= 0.0:
		_can_cut = false
	elif _can_cut and not Input.is_action_pressed("jump"):
		velocity.y *= release_cut
		_can_cut = false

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
	var hand := Vector2(-5.0 if _sprite.flip_h else 5.0, 1.0)
	var glow: float = lerpf(glow_slow, glow_fast, share)
	for ring: int in 4:
		draw_circle(hand, glow * (1.0 - ring * 0.22), Color(lantern_color, lerpf(0.06, 0.14, share)))
