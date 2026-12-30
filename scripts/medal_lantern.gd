class_name MedalLantern
extends Control
## A course's medal, shown as a lantern: the better the medal, the brighter it burns. No medal leaves it unlit.
##
## It hangs from a chain that fades out above it, or runs off the top of the screen.
##
## A Control can draw itself, like a small <canvas> that still takes its place in the layout.

## The same pictures the courses use: unlit, then the warm flame's, then the steady cool one.
const PICTURES: Texture2D = Lantern.PICTURES
const PICTURE_SIZE: Vector2 = Lantern.PICTURE_SIZE
const CHAIN: Texture2D = Lantern.CHAIN
## Where the chain meets the lantern, in the picture's own pixels.
const RING: Vector2 = Vector2(4.0, 0.0)

## Each pixel of the picture is this many pixels here.
@export var zoom: float = 2.0
## How far the glow spreads, in pixels.
@export var glow: float = 44.0
## Pictures of the flame per second.
@export var flicker: float = 9.0
@export_group("Colors")
@export var gold: Color = Color(1.0, 0.72, 0.3)
@export var silver: Color = Color(0.75, 0.8, 0.9)
@export var bronze: Color = Color(0.8, 0.42, 0.24)
@export_group("Glow strength")
@export_range(0.0, 1.0, 0.05) var gold_glow: float = 0.6
@export_range(0.0, 1.0, 0.05) var silver_glow: float = 0.4
@export_range(0.0, 1.0, 0.05) var bronze_glow: float = 0.25

var medal: CourseData.Medal = CourseData.Medal.NONE:
	set(value):
		medal = value
		burn = 1.0
## How much of its flame is left. At 0 it's out, whatever its medal.
var burn: float = 1.0:
	set(value):
		burn = value
		queue_redraw()

var _picture: int = 0


func _process(_delta: float) -> void:
	if medal != CourseData.Medal.GOLD and medal != CourseData.Medal.BRONZE:
		return
	# Each one starts from its own place, so they don't flicker together.
	var now: int = posmod(int(Time.get_ticks_msec() / 1000.0 * flicker + global_position.x), _last() - 1)
	if now != _picture:
		_picture = now
		queue_redraw()


## The color of its light, or clear if there's no medal.
func light_color() -> Color:
	match medal:
		CourseData.Medal.GOLD:
			return gold
		CourseData.Medal.SILVER:
			return silver
		CourseData.Medal.BRONZE:
			return bronze
	return Color.TRANSPARENT


## The flame dies. Setting the medal again lights it.
func put_out(seconds: float) -> void:
	create_tween().tween_property(self, "burn", 0.0, seconds)


func _last() -> int:
	return roundi(PICTURES.get_width() / PICTURE_SIZE.x) - 1


func _draw() -> void:
	var picture: int = 0
	var tint: Color = Color.WHITE
	match medal if burn > 0.0 else CourseData.Medal.NONE:
		CourseData.Medal.GOLD:
			_draw_glow(gold, gold_glow)
			picture = 1 + _picture
		CourseData.Medal.SILVER:
			_draw_glow(silver, silver_glow)
			picture = _last()
		CourseData.Medal.BRONZE:
			_draw_glow(bronze, bronze_glow)
			picture = 1 + _picture
			tint = Color(0.8, 0.55, 0.5)
	var box: Vector2 = PICTURE_SIZE * zoom
	var part := Rect2(Vector2(picture * PICTURE_SIZE.x, 0.0), PICTURE_SIZE)
	var corner: Vector2 = ((size - box) / 2.0).round()
	var links: Vector2 = CHAIN.get_size() * zoom
	draw_texture_rect(CHAIN, Rect2(corner + RING * zoom - Vector2(0.0, links.y), links), false)
	draw_texture_rect_region(PICTURES, Rect2(corner, box), part, tint)


func _draw_glow(color: Color, strength: float) -> void:
	draw_texture_rect(Lantern.GLOW, Rect2(size / 2.0 - Vector2.ONE * glow, Vector2.ONE * glow * 2.0), false, Color(color, strength * burn))
