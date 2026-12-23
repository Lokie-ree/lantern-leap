@tool
class_name Lantern
extends Area2D
## A lantern hanging along a route. Steady ones light the safe way all the time. The others mark the
## fast way: unlit until you pass, then they stay lit, so your trail shows how far you got.
##
## An Area2D notices bodies entering it but never blocks them, like Roblox's Touched on a part with
## CanCollide off.

const TILE: float = 16.0
## How strong its light is in the dark.
const LIGHT: float = 0.8

@export var steady: bool = false:
	set(value):
		steady = value
		queue_redraw()
@export_group("Look")
@export var warm: Color = Color(1.0, 0.72, 0.3)
@export var cool: Color = Color(0.56, 0.66, 0.83)
@export var unlit: Color = Color(0.23, 0.26, 0.35)
## How far its light reaches in the dark, in tiles.
@export var reach: float = 5.0
@export_group("Flare (the moment you light it)")
@export var flare_time: float = 0.6
## How far the ring spreads, in pixels.
@export var flare_ring: float = 34.0
@export var sparks: int = 10
@export_group("Passing it (tiles)")
## You light it anywhere inside this box around it.
@export var pass_size: Vector2 = Vector2(1.0, 8.0)
## Only lights if the floor you came from is above it, so climbing past from below leaves it quiet.
@export var from_above: bool = false

var lit: bool = false
## Its place in the course's tune, counted from 1. 0 means it has none, as in the piece gym.
var note: int = 0
var _dark: bool = false
var _light: PointLight2D
var _sparks: CPUParticles2D
var _flaring: Tween
## 1 the moment it lights, then fading to 0.
var _flare: float = 0.0


func _ready() -> void:
	# Drawn at full brightness even in the dark, so an unlit lantern still shows the way.
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded
	if Engine.is_editor_hint():
		return
	add_to_group("lanterns")
	add_to_group(Dark.LIGHTS)
	_light = Dark.make_light(cool if steady else warm, LIGHT)
	_light.texture_scale = reach * TILE * 2.0 / Dark.TEXTURE_SIZE
	add_child(_light)
	if not steady:
		_make_sparks()
	var box := RectangleShape2D.new()
	box.size = pass_size * TILE
	var shape := CollisionShape2D.new()
	shape.shape = box
	add_child(shape)
	body_entered.connect(_on_body_entered)
	put_out()


func _on_body_entered(body: Node2D) -> void:
	# Steady ones are always lit, so this only happens once per run, on the fast way.
	if body is Player and not lit:
		if from_above and (body as Player).last_floor().y > position.y:
			return
		lit = true
		_refresh()
		_sparks.restart()
		_flaring = create_tween()
		_flaring.tween_method(_set_flare, 1.0, 0.0, flare_time)
		(body as Player).lantern_lit.emit(note)


## For a fresh run.
func put_out() -> void:
	lit = steady
	if _flaring != null:
		_flaring.kill()
	_set_flare(0.0)
	_refresh()


func _set_flare(value: float) -> void:
	_flare = value
	_light.energy = LIGHT * (1.0 + 1.5 * _flare)
	queue_redraw()


func _make_sparks() -> void:
	_sparks = CPUParticles2D.new()
	_sparks.material = material
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.explosiveness = 0.95
	_sparks.amount = sparks
	_sparks.lifetime = flare_time
	_sparks.direction = Vector2.UP
	_sparks.spread = 70.0
	_sparks.initial_velocity_min = 25.0
	_sparks.initial_velocity_max = 70.0
	_sparks.gravity = Vector2(0.0, 120.0)
	_sparks.scale_amount_min = 1.0
	_sparks.scale_amount_max = 2.0
	var fade := Gradient.new()
	fade.set_color(0, warm)
	fade.set_color(1, Color(warm, 0.0))
	_sparks.color_ramp = fade
	add_child(_sparks)


func set_dark(dark: bool) -> void:
	_dark = dark
	_refresh()


func _refresh() -> void:
	_light.enabled = _dark and lit
	queue_redraw()


func _draw() -> void:
	var glows: bool = lit or steady
	var color: Color = unlit if not glows else (cool if steady else warm)
	if glows:
		for ring: int in 4:
			draw_circle(Vector2.ZERO, 22.0 * (1.0 + 0.6 * _flare) * (1.0 - ring * 0.22), Color(color, 0.05 + 0.08 * _flare))
	if _flare > 0.0:
		draw_arc(Vector2.ZERO, lerpf(flare_ring, 6.0, _flare), 0.0, TAU, 40, Color(color, 0.7 * _flare), 1.5, true)
	draw_rect(Rect2(-3.0, -4.0, 6.0, 8.0), color.lerp(Color.WHITE, _flare))
