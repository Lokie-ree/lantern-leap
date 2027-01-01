extends SceneTree
## Draws the icon you tap on a home screen: a lit lantern in the dark, cut from the game's own pictures.
##
## Android may trim it to a circle, so the lantern stays well inside the middle. Every size makes its pixels
## a whole number of times bigger, which keeps them square and sharp.
##
## To change the look, edit this file, then run it, import, and rebuild the web version:
## godot --headless --path . --script res://tools/make_app_icon.gd
## godot --headless --path . --import

const LANTERNS: String = "res://art/lanterns.png"
const GLOW: String = "res://art/glow.png"
## Godot makes the browser tab's icon and the iPhone's from this one (Project Settings > Config > Icon).
const ICON: String = "res://art/app_icon.png"
## Android reads these two through web/manifest.webmanifest.
const FOR_ANDROID: Dictionary[int, String] = {192: "res://web/app-icon-192.png", 512: "res://web/app-icon-512.png"}

## The picture on the loading screen (Project Settings > Boot Splash, where the background color is DARK, below).
## It shows 192 wide, about the size Android draws the icon as the game opens, but phones pack up to 3 real
## pixels into each of those, so it's drawn bigger to stay sharp.
const LOADING: String = "res://art/boot_splash.png"
const LOADING_SIZE: int = 576

## The first warm flame in lanterns.png.
const LANTERN := Rect2i(11, 0, 11, 14)
const DARK := Color("080a12")
const LIGHT := Color("ffb84d")
## How tall the lantern is, and how wide its glow is, as a share of the icon.
const LANTERN_SHARE: float = 0.56
const GLOW_SHARE: float = 1.1
const GLOW_STRENGTH: float = 0.5


func _init() -> void:
	_draw_icon(512).save_png(ICON)
	for size: int in FOR_ANDROID:
		_draw_icon(size).save_png(FOR_ANDROID[size])
	_draw_icon(LOADING_SIZE).save_png(LOADING)
	quit()


func _draw_icon(size: int) -> Image:
	var picture: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var glow: Image = Image.load_from_file(GLOW)
	var glow_size: int = roundi(size * GLOW_SHARE)
	glow.resize(glow_size, glow_size, Image.INTERPOLATE_BILINEAR)
	@warning_ignore("integer_division")
	var edge: int = (glow_size - size) / 2
	for y: int in size:
		for x: int in size:
			picture.set_pixel(x, y, DARK.lerp(LIGHT, glow.get_pixel(x + edge, y + edge).a * GLOW_STRENGTH))
	var lantern: Image = Image.load_from_file(LANTERNS).get_region(LANTERN)
	var times: int = roundi(size * LANTERN_SHARE / LANTERN.size.y)
	lantern.resize(LANTERN.size.x * times, LANTERN.size.y * times, Image.INTERPOLATE_NEAREST)
	picture.blend_rect(lantern, Rect2i(Vector2i.ZERO, lantern.get_size()), (picture.get_size() - lantern.get_size()) / 2)
	return picture
