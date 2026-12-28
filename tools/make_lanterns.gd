extends SceneTree
## Draws the lanterns on the courses, the chain they hang from, and the soft glow around them.
##
## The metal frame is typed out below as text, one letter per pixel, so you can redraw it by typing.
## The flame inside is worked out: it's widest at the bottom, narrows to a tip, and sin() sways the tip.
##
## To change the look, edit this file, then run it and import the new pictures:
## godot --headless --path . --script res://tools/make_lanterns.gd
## godot --headless --path . --import

const LANTERNS: String = "res://art/lanterns.png"
const CHAIN: String = "res://art/lantern_chain.png"
const GLOW: String = "res://art/glow.png"

## r is metal catching light, m is metal, d is metal in shadow, g is glass, and a dot is empty.
const SHAPE: Array[String] = [
	"....rmm....",
	"....r.d....",
	"....rmd....",
	"...rmmmd...",
	"..rmmmmmd..",
	".rmmmmmmmd.",
	"..rgggggd..",
	"..rgggggd..",
	"..rgggggd..",
	"..rgggggd..",
	"..rgggggd..",
	"..rgggggd..",
	".rmmmmmmmd.",
	"..ddddddd..",
]
## Where the glass starts, and its size.
const GLASS := Rect2i(3, 6, 5, 6)
const FLAME_PICTURES: int = 6

const METAL: Dictionary[String, Color] = {"r": Color("8496bb"), "m": Color("55658a"), "d": Color("38445f")}
const GLASS_UNLIT := Color("151d2e")
const GLASS_SHINE := Color("33405c")
## Each flame's glass, flame and core. The first is the one you light, the second is the steady one.
const WARM: Array[Color] = [Color("b86a22"), Color("ffb84d"), Color("fff0c4")]
const COOL: Array[Color] = [Color("3f578c"), Color("8fa8d4"), Color("e6eeff")]
## How much of the flame's color spills onto the metal.
const SPILL: float = 0.35

const CHAIN_LENGTH: int = 26
const GLOW_SIZE: int = 96


func _init() -> void:
	_draw_lanterns()
	_draw_chain()
	_draw_glow()
	quit()


## From left to right: unlit, every picture of the warm flame, then the steady cool one.
func _draw_lanterns() -> void:
	var width: int = SHAPE[0].length()
	var picture: Image = Image.create_empty(width * (FLAME_PICTURES + 2), SHAPE.size(), false, Image.FORMAT_RGBA8)
	_draw_one(picture, 0, [], 0.0)
	for i: int in FLAME_PICTURES:
		_draw_one(picture, (i + 1) * width, WARM, TAU * i / FLAME_PICTURES)
	_draw_one(picture, (FLAME_PICTURES + 1) * width, COOL, 0.0)
	picture.save_png(LANTERNS)


## An empty list of colors means it isn't lit.
func _draw_one(picture: Image, left: int, flame: Array[Color], angle: float) -> void:
	for y: int in SHAPE.size():
		for x: int in SHAPE[y].length():
			var letter: String = SHAPE[y][x]
			if letter == ".":
				continue
			var color: Color
			if letter == "g":
				color = _glass(Vector2i(x, y) - GLASS.position, flame, angle)
			else:
				color = METAL[letter]
				if not flame.is_empty():
					color = color.lerp(flame[1], SPILL)
			picture.set_pixel(left + x, y, color)


func _glass(spot: Vector2i, flame: Array[Color], angle: float) -> Color:
	if flame.is_empty():
		return GLASS_SHINE if spot.x + spot.y == 2 else GLASS_UNLIT
	# 0 at the bottom of the glass, 1 at the top.
	var up: float = 1.0 - spot.y / (GLASS.size.y - 1.0)
	var middle: float = (GLASS.size.x - 1) / 2.0 + sin(angle) * up
	var half_width: float = 2.2 * (1.0 - up) + 0.25 * (1.0 + cos(angle * 2.0))
	var out: float = absf(spot.x - middle)
	if out <= half_width * 0.5 and up < 0.7:
		return flame[2]
	return flame[1] if out <= half_width + 0.4 else flame[0]


## Links that fade out on the way up, so a lantern hangs from something you can't see.
func _draw_chain() -> void:
	var picture: Image = Image.create_empty(3, CHAIN_LENGTH, false, Image.FORMAT_RGBA8)
	for y: int in CHAIN_LENGTH:
		var color: Color = METAL["m"]
		color.a = 0.8 * (y + 1.0) / CHAIN_LENGTH
		# One link seen from the side, then one seen from the front.
		if (CHAIN_LENGTH - y) % 5 < 2:
			picture.set_pixel(1, y, color)
		else:
			picture.set_pixel(0, y, color)
			picture.set_pixel(2, y, color)
	picture.save_png(CHAIN)


## White, and clearer the further out you go, so the game can tint it and stretch it.
func _draw_glow() -> void:
	var picture: Image = Image.create_empty(GLOW_SIZE, GLOW_SIZE, false, Image.FORMAT_RGBA8)
	var middle := Vector2(GLOW_SIZE - 1, GLOW_SIZE - 1) / 2.0
	for y: int in GLOW_SIZE:
		for x: int in GLOW_SIZE:
			var out: float = minf(Vector2(x, y).distance_to(middle) / (GLOW_SIZE / 2.0), 1.0)
			picture.set_pixel(x, y, Color(1.0, 1.0, 1.0, (1.0 - out) ** 2))
	picture.save_png(GLOW)
