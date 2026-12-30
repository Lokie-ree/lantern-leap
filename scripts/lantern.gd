@tool
class_name Lantern
extends Area2D
## A lantern hanging along a route. Steady ones light the safe way all the time. The others mark the
## fast way: unlit until you pass, then they stay lit, so your trail shows how far you got.
##
## An Area2D notices bodies entering it but never blocks them, like Roblox's Touched on a part with
## CanCollide off.

const TILE: float = 16.0
## How strong its light is in the dark.
const LIGHT: float = 0.8
## Drawn by tools/make_lanterns.gd: unlit, then the warm flame's pictures, then the steady cool one.
const PICTURES: Texture2D = preload("res://art/lanterns.png")
const CHAIN: Texture2D = preload("res://art/lantern_chain.png")
const GLOW: Texture2D = preload("res://art/glow.png")
## The note of a lantern that isn't part of a tune, as in the piece gym.
const NO_NOTE: int = -100
const PICTURE_SIZE: Vector2 = Vector2(11.0, 14.0)
## From the lantern's top left corner to the middle of its glass.
const GLASS: Vector2 = Vector2(5.0, 9.0)

@export var steady: bool = false:
	set(value):
		steady = value
		queue_redraw()
@export_group("Look")
@export var warm: Color = Color(1.0, 0.72, 0.3)
@export var cool: Color = Color(0.56, 0.66, 0.83)
## How far the glow around it spreads, in pixels, and how strong it is.
@export var glow: float = 30.0
@export_range(0.0, 1.0, 0.05) var glow_strength: float = 0.4
## Hangs from a chain. Off when something else holds it up, like the gate.
@export var chain: bool = true
## Pictures of the flame per second.
@export var flicker: float = 9.0
## How far its light reaches in the dark, in tiles.
@export var reach: float = 5.0
@export_group("Flare (the moment you light it)")
@export var flare_time: float = 0.6
## How far the ring spreads, in pixels.
@export var flare_ring: float = 34.0
@export var sparks: int = 10
## A lantern you missed gets a ring too when your run is played back: pale, and closing on nothing.
@export var missed: Color = Color(0.56, 0.66, 0.83)
@export_group("Passing it (tiles)")
## You light it anywhere inside this box around it.
@export var pass_size: Vector2 = Vector2(1.0, 8.0)
## Only lights if the floor you came from is above it, so climbing past from below leaves it quiet.
@export var from_above: bool = false

var lit: bool = false
## Its note in the course's tune, in half steps from the chime's own note. The course sets it.
var note: int = NO_NOTE
var _dark: bool = false
var _light: PointLight2D
var _sparks: CPUParticles2D
var _flaring: Tween
## 1 the moment it lights, then fading to 0.
var _flare: float = 0.0
## The same for a silent beat.
var _silence: float = 0.0
var _picture: int = 0


func _ready() -> void:
	# Drawn at full brightness even in the dark, so an unlit lantern still shows the way.
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded
	if Engine.is_editor_hint():
		return
	add_to_group("lanterns")
	add_to_group(Dark.LIGHTS)
	_light = Dark.make_light(cool if steady else warm, LIGHT)
	_light.texture_scale = reach * TILE * 2.0 / Dark.TEXTURE_SIZE
	add_child(_light)
	if chain:
		_hang_chain()
	if not steady:
		_make_sparks()
	var box := RectangleShape2D.new()
	box.size = pass_size * TILE
	var shape := CollisionShape2D.new()
	shape.shape = box
	add_child(shape)
	body_entered.connect(_on_body_entered)
	put_out()


## Only a flame you lit flickers. Each one starts from its own place, so they don't move together.
func _process(_delta: float) -> void:
	if steady or not lit:
		return
	var flames: int = roundi(PICTURES.get_width() / PICTURE_SIZE.x) - 2
	var now: int = 1 + posmod(int(Time.get_ticks_msec() / 1000.0 * flicker + position.x), flames)
	if now != _picture:
		_picture = now
		queue_redraw()


