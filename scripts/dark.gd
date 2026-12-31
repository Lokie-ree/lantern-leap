class_name Dark
extends Node2D
## The dark switch: a trial of "your speed is your light". Off, everything shows. On, you only see
## what your lantern reaches, and it reaches further the longer you keep running flat out.
##
## A CanvasModulate multiplies the color of everything in the room (like a CSS brightness filter on
## the whole page), and a PointLight2D adds light back around the runner.

## Everything that glows on its own listens for this through the "dark_lights" group.
const LIGHTS: StringName = &"dark_lights"
const TILE: float = 16.0
const TEXTURE_SIZE: int = 256
## Which things a light falls on, one bit each: the cave, and the runner. The runner has its own bit, set on its
## sprite in player.tscn, so a guide's strong light beside you doesn't bleach you white.
const CAVE: int = 1
const RUNNER: int = 2
## The background in the dark. It isn't dimmed with the rest, so it gets its own color. It matches unlit rock,
## or you'd see every gap as an outline.
const SKY := Color(0.0065, 0.009, 0.0155)

@export var target_path: NodePath
@export_group("The dark")
## What's left of the colors where no light reaches. Black hides everything.
@export var ambient: Color = Color(0.05, 0.055, 0.07)
@export_group("Your light (tiles, seconds)")
## How far you see standing still, or right after a bonk.
@export var reach_slow: float = 3.5
## How far you see once your light is full.
@export var reach_fast: float = 17.0
## How much further you see for each lantern you've lit, however slow you go.
@export var reach_per_note: float = 1.2
## Seconds of running flat out to fill your light. Longer than getting back to top speed, so a stop
## costs you more than the speed itself does.
@export var fill_time: float = 1.2
## Seconds for a full light to shrink away once you slow down.
@export var drain_time: float = 0.35
## The share of top speed that counts as running flat out.
@export_range(0.0, 1.0, 0.05) var flat_out: float = 0.95
@export var light_color: Color = Color(1.0, 0.86, 0.66)
## How far you see at the most while your best run guides you, however fast you go. The rest of the light is its.
@export var reach_guided: float = 5.0

@export_group("The gate's performance")
## What's left of the colors when the cave goes dim to play your run back. Brighter than the dark, so you can
## still make out the whole course.
@export var stage_dim: Color = Color(0.32, 0.35, 0.46)

## The one soft picture every light shares. A picture each made the bigger courses freeze for longer as they loaded.
static var _soft: GradientTexture2D

var on: bool = false
## 0 = just your lantern, 1 = the longest reach.
var fill: float = 0.0
## True while a Guide goes ahead of you with the big light.
var guided: bool = false

var _target: Player
var _modulate: CanvasModulate
var _light: PointLight2D


func _ready() -> void:
	add_to_group("dark_switch")
	_target = get_node(target_path) as Player
	process_physics_priority = 10  # after the player has moved
	_modulate = CanvasModulate.new()
	add_child(_modulate)
	_light = make_light(light_color, 1.25)
	add_child(_light)
	on = Run.lights_out
	_apply()


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("lights"):
		on = not on
		Run.lights_out = on
		_apply()
	if _target.speed_share() >= flat_out:
		fill = minf(fill + delta / fill_time, 1.0)
	else:
		fill = maxf(fill - delta / drain_time, 0.0)
	position = _target.position
	var most: float = reach_guided if guided else reach_fast
	var slow: float = minf(reach_slow + reach_per_note * _target.light, most)
	_light.texture_scale = lerpf(slow, most, smoothstep(0.0, 1.0, fill)) * TILE * 2.0 / TEXTURE_SIZE


func _exit_tree() -> void:
	on = false
	_apply()


## Back to a small light, for a fresh try.
func reset() -> void:
	fill = 0.0
	position = _target.position
	reset_physics_interpolation()


func _apply() -> void:
	_modulate.color = ambient if on else Color.WHITE
	_light.enabled = on
	RenderingServer.set_default_clear_color(sky(on))
	get_tree().call_group(LIGHTS, "set_dark", on)


## Part of the way from normal to a dim stage. A run in the dark is already darker than that, so it stays put.
func dim(share: float) -> void:
	if not on:
		_modulate.color = Color.WHITE.lerp(stage_dim, share)


## On a dim stage, lanterns throw their light on the rock as they do in the dark.
func stage_lights(lit: bool) -> void:
	get_tree().call_group(LIGHTS, "set_dark", lit or on)


## The color behind everything, with the lights out or on.
static func sky(dark: bool) -> Color:
	return SKY if dark else ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")


## A soft round light.
static func make_light(color: Color, energy: float) -> PointLight2D:
	if _soft == null:
		_soft = _make_soft()
	var light := PointLight2D.new()
	light.texture = _soft
	light.color = color
	light.energy = energy
	light.range_item_cull_mask = CAVE | RUNNER
	return light


## Its texture is a gradient made in code, so there's no image file.
static func _make_soft() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(0.55, 0.55, 0.55), Color.BLACK])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = TEXTURE_SIZE
	texture.height = TEXTURE_SIZE
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture
