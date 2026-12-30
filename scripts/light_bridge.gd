@tool
class_name LightBridge
extends StaticBody2D
## A bridge you can always see but can only stand on once your light is strong enough. Each lamp under
## it is one note, and it turns solid when the last lamp lights.
##
## A StaticBody2D is rock that never moves. Turning its CollisionShape2D off makes it a picture you
## fall through, like CanCollide in Roblox.

const TILE: float = 16.0
## Drawn by tools/make_light_bridge.gd. The slabs have a row for each state: ghost, lit and ember.
const SLABS: Texture2D = preload("res://art/light_bridge.png")
const LAMPS: Texture2D = preload("res://art/bridge_lamps.png")
const GLOW: Texture2D = preload("res://art/glow.png")
const SLAB: Vector2 = Vector2(16.0, 8.0)
const LAMP: Vector2 = Vector2(5.0, 7.0)

signal opened

@export_group("Shape (tiles)")
## How far it reaches to the right.
@export var length: float = 10.0:
	set(value):
		length = value
		queue_redraw()
@export var thickness: float = 0.5
@export_group("Light")
## How much light it takes: one for each lantern you've lit.
@export var need: int = 5:
	set(value):
		need = value
		queue_redraw()
## Crossing it takes all your light, so there's none left for the next bridge. A trial on the Fork.
@export var spends_light: bool = false
## How far onto the near end you can step before it counts as crossing, in tiles. It leaves room for a
## late jump off the edge.
@export var grace_near: float = 1.25
## The same at the far end, for a jump that only just clips it.
@export var grace_far: float = 1.0
@export_group("Look")
@export var warm: Color = Color(1.0, 0.72, 0.3)
## The ghost's color with no lamps lit. It warms up with every one.
@export var cold: Color = Color(0.45, 0.54, 0.72)
@export var string_color: Color = Color(0.33, 0.4, 0.54)
## How far the string of lamps sags in the middle, in pixels.
@export var sag: float = 9.0
@export var flare_time: float = 0.6
## How far its light reaches in the dark, in tiles, once it's solid.
@export var reach: float = 7.0
@export_subgroup("Shimmer")
## Once it's solid, a wave of light runs along it: how bright, how many tiles long, and tiles per second.
@export_range(0.0, 1.0, 0.05) var shimmer: float = 0.25
@export var shimmer_length: float = 6.0
@export var shimmer_speed: float = 5.0

var is_open: bool = false
## True once you've crossed it and paid with your light.
var spent: bool = false
var _light: int = 0
var _dark: bool = false
var _glow: PointLight2D
var _shape: CollisionShape2D
var _flaring: Tween
## 1 the moment it turns solid, then fading to 0.
var _flare: float = 0.0
## Seconds, for the shimmer. It only changes the picture, so it doesn't need to count fixed steps.
var _time: float = 0.0


func _ready() -> void:
	# Full brightness even in the dark, so you can see where it is from the start.
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded
	if Engine.is_editor_hint():
		return
	add_to_group(Dark.LIGHTS)
	var box := RectangleShape2D.new()
	box.size = Vector2(length, thickness) * TILE
	_shape = CollisionShape2D.new()
	_shape.shape = box
	_shape.position = box.size / 2.0
	_shape.disabled = true
	add_child(_shape)
	_glow = Dark.make_light(warm, 0.8)
	_glow.position = _shape.position
	_glow.texture_scale = reach * TILE * 2.0 / Dark.TEXTURE_SIZE
	_glow.enabled = false
	add_child(_glow)


func _process(delta: float) -> void:
	if is_open and not spent:
		_time += delta
		queue_redraw()


## Call this whenever the runner's light changes. Once solid, it stays solid for the rest of the run.
func feed(light: int) -> void:
	_light = light
	if light >= need and not is_open:
		is_open = true
		_flaring = create_tween()
		_flaring.tween_method(_set_flare, 1.0, 0.0, flare_time)
		opened.emit()
	_refresh()


