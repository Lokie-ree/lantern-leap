class_name WarmUp
extends Node2D
## Gets the graphics card ready for the dark while the title is loading, so the first switch doesn't stutter.
##
## The graphics card needs a small program, called a shader, for each kind of drawing. Godot only builds one
## the first time it's needed, and in a browser that can freeze the game for a third of a second. So this
## draws one see-through speck of every kind, with and without a light on it, then deletes itself. It's like
## preloading a lazy component in React before anyone clicks.

## How many frames to keep drawing. The first one builds everything, and the rest are to be safe.
const FRAMES: int = 3
const CLEAR := Color(0.0, 0.0, 0.0, 0.0)
## Only specks on this layer are lit, so the title never flashes.
const LIT_LAYER: int = 1 << 19

## Godot throws a shader away once nothing uses it. "static" keeps this one for as long as the game runs.
static var _unshaded: CanvasItemMaterial

var _frames_left: int = FRAMES


func _ready() -> void:
	var light: PointLight2D = Dark.make_light(Color.WHITE, 1.0)
	light.range_item_cull_mask = LIT_LAYER
	add_child(light)
	if _unshaded == null:
		_unshaded = CanvasItemMaterial.new()
		_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for look: CanvasItemMaterial in [null, _unshaded] as Array[CanvasItemMaterial]:
		for layer: int in [1, LIT_LAYER] as Array[int]:
			var speck := Node2D.new()
			speck.material = look
			speck.light_mask = layer
			speck.draw.connect(_draw_speck.bind(speck))
			add_child(speck)


func _process(_delta: float) -> void:
	_frames_left -= 1
	if _frames_left < 0:
		queue_free()


## The three kinds of drawing in the game: pictures and tiles, shapes, and particles.
func _draw_speck(speck: Node2D) -> void:
	speck.draw_rect(Rect2(0.0, 0.0, 2.0, 2.0), CLEAR)
	speck.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(2.0, 0.0), Vector2(0.0, 2.0)]), CLEAR)
	var particles := MultiMesh.new()
	particles.transform_format = MultiMesh.TRANSFORM_2D
	particles.use_colors = true
	particles.mesh = QuadMesh.new()
	particles.instance_count = 1
	particles.set_instance_transform_2d(0, Transform2D.IDENTITY)
	particles.set_instance_color(0, CLEAR)
	speck.draw_multimesh(particles, null)
	speck.set_meta("particles", particles)  # keeps it from being thrown away before it's drawn
