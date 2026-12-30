class_name Gate
extends Node2D
## The gate at the end of a course. Its lantern stays dark until you run through, then it catches.
## It's only a picture: scripts/course.gd decides when you've finished, at the gate's middle.

## Drawn by tools/make_gate.gd.
const ARCH: Texture2D = preload("res://art/gate.png")

## How high the lantern hangs above the floor, in pixels.
@export var lantern_height: float = 43.0
## How far its glow spreads, in pixels. Wider than the others, to fill the arch.
@export var lantern_glow: float = 46.0

var _lantern: Lantern


func _ready() -> void:
	_lantern = Lantern.new()
	_lantern.position = Vector2(0.0, -lantern_height)
	_lantern.glow = lantern_glow
	_lantern.chain = false
	# It never notices you by itself, so it can't add to your light or play a note.
	_lantern.monitoring = false
	add_child(_lantern)


## Restarting puts it out again, along with every other lantern.
func light_up() -> void:
	_lantern.catch_fire()


## Lit, and lighting up the arch around it too. Only the end screen asks for this.
func shine() -> void:
	_lantern.set_dark(true)
	_lantern.catch_fire()


## Out again, for a cave nobody has run through yet.
func go_dark() -> void:
	_lantern.put_out()


func _draw() -> void:
	draw_texture(ARCH, Vector2(-ARCH.get_width() / 2.0, -ARCH.get_height()))
