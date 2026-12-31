class_name GateShow
extends Node2D
## The cave plays your run back to you at the gate: the lights go down, the view pulls back to show the whole
## course, and a shadow of you runs it again in about two seconds. Every lantern you lit flares and sings in your
## rhythm. Every one you missed is a silent beat.
##
## It's all done with AnimationPlayer. An Animation is a set of tracks with keys on them, like @keyframes in CSS,
## except that a track can also call functions at exact moments. There are two players here:
## - "Stage" plays two animations made by hand, "curtain" and "bow". Open scenes/gate_show.tscn and click Stage
##   to see their keys and drag them around.
## - "Tape" plays one that nobody made by hand. record() writes it key by key while you run, so no two are alike.
##
## Everything counts fixed steps, so it lasts the same on every device, and it only starts once your time is saved.

## The curtain has closed: time for whatever comes after the gate.
signal over

const TILE: float = 16.0
## What your run is called on the Tape.
const RUN: StringName = &"run"
## The seconds between two calls made in the same fixed step. Far too short to notice.
const HAIR: float = 0.0002

@export_group("Your run")
## Seconds the whole run takes when it's played back, however long it really took.
@export var play_time: float = 2.0
## Stand still for longer than this many seconds and the rest of the wait is left out.
@export var longest_wait: float = 0.5
@export_group("Its sound")
## The notes lead. Landings, falls and crumbling floor play this many decibels softer than they did in your run.
@export var small_sounds_softer: float = 7.0
## The big ones, like landing the long jump, only step back a little.
@export var big_sounds_softer: float = 3.0
## Your run goes by about five times faster here, so tiles that fell one by one would rattle like a machine. Each
## small sound waits at least this many seconds before it plays again.
@export var small_sounds_apart: float = 0.13
@export_group("The view (tiles)")
## How much of the course you see once the view has pulled back, from left to right.
@export var view_from: float = -2.0
## How far past the gate the view reaches.
@export var view_past: float = 3.0
## The height the view is centered on. Below zero is above the floor.
@export var view_middle: float = -0.5
## How much bigger the lanterns and the shadow get, so they still read from this far away. It's for a view as wide
## as swell_view, and a longer course gets more.
@export var swell: float = 2.6
@export var swell_view: float = 85.0
## The rock overhead fades into the dark over this many tiles, so you never see where the painting stops.
@export var fade_above: float = 12.0
@export_group("The shadow")
@export var trail_color: Color = Color(1.0, 0.72, 0.3)
## How wide its glow is, in pixels.
@export var glow: float = 46.0
@export_range(0.0, 1.0, 0.05) var glow_strength: float = 0.75
## How big the shadow is next to the runner, and how wide its trail is, in pixels.
@export var shadow_size: float = 2.4
@export var trail_width: float = 6.0

## True from the finish until the show is over.
var playing: bool = false
## 0 is the game as you play it, 1 is the whole course on a dark stage. The Stage player moves it.
var pulled_back: float = 0.0:
	set(value):
		pulled_back = value
		_set_stage()

var _player: Player
var _camera: FollowCamera
var _dark: Dark
var _gate: Gate
## The lanterns of the tune, from left to right.
var _tune: Array[Lantern] = []
## The bridges of light, and what each one looked like when we last wrote it down.
var _bridges: Array[LightBridge] = []
var _bridge_states: Array[Array] = []
## The floor that falls, or null on a course without any.
var _crumble: Crumble
## All the painted rock, in tiles.
var _rock: Rect2
## Your run as an animation, and which of its tracks is which.
var _run: Animation
var _where: int
var _pose: int
var _facing: int
var _calls: int
## Seconds of tape so far.
var _clock: float = 0.0
var _still: float = 0.0
var _heard: Array[bool] = []
## When you passed each lantern, or -1. If it never lights, that's where its silence goes.
var _passed: Array[float] = []
## Where the view was when it started to pull back.
var _from: Vector2
## False while the camera still follows you to a stop, in the moment before that.
var _let_go_of_view: bool = false
## True while the stage is set, until everything is put back for the next run.
var _staged: bool = false
var _last_spot: Vector2
## Seconds until each small sound may play again.
var _resting: Dictionary[String, float] = {}

@onready var _stage: AnimationPlayer = $Stage
@onready var _tape: AnimationPlayer = $Tape
@onready var _shadow: AnimatedSprite2D = $Shadow
@onready var _trail: Line2D = $Trail


func _ready() -> void:
	hide()
	_stage.animation_finished.connect(_on_stage_finished)
	_tape.animation_finished.connect(func(_name: StringName) -> void: _stage.play(&"bow"))


