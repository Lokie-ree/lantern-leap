@tool
class_name Lantern
extends Area2D
## A lantern hanging along a route. Steady ones light the safe way all the time. The others mark the
## fast way: unlit until you pass, then they stay lit, so your trail shows how far you got.
##
## An Area2D notices bodies entering it but never blocks them, like Roblox's Touched on a part with
## CanCollide off.

const TILE: float = 16.0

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
@export_group("Passing it (tiles)")
## You light it anywhere inside this box around it.
@export var pass_size: Vector2 = Vector2(1.0, 8.0)

var lit: bool = false
var _dark: bool = false
var _light: PointLight2D


func _ready() -> void:
	# Drawn at full brightness even in the dark, so an unlit lantern still shows the way.
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded
	if Engine.is_editor_hint():
		return
	add_to_group("lanterns")
	add_to_group(Dark.LIGHTS)
	_light = Dark.make_light(cool if steady else warm, 0.8)
	_light.texture_scale = reach * TILE * 2.0 / Dark.TEXTURE_SIZE
	add_child(_light)
	var box := RectangleShape2D.new()
	box.size = pass_size * TILE
	var shape := CollisionShape2D.new()
	shape.shape = box
	add_child(shape)
	body_entered.connect(_on_body_entered)
	put_out()


func _on_body_entered(body: Node2D) -> void:
	if body is Player and not steady:
		lit = true
		_refresh()


## For a fresh run.
func put_out() -> void:
	lit = steady
	_refresh()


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
			draw_circle(Vector2.ZERO, 22.0 * (1.0 - ring * 0.22), Color(color, 0.05))
	draw_rect(Rect2(-3.0, -4.0, 6.0, 8.0), color)
