class_name Feel
extends Node2D
## Everything you hear and see when the runner does something: steps, landings, the hum, dust, squash.
## It only listens to the player's signals. The player never knows it's here, so nothing in this
## script can change a jump or a time. (Signals are like callback props in React: the player calls
## "landed", and whoever passed a handler reacts.)

## The runner's feet, below its middle, in pixels. The squash keeps them on the floor.
const FEET: float = 12.0

@export_group("Landing")
## Land with at least this share of top speed and it counts as running: a soft thump, not a thud.
@export_range(0.0, 1.0, 0.05) var kept_speed: float = 0.6
## How flat the runner gets, as a share of its height.
@export_range(0.0, 0.6, 0.05) var squash_running: float = 0.15
@export_range(0.0, 0.6, 0.05) var squash_stopped: float = 0.35
## Seconds to spring back.
@export var squash_time: float = 0.16
@export var dust_running: int = 8
@export var dust_stopped: int = 18
@export_group("Hum")
## The share of top speed that counts as flat out.
@export_range(0.0, 1.0, 0.05) var flat_out: float = 0.95

## Lanterns lit since your last miss. In the piece gym, each one chimes a note higher.
var _in_a_row: int = 0
var _squash: Tween

@onready var _player: Player = get_parent() as Player
@onready var _sprite: AnimatedSprite2D = $"../Sprite"
@onready var _dust: CPUParticles2D = $Dust


func _ready() -> void:
	_player.jumped.connect(Sfx.play.bind("hop"))
	_player.jump_held.connect(Sfx.play.bind("rise"))
	_player.bonked.connect(Sfx.play.bind("bonk"))
	_player.landed.connect(_on_landed)
	_player.dropped.connect(_on_dropped)
	_player.lantern_lit.connect(_on_lantern_lit)
	_player.placed.connect(_on_placed)
	_sprite.frame_changed.connect(_on_frame_changed)


func _process(_delta: float) -> void:
	Sfx.hum(_player.speed_share() >= flat_out)


func _exit_tree() -> void:
	Sfx.hum(false)


## A foot comes down on every fourth picture of the run, so the steps speed up when the legs do.
func _on_frame_changed() -> void:
	if _player.state == Player.State.RUN and _sprite.animation == &"run" and _sprite.frame % 4 == 0:
		Sfx.play("step")


func _on_landed(_from: Vector2) -> void:
	var running: bool = _player.speed_share() >= kept_speed
	Sfx.play("thump" if running else "thud")
	_dust.amount = dust_running if running else dust_stopped
	_dust.restart()
	if _squash != null:
		_squash.kill()
	_squash = create_tween()
	_squash.tween_method(_set_squash, squash_running if running else squash_stopped, 0.0, squash_time)


func _on_dropped() -> void:
	Sfx.play("drop")
	_in_a_row = 0


## In a course every lantern has its own note, so one you skip leaves a hole in the tune.
func _on_lantern_lit(note: int) -> void:
	_in_a_row += 1
	Sfx.play_lantern(note if note != Lantern.NO_NOTE else Sfx.SCALE[mini(_in_a_row, Sfx.SCALE.size()) - 1])


func _on_placed() -> void:
	_in_a_row = 0


## Only the picture squashes. The hitbox stays the same.
func _set_squash(amount: float) -> void:
	_sprite.scale = Vector2(1.0 + amount, 1.0 - amount)
	_sprite.position.y = FEET * amount