## The course hands over everyone who's in the show.
func cast(player: Player, camera: FollowCamera, dark: Dark, gate: Gate, tune: Array[Lantern], bridges: Array[LightBridge], crumble: Crumble) -> void:
	_player = player
	_camera = camera
	_dark = dark
	_gate = gate
	_tune = tune
	_bridges = bridges
	_crumble = crumble
	_rock = Rect2((get_parent().get_node("Rock") as TileMapLayer).get_used_rect())
	if _crumble != null:
		_crumble.fell.connect(func(cell: Vector2i) -> void: _call_at(_clock, &"_let_go", [cell]))
	_player.landed.connect(_on_landed)
	_player.dropped.connect(_on_dropped)


## Your first move: put in a blank tape.
func begin() -> void:
	_clock = 0.0
	_still = 0.0
	_heard.clear()
	_heard.resize(_tune.size())
	_passed.clear()
	_passed.resize(_tune.size())
	_passed.fill(-1.0)
	_bridge_states.clear()
	for bridge: LightBridge in _bridges:
		_bridge_states.append(bridge.state())
	_run = Animation.new()
	_where = _add_track("Shadow:position")
	_pose = _add_track("Shadow:animation")
	_facing = _add_track("Shadow:flip_h")
	_calls = _run.add_track(Animation.TYPE_METHOD)
	_run.track_set_path(_calls, ^".")


## Call this every fixed step of the run. It writes down where you are, and any lantern you've just lit.
func record(delta: float) -> void:
	_still = _still + delta if _player.velocity.is_zero_approx() else 0.0
	if _still <= longest_wait:
		_clock += delta
	_run.track_insert_key(_where, _clock, _player.position)
	_key_change(_pose, _player.pose())
	_key_change(_facing, _player.faces_left())
	for i: int in _tune.size():
		if _tune[i].lit and not _heard[i]:
			_heard[i] = true
			_call_at(_clock, &"_light", [i])
		elif _passed[i] < 0.0 and _player.position.x > _tune[i].position.x:
			_passed[i] = _clock
	for i: int in _bridges.size():
		var state: Array = _bridges[i].state()
		if state != _bridge_states[i]:
			_bridge_states[i] = state
			_call_at(_clock, &"_change_bridge", [i] + state)


## The course calls this for its big sounds.
func remember(sound: String) -> void:
	_call_at(_clock, &"_repeat", [sound])


## Every lantern in the tune lit. The course plays its deep chord at the end of the show, not before it.
func is_whole() -> bool:
	return not _heard.is_empty() and not _heard.has(false)


func perform() -> void:
	for i: int in _tune.size():
		if not _heard[i]:
			_call_at(maxf(_passed[i], 0.0), &"_miss", [i])
	_run.length = _clock + 0.05
	var library := AnimationLibrary.new()
	library.add_animation(RUN, _run)
	if _tape.has_animation_library(&""):
		_tape.remove_animation_library(&"")
	_tape.add_animation_library(&"", library)
	_resting.clear()
	_let_go_of_view = false
	_dark.set_physics_process(false)
	_staged = true
	playing = true
	_shadow.hide()
	_trail.clear_points()
	show()
	_stage.play(&"curtain")


## Puts everything back, even in the middle of the show.
func stop() -> void:
	if not _staged:
		return
	_staged = false
	playing = false
	_stage.stop()
	_tape.stop()
	hide()
	pulled_back = 0.0
	_camera.limit_enabled = true
	_camera.set_physics_process(true)
	_dark.stage_lights(false)
	_dark.set_physics_process(true)


## The "curtain" animation calls this once the stage is dark enough: every lantern goes out, the bridges of light
## fade, and fallen floor grows back. Your run does it all again.
func _lights_down() -> void:
	_dark.stage_lights(true)
	for lantern: Lantern in _tune:
		lantern.put_out()
	for bridge: LightBridge in _bridges:
		bridge.close()
	if _crumble != null:
		_crumble.regrow()


## Once the curtain is up. Playing the tape faster squeezes your run into play_time.
func _roll() -> void:
	_tape.play(RUN, -1.0, _run.length / play_time)
	_tape.advance(0.0)
	_last_spot = _shadow.position
	_shadow.scale = Vector2.ONE * shadow_size * _distance()
	_trail.width = trail_width * _distance()
	_shadow.reset_physics_interpolation()
	_shadow.show()
	_shadow.play()


## Your run calls these, at the moments they happened to you.
func _light(i: int) -> void:
	_tune[i].catch_fire()
	Sfx.pluck_lantern(_tune[i].note)


func _miss(i: int) -> void:
	_tune[i].stay_dark()


func _land() -> void:
	_play_small("thump")


func _fall() -> void:
	_play_small("drop")


func _let_go(cell: Vector2i) -> void:
	_crumble.drop(cell, false)
	_play_small("crumble")


## The bridge plays its own chord as it turns solid.
func _change_bridge(i: int, light: int, open: bool, spent: bool) -> void:
	if spent:
		_bridges[i].spend()
	elif not open and _bridges[i].is_open:
		_bridges[i].close()
	else:
		_bridges[i].feed(light)


