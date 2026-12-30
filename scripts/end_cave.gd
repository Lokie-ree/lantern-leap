class_name EndCave
extends PaintedCave
## The cave behind the end screen: the title's cave once the run is over. The gate is lit, the runner stands in
## it, and each medal's lantern throws its own color on the rock.

## One light for each course's lantern.
const COURSES: int = 4

@export_group("Light")
## What's left of the colors after a run in the light, and after one in the dark.
@export var ambient: Color = Color(0.62, 0.62, 0.7)
@export var ambient_dark: Color = Color(0.05, 0.055, 0.07)
## Each medal lantern's light: how strong, and how far it reaches in tiles.
@export var medal_light: float = 0.55
@export var medal_reach: float = 15.0
## The runner's own lantern. It only matters in the dark.
@export var runner_light: float = 1.25
@export var runner_reach: float = 7.0
## How far it reaches when every other light is gone, and once it has filled the cave. The second is as far as
## you see at top speed in the dark.
@export var runner_alone: float = 2.5
@export var runner_full: float = 17.0
@export var runner_color: Color = Color(1.0, 0.86, 0.66)

var _medal_lights: Array[PointLight2D] = []
var _runner_light: PointLight2D
var _tweens: Array[Tween] = []


## Not in _ready, because most courses never show an end screen.
func build() -> void:
	_build()
	for i: int in COURSES:
		_medal_lights.append(_make_light(Color.WHITE, medal_light, medal_reach))
		add_child(_medal_lights[i])
	_runner_light = _make_light(runner_color, runner_light, runner_reach)
	_runner_light.position = Vector2(runner_x * TILE, -RUNNER_HEIGHT / 2.0)
	_floor.add_child(_runner_light)
	_keep_lights_in()


func _make_light(color: Color, energy: float, reach: float) -> PointLight2D:
	var light: PointLight2D = Dark.make_light(color, energy)
	light.texture_scale = _scale_for(reach)
	return light


## A light's size on screen, from its reach in tiles.
static func _scale_for(reach: float) -> float:
	return reach * TILE * 2.0 / Dark.TEXTURE_SIZE


## One color for each lantern on the end screen. A clear one means it has no medal, so it gives no light.
## "gate_lit" is false for a cave you haven't run through yet.
func light(colors: Array[Color], dark: bool, gate_lit: bool) -> void:
	for tween: Tween in _tweens:
		tween.kill()
	_tweens.clear()
	_dim.color = ambient_dark if dark else ambient
	_runner_light.enabled = dark
	_runner_light.energy = runner_light
	_runner_light.texture_scale = _scale_for(runner_reach)
	for i: int in COURSES:
		_medal_lights[i].enabled = i < colors.size() and colors[i].a > 0.0
		if _medal_lights[i].enabled:
			_medal_lights[i].color = colors[i]
			_medal_lights[i].energy = medal_light
	if gate_lit:
		_gate.shine()
	else:
		_gate.go_dark()


## One lantern's light dies away on the rock, or comes back.
func burn(i: int, share: float, seconds: float) -> void:
	_glide(_medal_lights[i], "energy", medal_light * share, seconds)


## Part of the way from light to dark: 0 is the lit cave, 1 is the dark one. The runner's lantern takes over.
func sink(share: float, seconds: float) -> void:
	_glide(_dim, "color", ambient.lerp(ambient_dark, share), seconds)
	if not _runner_light.enabled:
		_runner_light.enabled = true
		_runner_light.energy = 0.0
	_glide(_runner_light, "energy", runner_light * share, seconds)


## Nothing left but the runner's own lantern.
func only_runner() -> void:
	_runner_light.texture_scale = _scale_for(runner_alone)


## It grows until you can see the whole cave.
func fill(seconds: float) -> void:
	_glide(_runner_light, "texture_scale", _scale_for(runner_full), seconds)


func _glide(what: Object, property: String, to: Variant, seconds: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(what, property, to, seconds).set_trans(Tween.TRANS_SINE)
	_tweens.append(tween)


## Fits the cave to the screen, and each light to the lantern it belongs to.
func arrange(screen: Vector2, lanterns: Array[Vector2]) -> void:
	_arrange_floor(screen)
	for i: int in mini(lanterns.size(), COURSES):
		_medal_lights[i].position = lanterns[i]
