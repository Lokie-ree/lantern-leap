@tool
class_name Block
extends StaticBody2D
## A rectangle of rock for the test room, measured in whole tiles from its top left corner.
## The collision shape is made from the same size, so what you see is what you hit.
## Real courses get painted with a TileMapLayer instead.

const TILE: float = 16.0

@export var tiles: Vector2i = Vector2i(4, 1):
	set(value):
		tiles = value
		queue_redraw()
@export var rock: Color = Color(0.13, 0.16, 0.22)
@export var seam: Color = Color(0.1, 0.125, 0.175)
@export var edge: Color = Color(0.32, 0.39, 0.5)


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var box := RectangleShape2D.new()
	box.size = Vector2(tiles) * TILE
	var shape := CollisionShape2D.new()
	shape.shape = box
	shape.position = box.size / 2.0
	add_child(shape)


func _draw() -> void:
	var size: Vector2 = Vector2(tiles) * TILE
	draw_rect(Rect2(Vector2.ZERO, size), rock)
	# One-pixel seams on the tile grid, so you can count tiles and spot any blur.
	for x: int in range(1, tiles.x):
		draw_rect(Rect2(x * TILE, 0, 1, size.y), seam)
	for y: int in range(1, tiles.y):
		draw_rect(Rect2(0, y * TILE, size.x, 1), seam)
	draw_rect(Rect2(0, 0, size.x, 2), edge)
