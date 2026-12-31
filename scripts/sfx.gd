extends Node
## Autoload "Sfx": every sound in the game, by name. Sfx.play("thump") works from any script.
## Carried over from Lantern Echo. Every sound tells you something, so a good run sounds different
## from a sloppy one.

const Tone = preload("res://scripts/tone.gd")
## The lowest and highest lantern notes, in half steps from the chime's own note. A course's tune stays inside.
const LOWEST_NOTE: int = -12
const HIGHEST_NOTE: int = 24
## How many copies of one sound can ring at once. With one, a new thump cuts off the last, which clicks in a browser.
const COPIES: int = 4
## The plain scale: do re mi fa so la ti do, and on up. The title and the piece gym climb it.
const SCALE: Array[int] = [0, 2, 4, 5, 7, 9, 11, 12, 14, 16, 17, 19, 21, 23, 24]

## Every sound says its name as it plays, so a check can listen in.
signal played(sound: String)

@export_group("Loudness (decibels, 0 = full, -6 = about half)")
@export var step_db: float = -20.0
@export var hop_db: float = -14.0
## The rise that follows the hop when you hold jump.
@export var rise_db: float = -15.0
@export var thump_db: float = -12.0
@export var thud_db: float = -5.0
@export var bonk_db: float = -8.0
@export var drop_db: float = -12.0
@export var lantern_db: float = -12.0
## The same chime, short and without its echo, for when the gate plays your run back.
@export var pluck_db: float = -9.0
@export var skip_db: float = -7.0
## A crumbling tile cracking as you touch it, then letting go.
@export var crackle_db: float = -16.0
@export var crumble_db: float = -12.0
## Your light going out as you cross a bridge that spends it.
@export var spent_db: float = -9.0
@export var finish_db: float = -9.0
@export var whole_tune_db: float = -5.0
## The new-best tune, which plays instead of the finish tune.
@export var new_best_db: float = -6.0
@export_group("Lantern hum")
@export var hum_db: float = -20.0
## Seconds for the hum to swell once you hit top speed, and to die when you lose it.
@export var hum_in: float = 0.3
@export var hum_out: float = 0.12

var _players: Dictionary[String, AudioStreamPlayer] = {}
## How loud each one normally is.
var _loudness: Dictionary[String, float] = {}
var _hum: AudioStreamPlayer
var _hum_level: float = 0.0
var _hum_on: bool = false


func _ready() -> void:
	_add("step", Tone.thud(140.0, 90.0, 0.06, 1800.0, 0.7), step_db)
	# A jump is a hop, and holding the button adds a rise that starts on the note the hop ends on.
	_add("hop", Tone.blip(220.0, 330.0, 0.14), hop_db)
	_add("rise", Tone.blip(330.0, 620.0, 0.26), rise_db)
	# Landed running, landed stopped.
	_add("thump", Tone.thud(130.0, 70.0, 0.12, 900.0, 0.5), thump_db)
	_add("thud", Tone.thud(100.0, 40.0, 0.32, 500.0, 0.5), thud_db)
	_add("bonk", Tone.thud(330.0, 180.0, 0.16, 2500.0, 0.25), bonk_db)
	_add("drop", Tone.whoosh(3500.0, 300.0, 0.45), drop_db)
	# Dry and high as it cracks, low and heavy as it goes. Running flat out, they chase each other.
	_add("crackle", Tone.thud(420.0, 260.0, 0.07, 5000.0, 0.85), crackle_db)
	_add("crumble", Tone.thud(110.0, 45.0, 0.24, 1100.0, 0.75), crumble_db)
	# One chime, played at different speeds: faster is higher. Twelve half steps make an octave, which is
	# twice the speed, so each half step multiplies the speed by the twelfth root of 2.
	var chime: AudioStreamWAV = Tone.echo(523.0, 523.0, 0.55, 2, 0.17, 0.3)
	# The gate plays ten seconds of notes in two. With an echo they'd smear into each other, so these are short.
	var pluck: AudioStreamWAV = Tone.blip(523.0, 523.0, 0.32)
	for half_steps: int in range(LOWEST_NOTE, HIGHEST_NOTE + 1):
		_add("lantern_%d" % half_steps, chime, lantern_db, pow(2.0, half_steps / 12.0))
		_add("pluck_%d" % half_steps, pluck, pluck_db, pow(2.0, half_steps / 12.0))
	_add("skip", Tone.chord([392.0, 523.0, 659.0, 784.0, 1047.0] as Array[float], 1.0, 0.025), skip_db)
	# The lantern chime sliding down and dying: the opposite of lighting one.
	_add("spent", Tone.echo(784.0, 196.0, 0.5, 2, 0.14, 0.35), spent_db)
	# Echo's finish and new-best tunes.
	_add("finish", Tone.tune([523.0, 659.0, 784.0, 1047.0] as Array[float], 0.5, 0.11), finish_db)
	_add("new_best", Tone.sparkle([1047.0, 1319.0, 1568.0, 2093.0, 2637.0, 3136.0] as Array[float], 0.6, 0.06, 2, 0.18, 0.45), new_best_db)
	# Every lantern lit: a deep, slow chord that rings on under the finish tune.
	_add("whole_tune", Tone.chord([131.0, 196.0, 262.0, 330.0, 392.0, 523.0] as Array[float], 2.4, 0.09), whole_tune_db)
	_hum = AudioStreamPlayer.new()
	_hum.stream = Tone.hum([110, 165, 220, 330] as Array[int], 3)
	add_child(_hum)


## "softer" is how many decibels to take off, just this once.
func play(sound: String, softer: float = 0.0) -> void:
	_players[sound].volume_db = _loudness[sound] - softer
	_players[sound].play()
	played.emit(sound)


## The lantern chime, this many half steps above its own note (or below, if it's negative).
func play_lantern(half_steps: int) -> void:
	play("lantern_%d" % clampi(half_steps, LOWEST_NOTE, HIGHEST_NOTE))


## The same note, plucked.
func pluck_lantern(half_steps: int) -> void:
	play("pluck_%d" % clampi(half_steps, LOWEST_NOTE, HIGHEST_NOTE))


## Say every frame whether you're at top speed. It swells and dies away on its own.
func hum(on: bool) -> void:
	_hum_on = on


func _process(delta: float) -> void:
	_hum_level = move_toward(_hum_level, 1.0 if _hum_on else 0.0, delta / (hum_in if _hum_on else hum_out))
	if _hum_level <= 0.0:
		if _hum.playing:
			_hum.stop()
		return
	_hum.volume_db = hum_db + linear_to_db(_hum_level)
	if not _hum.playing:
		_hum.play()


func _notification(what: int) -> void:
	# A browser stops the game when you switch away, but not a looping sound.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_hum_level = 0.0
		if _hum != null:
			_hum.stop()


func _add(sound: String, stream: AudioStreamWAV, volume_db: float, pitch: float = 1.0) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.max_polyphony = COPIES
	add_child(player)
	_players[sound] = player
	_loudness[sound] = volume_db
