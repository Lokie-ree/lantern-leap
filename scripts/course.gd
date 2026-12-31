class_name Course
extends Node2D
## One course: a clock from your first move to the gate. Restart puts you back at the start.
##
## When you finish, the Run autoload saves your best. On a whole run, the Fade autoload then takes you to the
## next course, and after the last one the end screen shows how you did.

const TILE: float = 16.0
## How the Touch autoload finds the course you're on.
const GROUP: String = "course"

## Which way you went, on a course with tiers. "Safe" is the bottom tier.
enum Route { NONE, SAFE, MIDDLE, TRIED_THE_TOP, FAST }

## This course's name, trick and medal times, from courses/.
@export var data: CourseData
## The middle of the gate, in tiles. You finish as you pass it.
@export var finish: int = 80
## How many tiles below the start the finish line's floor is.
@export var finish_floor: int = 0
## The skip's gap, from edge to edge in tiles. Landing it plays its own chord.
@export var skip: Vector2 = Vector2.ZERO
## How many tiles lower the skip's far side may be.
@export var skip_drop: float = 1.0
## Past this tile, dropping is the way down to the finish, so it doesn't count as a miss. 0 if there isn't one.
@export var way_down: float = 0.0
@export_group("Light (trial)")
## How many notes of light a miss costs you. Your light never drops below your own lantern.
@export var miss_cost: int = 2
## Land this many tiles below the top route and it's a miss. Stepping off a rock or onto the shelf isn't.
@export var miss_depth: float = 3.0

@export_group("Tiers (tiles, 0 for a course without them)")
## Get this far along the top and you've tried the top, whatever happens next. It's a spot on the course,
## not a lantern, so moving lanterns around never changes what the label means.
@export var tunnel_in: float = 0.0
## Where the middle tier stops running underneath. Any drop from the top after this is still the top route:
## the hook under the last bridge, and the way down to the finish.
@export var top_ends: float = 0.0
## Land below this and you're on the bottom tier. The finish's own floor has to be above it.
@export var bottom_depth: float = 0.0

## Fixed steps since your first move.
var steps: int = 0
var running: bool = false
var finished: bool = false
## What this run earned. NONE until you reach the gate.
var medal: CourseData.Medal = CourseData.Medal.NONE
## All three stay true for the rest of the run, so where you are at the finish can't change your route.
var _past_tunnel: bool = false
var _lost_top: bool = false
var _lost_middle: bool = false
## True if the dark switch was flipped mid-run. Such a run sets no best.
var _mixed: bool = false
var _was_dark: bool = false
## The lanterns you have to reach, from left to right. Each one plays its note from data.notes.
var _tune: Array[Lantern] = []
var _gate: Gate
## The fade or the end screen, waiting for the gate to finish performing.
var _next: Callable

@onready var _player: Player = $Player
@onready var _camera: FollowCamera = $Camera
@onready var _dark: Dark = $Dark
@onready var _hud: CanvasLayer = $Hud
@onready var _label: Label = $Hud/Time
@onready var _end: EndScreen = $EndScreen
## Only courses with a bridge of light have one. The Fork has a second, near the finish.
@onready var _bridge: LightBridge = get_node_or_null("Bridge") as LightBridge
@onready var _last_bridge: LightBridge = get_node_or_null("LastBridge") as LightBridge
## Only courses whose gate plays your run back have one.
@onready var _gate_show: GateShow = get_node_or_null("GateShow") as GateShow
## Only a course where your best run lights the dark has one.
@onready var _guide: Guide = get_node_or_null("Guide") as Guide
@onready var _start: Vector2 = _player.position
@onready var _miss_drop: float = _player.miss_drop
@onready var _half_height: float = (_player.get_node("Shape") as CollisionShape2D).shape.get_rect().size.y / 2.0


