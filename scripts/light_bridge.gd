@tool
class_name LightBridge
extends StaticBody2D
## A bridge you can always see but can only stand on once your light is strong enough. Each lamp under
## it is one note, and it turns solid when the last lamp lights.
##
## A StaticBody2D is rock that never moves. Turning its CollisionShape2D off makes it a picture you
## fall through, like CanCollide in Roblox.

const TILE: float = 16.0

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
@export var unlit: Color = Color(0.23, 0.26, 0.35)
@export var flare_time: float = 0.6
## How far its light reaches in the dark, in tiles, once it's solid.
@export var reach: float = 7.0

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


## Call this whenever the runner's light changes. Once solid, it stays solid for the rest of the run.
func feed(light: int) -> void:
	_light = light
	if light >= need and not is_open:
		is_open = true
		_flaring = create_tween()
		_flaring.tween_method(_set_flare, 1.0, 0.0, flare_time)
		opened.emit()
	_refresh()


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
	var deck := Rect2(0.0, 0.0, length * TILE, thickness * TILE)
	if spent:
		draw_rect(deck, warm.lerp(unlit, 0.65))
	elif is_open:
		draw_rect(deck.grow(3.0), Color(warm, 0.12 + 0.3 * _flare))
		draw_rect(deck, warm.lerp(Color.WHITE, _flare))
	else:
		draw_rect(deck, Color(unlit, 0.25))
		draw_rect(deck.grow(-0.5), unlit, false, 1.0)
	for i: int in need:
		var at := Vector2((i + 0.5) * length * TILE / need, deck.size.y + 6.0)
		var glows: bool = not spent and (is_open or i < _light)
		if glows:
			draw_circle(at, 7.0, Color(warm, 0.15))
		draw_rect(Rect2(at - Vector2(2.0, 2.5), Vector2(4.0, 5.0)), warm if glows else unlit)
