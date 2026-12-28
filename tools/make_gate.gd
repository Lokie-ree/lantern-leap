extends SceneTree
## Draws the gate at the end of every course: a stone arch on two pillars.
##
## The arch is the space between two half circles, so a pixel is stone when its distance from the middle
## is between the two radiuses. Its angle from the middle says which stone it's part of: half a turn (PI)
## shared equally between the stones, the way builders really cut them. The one at the top, the keystone,
## holds the rest in place.
##
## To change the look, edit the numbers here, then run it and import the new picture:
## godot --headless --path . --script res://tools/make_gate.gd
## godot --headless --path . --import

const PICTURE: String = "res://art/gate.png"
const SIZE := Vector2i(68, 68)

## Everything below is in pixels, measured from the middle of the gate and up from the floor.
const INNER: float = 20.0
const OUTER: float = 29.0
## Where the pillars stop and the half circles start.
const SPRING: float = 32.0
## An odd number, so one lands in the middle.
const STONES: int = 9
const KEYSTONE_EXTRA: float = 4.0
const PILLAR_STONE: float = 8.0
## The wider slabs at the top and bottom of each pillar stick out this far.
const LIP: float = 2.0
const CAP_HEIGHT: float = 4.0
const BASE_HEIGHT: float = 5.0

const STONE := Color("313c54")
const SEAM := Color("1a202d")
const EDGE := Color("667a9f")
const KEYSTONE := Color("465575")
## How much lighter or darker one stone can be than the next.
const VARIETY: float = 0.22
const SEED: int = 5


func _init() -> void:
	var picture: Image = Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			var stone: int = _stone(x, y)
			if stone >= 0:
				picture.set_pixel(x, y, _color(x, y, stone))
	picture.save_png(PICTURE)
	quit()


## Which stone this pixel is part of, or -1 for open air.
func _stone(x: int, y: int) -> int:
	var side: float = x - (SIZE.x - 1) / 2.0
	var up: float = SIZE.y - 0.5 - y
	var out: float = absf(side)
	var which_side: int = 0 if side < 0.0 else 1
	if up > SPRING:
		var away: float = Vector2(side, up - SPRING).length()
		# 0 at the right end of the arch, 1 at the left end.
		var turn: float = atan2(up - SPRING, side) / PI
		var stone: int = mini(int(turn * STONES), STONES - 1)
		@warning_ignore("integer_division")
		var extra: float = KEYSTONE_EXTRA if stone == STONES / 2 else 0.0
		return stone if away >= INNER - extra * 0.25 and away <= OUTER + extra else -1
	var is_cap: bool = up > SPRING - CAP_HEIGHT
	var is_base: bool = up < BASE_HEIGHT
	var lip: float = LIP if is_cap or is_base else 0.0
	if out < INNER - lip or out > OUTER + lip:
		return -1
	if is_cap:
		return 20 + which_side
	if is_base:
		return 30 + which_side
	return 40 + which_side * 10 + int((up - BASE_HEIGHT) / PILLAR_STONE)


func _color(x: int, y: int, stone: int) -> Color:
	# A pixel next to a different stone is a seam. A pixel with open air above it catches the light.
	var above: int = _stone(x, y - 1)
	if above < 0:
		return EDGE
	if above != stone or (_stone(x + 1, y) != stone and _stone(x + 1, y) >= 0):
		return SEAM
	@warning_ignore("integer_division")
	var color: Color = KEYSTONE if stone == STONES / 2 else STONE
	var dice := RandomNumberGenerator.new()
	dice.seed = SEED * 1000 + stone
	var change: float = dice.randf_range(-VARIETY, VARIETY)
	color = color.lerp(EDGE, change) if change > 0.0 else color.lerp(SEAM, -change * 2.0)
	# A worn highlight along the top of each stone, and a few chips.
	if _stone(x, y - 2) != stone:
		color = color.lerp(EDGE, 0.45)
	dice.seed = SEED * 7919 + x * 131 + y * 977
	if dice.randf() < 0.06:
		color = color.lerp(SEAM, 0.5)
	return color