## Everything about it that a replay has to copy: its light, and whether it's solid or spent.
func state() -> Array:
	return [_light, is_open, spent]


## True if a runner whose feet are here has gone far enough onto the bridge to be crossing it.
func holds(feet: Vector2) -> bool:
	var along: float = (feet.x - global_position.x) / TILE
	return is_open and absf(feet.y - global_position.y) < 2.0 and along > grace_near and along < length - grace_far


## It keeps holding you, but its lamps go out and it fades to an ember.
func spend() -> void:
	spent = true
	_light = 0
	_refresh()


## For a fresh run, or once your light is gone.
func close() -> void:
	is_open = false
	spent = false
	_light = 0
	if _flaring != null:
		_flaring.kill()
	_flare = 0.0
	_refresh()


func set_dark(dark: bool) -> void:
	_dark = dark
	_refresh()


func _refresh() -> void:
	# Physics may be busy when a lantern lights, so the shape changes at the end of the step.
	_shape.set_deferred("disabled", not is_open)
	_glow.enabled = _dark and is_open
	_glow.energy = 0.25 if spent else 0.8
	queue_redraw()


func _set_flare(value: float) -> void:
	_flare = value
	queue_redraw()


func _draw() -> void:
	_draw_string()
	var glows: bool = is_open and not spent
	if glows:
		# One wide, soft glow behind the whole deck.
		var spread := Vector2(TILE, TILE * 1.5) * (1.0 + _flare)
		var deck := Rect2(Vector2.ZERO, Vector2(length * TILE, SLAB.y))
		draw_texture_rect(GLOW, deck.grow_individual(spread.x, spread.y, spread.x, spread.y), false, Color(warm, 0.35 + 0.4 * _flare))
	@warning_ignore("integer_division")
	var versions: int = SLABS.get_width() / int(SLAB.x)
	var row: float = 2.0 if spent else (1.0 if is_open else 0.0)
	for i: int in ceili(length):
		var at := Rect2(Vector2(i * SLAB.x, 0.0), SLAB)
		var part := Rect2(Vector2(i % versions * SLAB.x, row * SLAB.y), SLAB)
		# The ghost fills with warmth from the near end, one lamp's share at a time.
		var warmed: bool = (i + 0.5) / length < _light / float(need)
		var tint: Color = Color.WHITE if is_open else (warm if warmed else cold)
		draw_texture_rect_region(SLABS, at, part, tint)
		if glows:
			var wave: float = sin(TAU * (i / shimmer_length - _time * shimmer_speed / shimmer_length))
			var shine: float = maxf(shimmer * maxf(wave, 0.0), _flare)
			draw_rect(at, Color(1.0, 1.0, 1.0, shine))


## The lamps hang on a string under the deck. It's a parabola: 0 at both ends, and lowest in the middle.
func _string_y(along: float) -> float:
	return SLAB.y + 4.0 * sag * along * (1.0 - along)


func _draw_string() -> void:
	var width: int = int(length * TILE)
	for x: int in width:
		draw_rect(Rect2(x, roundf(_string_y(x / float(width))), 1.0, 1.0), string_color)
	for i: int in need:
		var along: float = (i + 0.5) / need
		var top := Vector2(roundf(along * width), roundf(_string_y(along)) + 1.0)
		var glows: bool = not spent and (is_open or i < _light)
		if glows:
			var middle: Vector2 = top + Vector2(0.5, 4.5)
			draw_texture_rect(GLOW, Rect2(middle - Vector2.ONE * 12.0, Vector2.ONE * 24.0), false, Color(warm, 0.5))
		var part := Rect2(Vector2(LAMP.x if glows else 0.0, 0.0), LAMP)
		draw_texture_rect_region(LAMPS, Rect2(top - Vector2(2.0, 0.0), LAMP), part)