func _ready() -> void:
	add_to_group(GROUP)
	process_physics_priority = 5  # after the player has moved
	_player.landed.connect(_on_landed)
	_player.lantern_lit.connect(func(_note: int) -> void: _set_light(_player.light + 1))
	if _bridge != null:
		_bridge.opened.connect(Sfx.play.bind("skip"))
	_end.go_again.connect(_restart)
	if not Run.joined or data == Run.COURSES.back():
		_end.prepare()
	_write_tune()
	_build_gate()
	if _gate_show != null:
		var bridges: Array[LightBridge] = []
		for bridge: LightBridge in [_bridge, _last_bridge]:
			if bridge != null:
				bridges.append(bridge)
		_gate_show.cast(_player, _camera, _dark, _gate, _tune, bridges, get_node_or_null("Crumble") as Crumble)
		_gate_show.over.connect(func() -> void: _next.call())
	_was_dark = _dark.on
	_player.hands_off = Fade.busy
	_call_guide()
	_show()


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		_restart()
		return
	if _dark.on != _was_dark:
		_was_dark = _dark.on
		_mixed = running
	# The runner waits, frozen, until the fade is over.
	_player.hands_off = finished or Fade.busy
	# Only a run or a jump is a move. Settling onto the floor when the course loads isn't.
	var moved: bool = not is_zero_approx(_player.velocity.x) or _player.velocity.y < 0.0
	if not running and not finished and moved:
		running = true
		if _is_first():
			Run.begin()
		if _gate_show != null:
			_gate_show.begin()
	if running:
		steps += 1
		_follow_route()
		# No falling whoosh on the way down to the finish: you haven't lost anything.
		_player.miss_drop = INF if _past_the_top() or _going_down() else _miss_drop
		_pay_for_bridge()
		if _gate_show != null:
			_gate_show.record(delta)
		if _guide != null:
			_guide.record(_player)
		if _player.position.x >= finish * TILE:
			running = false
			finished = true
			_finish()
	if _guide != null and not finished:
		_guide.follow(steps, _dark.on)
	_show()


## Your best run so far waits at the start line, ready to go when you do.
func _call_guide() -> void:
	if _guide != null:
		_guide.prepare(data)
		_dark.guided = _guide.leads()


func _follow_route() -> void:
	if top_ends <= 0.0:
		return
	if not _lost_top and _player.position.x >= tunnel_in * TILE and _player.position.y < miss_depth * TILE:
		_past_tunnel = true


## Walking across a bridge that spends light puts yours out, and the last bridge goes dark with it. It asks
## where your feet are standing, so jumping over the bridge always keeps your light.
func _pay_for_bridge() -> void:
	if _bridge == null or not _bridge.spends_light or _bridge.spent:
		return
	if _player.is_on_floor() and _bridge.holds(_feet()):
		_bridge.spend()
		_player.light = 0
		if _last_bridge != null:
			_last_bridge.close()
		_play_big("spent")


func _feet() -> Vector2:
	return _player.position + Vector2(0.0, _half_height)


func _past_the_top() -> bool:
	return top_ends > 0.0 and not _lost_top and _player.position.x >= top_ends * TILE


func _going_down() -> bool:
	return way_down > 0.0 and _player.position.x >= way_down * TILE


## Your route so far. Checked in the Brief's order, so having tried the top beats the middle.
func route() -> Route:
	if top_ends <= 0.0:
		return Route.NONE
	if not _lost_top:
		return Route.FAST
	if _past_tunnel:
		return Route.TRIED_THE_TOP
	return Route.SAFE if _lost_middle else Route.MIDDLE


static func route_name(way: Route) -> String:
	return "" if way == Route.NONE else (Route.keys()[way] as String).capitalize().to_lower()


func _write_tune() -> void:
	for node: Node in $Lanterns.get_children():
		var lantern := node as Lantern
		if lantern != null and not lantern.steady:
			_tune.append(lantern)
	_tune.sort_custom(func(a: Lantern, b: Lantern) -> bool: return a.position.x < b.position.x)
	for i: int in mini(_tune.size(), data.notes.size()):
		_tune[i].note = data.notes[i]


## First in line among the children, so it's drawn behind the rock and the runner.
func _build_gate() -> void:
	_gate = Gate.new()
	_gate.position = Vector2(finish, finish_floor) * TILE
	add_child(_gate)
	move_child(_gate, 0)