## Its z_index puts it behind the rock, and it stops at the first ceiling above, so it never comes out
## through the top of a thin floor.
func _hang_chain() -> void:
	var links := Sprite2D.new()
	links.texture = CHAIN
	links.centered = false
	links.material = material
	links.z_index = -1
	links.region_enabled = true
	add_child(links)
	var ring := Vector2(4.0, 0.0) - GLASS
	var length: float = CHAIN.get_height()
	_show_links(links, ring, length)
	# The rock can only be felt once physics has taken its first steps.
	for step: int in 2:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	var up := PhysicsRayQueryParameters2D.create(to_global(Vector2.ZERO), to_global(ring + Vector2.UP * length), 1)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(up)
	if not hit.is_empty():
		_show_links(links, ring, clampf(ring.y - to_local(hit["position"] as Vector2).y, 0.0, length))


## Only the bottom part of the chain's picture, this many pixels of it.
func _show_links(links: Sprite2D, ring: Vector2, length: float) -> void:
	links.position = ring + Vector2.UP * length
	links.region_rect = Rect2(0.0, CHAIN.get_height() - length, CHAIN.get_width(), length)


func _on_body_entered(body: Node2D) -> void:
	# Steady ones are always lit, so this only happens once per run, on the fast way.
	if body is Player and not lit:
		if from_above and (body as Player).last_floor().y > position.y:
			return
		catch_fire()
		(body as Player).lantern_lit.emit(note)


func catch_fire() -> void:
	lit = true
	_refresh()
	_sparks.restart()
	if _flaring != null:
		_flaring.kill()
	_flaring = create_tween()
	_flaring.tween_method(_set_flare, 1.0, 0.0, flare_time)


## For a fresh run.
func put_out() -> void:
	lit = steady
	if _flaring != null:
		_flaring.kill()
	_set_silence(0.0)
	_set_flare(0.0)
	_refresh()


## A beat with no note, where this lantern would have been.
func stay_dark() -> void:
	if _flaring != null:
		_flaring.kill()
	_flaring = create_tween()
	_flaring.tween_method(_set_silence, 1.0, 0.0, flare_time)


func _set_silence(value: float) -> void:
	_silence = value
	queue_redraw()


func _set_flare(value: float) -> void:
	_flare = value
	_light.energy = LIGHT * (1.0 + 1.5 * _flare)
	queue_redraw()


func _make_sparks() -> void:
	_sparks = CPUParticles2D.new()
	_sparks.material = material
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.explosiveness = 0.95
	_sparks.amount = sparks
	_sparks.lifetime = flare_time
	_sparks.direction = Vector2.UP
	_sparks.spread = 70.0
	_sparks.initial_velocity_min = 25.0
	_sparks.initial_velocity_max = 70.0
	_sparks.gravity = Vector2(0.0, 120.0)
	_sparks.scale_amount_min = 1.0
	_sparks.scale_amount_max = 2.0
	var fade := Gradient.new()
	fade.set_color(0, warm)
	fade.set_color(1, Color(warm, 0.0))
	_sparks.color_ramp = fade
	add_child(_sparks)


func set_dark(dark: bool) -> void:
	_dark = dark
	_refresh()


func _refresh() -> void:
	_light.enabled = _dark and lit
	queue_redraw()


func _draw() -> void:
	var glows: bool = lit or steady
	var color: Color = cool if steady else warm
	if glows:
		var reach_now: float = glow * (1.0 + 0.6 * _flare)
		var box := Rect2(-Vector2.ONE * reach_now, Vector2.ONE * reach_now * 2.0)
		draw_texture_rect(GLOW, box, false, Color(color, minf(glow_strength + 0.4 * _flare, 1.0)))
	if _flare > 0.0:
		draw_arc(Vector2.ZERO, lerpf(flare_ring, 6.0, _flare), 0.0, TAU, 40, Color(color, 0.7 * _flare), 1.5, true)
	if _silence > 0.0:
		draw_arc(Vector2.ZERO, lerpf(6.0, flare_ring, _silence), 0.0, TAU, 40, Color(missed, 0.7 * _silence), 1.5, true)
	var last: int = roundi(PICTURES.get_width() / PICTURE_SIZE.x) - 1
	var picture: int = last if steady else (maxi(_picture, 1) if lit else 0)
	var part := Rect2(Vector2(picture * PICTURE_SIZE.x, 0.0), PICTURE_SIZE)
	draw_texture_rect_region(PICTURES, Rect2(-GLASS, PICTURE_SIZE), part)
	if _flare > 0.0:
		# The glass goes white for a moment as it catches.
		draw_rect(Rect2(-2.0, -3.0, 5.0, 6.0), Color(1.0, 1.0, 1.0, _flare))
