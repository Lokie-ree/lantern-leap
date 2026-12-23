@tool
class_name Piece
extends Node2D
## One obstacle, built once, timed on its own, then reused in the courses.
## Each piece is its own scene, like a React component you try out alone before putting it in a page.
##
## The clock runs from the start post (x = 0) to the finish post (x = length). Before the start post
## there's a run-up, so you cross it at full speed.

const TILE: float = 16.0

@export var title: String = "Piece"
@export_group("Size (tiles)")
## Flat ground before the start post.
@export var run_up: int = 10
## From the start post to the finish post.
@export var length: int = 20:
	set(value):
		length = value
		queue_redraw()
## Fall this far below the floor and you go back to the run-up.
@export var miss_depth: int = 6
@export_group("Posts")
@export var post_color: Color = Color(0.32, 0.39, 0.5, 0.6)


## Where the runner stands to try this piece, in the parent's coordinates.
func start_position() -> Vector2:
	return position + Vector2((1.0 - run_up) * TILE, -12.0)


## How far a point is past the start post, in tiles.
func tiles_in(world_x: float) -> float:
	return (world_x - position.x) / TILE


## Seconds this would take on flat ground at top speed. The gap between this and your time is
## what the piece cost you.
func flat_seconds(top_speed: float) -> float:
	return length / top_speed


func _draw() -> void:
	for x: float in [0.0, length * TILE]:
		draw_rect(Rect2(x - 1.0, -3.0 * TILE, 2.0, 3.0 * TILE), post_color)