func _repeat(sound: String) -> void:
	Sfx.play(sound, big_sounds_softer)


func _play_small(sound: String) -> void:
	if _resting.get(sound, 0.0) <= 0.0:
		_resting[sound] = small_sounds_apart
		Sfx.play(sound, small_sounds_softer)


## The "bow" animation starts with this: the shadow reaches the gate and becomes you again.
func _curtain_call() -> void:
	_shadow.hide()
	_gate.light_up()
	if is_whole():
		for lantern: Lantern in _tune:
			lantern.catch_fire()
		Sfx.play("whole_tune")


func _on_stage_finished(played: StringName) -> void:
	if played == &"curtain":
		_roll()
	if played == &"bow":
		_dark.set_physics_process(true)
		playing = false
		over.emit()


func _on_landed(_from_where: Vector2) -> void:
	_call_at(_clock, &"_land")


func _on_dropped() -> void:
	_call_at(_clock, &"_fall")


func _call_at(time: float, method: StringName, args: Array = []) -> void:
	if _run != null and not _staged:
		# A track holds one key at any moment, and a second would replace it. So things that happen together line up
		# a hair apart.
		while _run.track_find_key(_calls, time, Animation.FIND_MODE_APPROX) != -1:
			time += HAIR
		_run.track_insert_key(_calls, time, {"method": method, "args": args})


func _add_track(path: NodePath) -> int:
	var track: int = _run.add_track(Animation.TYPE_VALUE)
	_run.track_set_path(track, path)
	return track


## Only writes a key when something is different from last time.
func _key_change(track: int, value: Variant) -> void:
	_run.value_track_set_update_mode(track, Animation.UPDATE_DISCRETE)
	var last: int = _run.track_get_key_count(track) - 1
	if last < 0 or _run.track_get_key_value(track, last) != value:
		_run.track_insert_key(track, _clock, value)


func _physics_process(delta: float) -> void:
	for sound: String in _resting:
		_resting[sound] -= delta
	if _shadow.visible and _tape.is_playing():
		# One step behind, so the line never sticks out in front of the shadow.
		_trail.add_point(_last_spot)
		_last_spot = _shadow.position


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


## How many tiles wide the pulled-back view is.
func _view_width() -> float:
	return _gate.position.x / TILE + view_past - view_from


## 1 on a course as long as Ledge, and more on a longer one, which gets seen from further away.
func _distance() -> float:
	return _view_width() / swell_view


func _set_stage() -> void:
	if _camera == null:
		return
	if pulled_back > 0.0 and not _let_go_of_view:
		_let_go_of_view = true
		_from = _camera.get_screen_center_position()
		_camera.set_physics_process(false)
		_camera.limit_enabled = false
	var screen: Vector2 = get_viewport_rect().size
	var wide: float = screen.x / (_view_width() * TILE)
	var half_height: float = screen.y / wide / TILE / 2.0
	# A tall screen, like a tablet's, looks higher up instead of past the bottom of the rock.
	var middle := Vector2(view_from + _view_width() / 2.0, minf(view_middle, _rock.end.y - half_height)) * TILE
	# Multiplying the zoom a little each step looks even. Adding to it would rush at the end.
	_camera.zoom = Vector2.ONE * pow(wide, pulled_back)
	# The view's middle moves in step with how much wider it gets, so the course slides in from the side.
	var share: float = (1.0 / _camera.zoom.x - 1.0) / (1.0 / wide - 1.0)
	_camera.position = _from.lerp(middle, share) if pulled_back > 0.0 else _camera.position
	for lantern: Lantern in _tune:
		lantern.scale = Vector2.ONE * lerpf(1.0, swell * _distance(), pulled_back)
	_dark.dim(pulled_back)


## A warm glow behind the shadow, so a dark figure shows against a dark cave.
func _draw() -> void:
	_draw_dark_above()
	if _shadow.visible:
		var reach := Vector2.ONE * glow * _distance()
		draw_texture_rect(Player.GLOW, Rect2(_shadow.position - reach, reach * 2.0), false, Color(trail_color, glow_strength))


## The same color as the background, solid at the top of the rock and clear by the time it's near the course.
func _draw_dark_above() -> void:
	var solid := Color(Dark.sky(_dark.on), pulled_back)
	var clear := Color(solid, 0.0)
	var top: Rect2 = Rect2(_rock.position, Vector2(_rock.size.x, fade_above))
	var corners := PackedVector2Array([top.position, Vector2(top.end.x, top.position.y), top.end, Vector2(top.position.x, top.end.y)])
	for i: int in corners.size():
		corners[i] *= TILE
	draw_polygon(corners, PackedColorArray([solid, solid, clear, clear]))