func _finish() -> void:
	_gate.light_up()
	medal = data.medal_for(seconds())
	_player.hands_off = true
	_hud.hide()
	var best: int = Run.best(data, _dark.on)
	var beaten: bool = not _mixed and Run.finish_course(data, _dark.on, steps)
	if _guide != null:
		_guide.finish(not _mixed and not _dark.on)
	if not Run.joined:
		_next = _end.show_run.bind([data] as Array[CourseData], [steps] as Array[int], [beaten] as Array[bool], best, not _mixed, _dark.on, route_name(route()))
	else:
		Run.add_split(steps, _dark.on, not _mixed, beaten)
		if Run.is_over():
			best = Run.best_so_far()
			beaten = Run.finish_run()
			_next = _end.show_run.bind(Run.COURSES, Run.splits, Run.beaten, best, Run.counts, _dark.on, route_name(route()))
		else:
			_next = Fade.to_next_course.bind(data.title if beaten else "", _gate_show == null)
	Sfx.play("new_best" if beaten else "finish")
	if _gate_show != null:
		_gate_show.perform()
		return
	_next.call()
	if not _tune.is_empty() and _tune.all(func(lantern: Lantern) -> bool: return lantern.lit):
		Sfx.play("whole_tune")


## You landed the skip if you left the floor on one side of its gap and came down on the far side.
func _on_landed(from: Vector2) -> void:
	if from.y < miss_depth * TILE and _player.position.y > miss_depth * TILE and not _past_the_top() and not _going_down():
		_lost_top = true
		_set_light(_player.light - miss_cost)
	if bottom_depth > 0.0 and _player.position.y > bottom_depth * TILE:
		_lost_middle = true
	if _bridge != null and _bridge.is_open and (not _bridge.spends_light or _bridge.spent or _bridge.holds(_feet())):
		return  # the bridge caught you, or would have for free, so it wasn't a gamble
	var middle: float = (skip.x + skip.y) / 2.0 * TILE
	var across: bool = skip.y > skip.x and from.x < middle and _player.position.x > middle
	# Only from the top route: a jump along the floor underneath crosses the same tiles, and isn't the skip.
	# The far side is never higher than the near one, so climbing up out of the hook isn't either.
	var from_top: bool = from.y < miss_depth * TILE and _player.position.y >= from.y - 1.0
	if across and from_top and _player.position.y <= from.y + skip_drop * TILE + 1.0:
		_play_big("skip")


## A sound big enough to hear again when the gate plays your run back.
func _play_big(sound: String) -> void:
	Sfx.play(sound)
	if _gate_show != null:
		_gate_show.remember(sound)


## Each note grows your light and a miss shrinks it. Enough of it turns the bridge solid.
func _set_light(light: int) -> void:
	_player.light = maxi(light, 0)
	for bridge: LightBridge in [_bridge, _last_bridge]:
		if bridge != null and not bridge.spent:
			bridge.feed(_player.light)


## Where the gate's flame is on the screen right now, and where the lantern in your hand is. The flame leaps from
## one to the other between courses.
func gate_light() -> Vector2:
	return _gate.get_global_transform_with_canvas() * Vector2(0.0, -_gate.lantern_height)


func runner_light() -> Vector2:
	return _player.get_global_transform_with_canvas() * Guide.HAND


func seconds() -> float:
	return Run.in_seconds(steps)


## True where a run begins: on the first course, or on a course opened on its own.
func _is_first() -> bool:
	return not Run.joined or data == Run.COURSES[0]


## Restarting always means the whole run, so a later course sends you back to the first one.
func _restart() -> void:
	Fade.stop()
	if _gate_show != null:
		_gate_show.stop()
	if not _is_first():
		Run.reset()
		get_tree().change_scene_to_file(Run.COURSES[0].scene)
		return
	steps = 0
	running = false
	finished = false
	medal = CourseData.Medal.NONE
	_mixed = false
	_past_tunnel = false
	_lost_top = false
	_lost_middle = false
	_player.miss_drop = _miss_drop
	Run.reset()
	_end.put_away()
	_hud.show()
	_player.hands_off = false
	_player.place(_start)
	_camera.snap()
	_dark.reset()
	get_tree().call_group("lanterns", "put_out")
	get_tree().call_group(Crumble.GROUP, "regrow")
	_player.light = 0
	for bridge: LightBridge in [_bridge, _last_bridge]:
		if bridge != null:
			bridge.close()
	_call_guide()
	_show()


func _show() -> void:
	var text: String = "%s   %.2f" % [data.title, seconds()]
	if _dark.on:
		text += "   dark"
	var best: int = Run.best(data, _dark.on)
	if best != -1:
		text += "   best %.2f" % Run.in_seconds(best)
	if not _is_first():
		text += "   run %.2f" % Run.in_seconds(Run.sum(Run.splits) + steps)
	_label.text = text
