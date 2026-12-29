class_name TitleCave
extends PaintedCave
## The cave behind the title: the runner on one side, the gate on the other, and one unlit lantern between
## them. You can barely see any of it until the lantern catches.

@export_group("Light")
## What's left of the colors before the lantern lights. Dim enough that the rock melts into the background.
@export var ambient: Color = Color(0.24, 0.25, 0.32)
## What's left of them once it's lit, and how many seconds the cave takes to get there.
@export var ambient_lit: Color = Color(0.85, 0.82, 0.86)
@export var wake_time: float = 1.2
## How far the lantern's light reaches, in tiles.
@export var reach: float = 19.0

var _lantern: Lantern


## _init runs before the scene's own values are filled in, so these are only defaults, like a constructor's.
func _init() -> void:
	runner_x = -10.5
	gate_x = 11.0


func _ready() -> void:
	layer = -1
	_build()
	_dim.color = ambient
	_lantern = Lantern.new()
	_lantern.reach = reach
	_lantern.monitoring = false  # there's nobody here to run past it
	add_child(_lantern)
	_lantern.set_dark(true)
	_keep_lights_in()


## Fits the cave to the screen: the floor along the bottom, and the lantern in the gap the title left for it.
func arrange(screen: Vector2, lantern_at: Vector2) -> void:
	_arrange_floor(screen)
	_lantern.position = lantern_at.round()


func light() -> void:
	_lantern.catch_fire()
	create_tween().tween_property(_dim, "color", ambient_lit, wake_time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
