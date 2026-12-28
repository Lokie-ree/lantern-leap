extends SceneTree
## Draws the bridge of light: glass slabs, one tile each, and the little lamps on the string under them.
##
## The slabs are cut from glass with slanted lines. Every pixel counts how many cuts are to its left, and
## that number is which piece of glass it's in. The same slab is drawn as a ghost you'd fall through, full
## of light, and burnt down to an ember.
##
## To change the look, edit this file, then run it and import the new pictures:
## godot --headless --path . --script res://tools/make_light_bridge.gd
## godot --headless --path . --import

const SLABS: String = "res://art/light_bridge.png"
const LAMPS: String = "res://art/bridge_lamps.png"
const SLAB := Vector2i(16, 8)
## Different cuts, so a long bridge doesn't look stamped.
const VERSIONS: int = 4
const CUTS: int = 3
const SEED: int = 3

## The ghost is white here, and the game tints it: cold at first, then warmer with every lamp.
const GHOST_EDGE: float = 0.6
const GHOST_CUT: float = 0.2
const GHOST_GLASS: Array[float] = [0.03, 0.08]
const LIT_EDGE := Color("fff0c4")
const LIT_CUT := Color("ffd98a")
const LIT_GLASS: Array[Color] = [Color("e8963a"), Color("ffb84d"), Color("f4a743")]
const LIT_BOTTOM := Color("b86a22")
## Dull and gray, with no orange cracks, so it never looks like the floor that crumbles.
const EMBER_EDGE := Color("a08d84")
const EMBER_CUT := Color("5d5358")
const EMBER_GLASS: Array[Color] = [Color("3a3440"), Color("453c46"), Color("403842")]
const EMBER_BOTTOM := Color("2a2732")

## r is metal catching light, m is metal, d is metal in shadow, and g is glass.
const LAMP: Array[String] = [
	"..m..",
	".rmd.",
	"rmmmd",
	"rgggd",
	"rgggd",
	"rgggd",
	".mdd.",
]
const METAL: Dictionary[String, Color] = {"r": Color("8496bb"), "m": Color("55658a"), "d": Color("38445f")}
const LAMP_UNLIT := Color("151d2e")
const LAMP_GLASS := Color("ffb84d")
const LAMP_CORE := Color("fff0c4")

var _cuts: Array[Vector2] = []


func _init() -> void:
	_draw_slabs()
	_draw_lamps()
	quit()


## One row for each state: ghost, lit, ember.
func _draw_slabs() -> void:
	var picture: Image = Image.create_empty(SLAB.x * VERSIONS, SLAB.y * 3, false, Image.FORMAT_RGBA8)
	var dice := RandomNumberGenerator.new()
	dice.seed = SEED
	for version: int in VERSIONS:
		# x is where the cut starts at the top, y is how far it leans on the way down.
		_cuts.clear()
		for i: int in CUTS:
			_cuts.append(Vector2((i + dice.randf_range(0.3, 0.9)) * SLAB.x / CUTS, dice.randf_range(-0.9, 0.9)))
		for y: int in SLAB.y:
			for x: int in SLAB.x:
				var at := Vector2i(version * SLAB.x + x, y)
				picture.set_pixelv(at, _ghost(x, y))
				picture.set_pixelv(at + Vector2i(0, SLAB.y), _glass(x, y, LIT_EDGE, LIT_CUT, LIT_GLASS, LIT_BOTTOM))
				picture.set_pixelv(at + Vector2i(0, SLAB.y * 2), _glass(x, y, EMBER_EDGE, EMBER_CUT, EMBER_GLASS, EMBER_BOTTOM))
	picture.save_png(SLABS)


## Which piece of glass this pixel is in: how many cuts are to its left.
func _piece(x: int, y: int) -> int:
	var count: int = 0
	for cut: Vector2 in _cuts:
		if x > cut.x + cut.y * (y - SLAB.y / 2.0):
			count += 1
	return count


func _is_cut(x: int, y: int) -> bool:
	return _piece(x, y) != _piece(x + 1, y)


## A broken line along the top, because a whole one would look like a floor.
func _ghost(x: int, y: int) -> Color:
	if y == 0:
		return Color(1.0, 1.0, 1.0, GHOST_EDGE if x % 4 < 2 else GHOST_CUT)
	if _is_cut(x, y) or y == SLAB.y - 1:
		return Color(1.0, 1.0, 1.0, GHOST_CUT)
	return Color(1.0, 1.0, 1.0, GHOST_GLASS[_piece(x, y) % GHOST_GLASS.size()])


func _glass(x: int, y: int, edge: Color, cut: Color, glass: Array[Color], bottom: Color) -> Color:
	if y < 2:
		return edge
	if y == SLAB.y - 1:
		return bottom
	return cut if _is_cut(x, y) else glass[_piece(x, y) % glass.size()]


## Unlit on the left, lit on the right.
func _draw_lamps() -> void:
	var width: int = LAMP[0].length()
	var picture: Image = Image.create_empty(width * 2, LAMP.size(), false, Image.FORMAT_RGBA8)
	for y: int in LAMP.size():
		for x: int in width:
			var letter: String = LAMP[y][x]
			if letter == ".":
				continue
			var is_glass: bool = letter == "g"
			picture.set_pixel(x, y, LAMP_UNLIT if is_glass else METAL[letter])
			var core: bool = x == 2 and y > 3
			picture.set_pixel(width + x, y, (LAMP_CORE if core else LAMP_GLASS) if is_glass else METAL[letter].lerp(LAMP_GLASS, 0.35))
	picture.save_png(LAMPS)
