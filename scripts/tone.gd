extends RefCounted
## Builds sounds in code, so the graybox needs no audio files (carried over from Lantern Echo).
## A sound is just a long list of numbers: we compute a wave and pack it into an AudioStreamWAV.

## Samples per second. 22050 is plenty for simple tones and keeps generation fast.
const MIX_RATE: int = 22050
## Fade-in at the start of a note (seconds), so it doesn't click.
const ATTACK: float = 0.005
## How much a note has faded by its last sample (e^-3, about 5% of full loudness).
const FADE_EXPONENT: float = 3.0


## A short sound whose pitch slides from freq_start to freq_end (Hz) and fades out.
static func blip(freq_start: float, freq_end: float, seconds: float) -> AudioStreamWAV:
	return _pack(_note(freq_start, freq_end, seconds))


## The same note again and again, quieter each time, like a shout in a cave.
## fade is how loud each repeat is compared with the one before it (0..1).
static func echo(freq_start: float, freq_end: float, seconds: float, repeats: int, gap: float, fade: float) -> AudioStreamWAV:
	var note: PackedFloat32Array = _note(freq_start, freq_end, seconds)
	var times: Array[float] = []
	var levels: Array[float] = []
	for i: int in repeats + 1:
		times.append(gap * i)
		levels.append(pow(fade, i))
	return _pack(_mix([note], times, levels))


## A few notes played one after another, each ringing over the next.
static func tune(notes_hz: Array[float], seconds: float, gap: float) -> AudioStreamWAV:
	var notes: Array[PackedFloat32Array] = []
	var times: Array[float] = []
	var levels: Array[float] = []
	for i: int in notes_hz.size():
		notes.append(_note(notes_hz[i], notes_hz[i], seconds))
		times.append(gap * i)
		levels.append(0.6)
	return _pack(_mix(notes, times, levels))


## A quick run of notes that then echoes, each echo quieter, like light glinting off the walls.
static func sparkle(notes_hz: Array[float], seconds: float, gap: float, repeats: int, echo_gap: float, fade: float) -> AudioStreamWAV:
	var notes: Array[PackedFloat32Array] = []
	for hz: float in notes_hz:
		notes.append(_note(hz, hz, seconds))
	var all_notes: Array[PackedFloat32Array] = []
	var times: Array[float] = []
	var levels: Array[float] = []
	for r: int in repeats + 1:
		for i: int in notes.size():
			all_notes.append(notes[i])
			times.append(gap * i + echo_gap * r)
			levels.append(0.4 * pow(fade, r))
	return _pack(_mix(all_notes, times, levels))


## Several notes at once, each a hair after the one before, like strumming a guitar.
static func chord(notes_hz: Array[float], seconds: float, strum: float) -> AudioStreamWAV:
	var notes: Array[PackedFloat32Array] = []
	var times: Array[float] = []
	var levels: Array[float] = []
	for i: int in notes_hz.size():
		notes.append(_note(notes_hz[i], notes_hz[i], seconds))
		times.append(strum * i)
		levels.append(1.6 / notes_hz.size())
	return _pack(_mix(notes, times, levels))


## Something hitting rock: a low falling tone plus a burst of grit. The grit is what a phone's tiny
## speaker can play. dull is where the grit is cut off (Hz): lower = softer. grit is its share (0..1).
static func thud(freq_start: float, freq_end: float, seconds: float, dull: float, grit: float) -> AudioStreamWAV:
	var burst: PackedFloat32Array = _noise(dull, dull, seconds)
	for i: int in burst.size():
		var t: float = float(i) / burst.size()
		burst[i] *= exp(-6.0 * t) * (1.0 - t)
	return _pack(_mix([_note(freq_start, freq_end, seconds), burst], [0.0, 0.0], [1.0 - grit, grit]))


## Rushing air that swells, then fades, while it gets duller.
static func whoosh(dull_start: float, dull_end: float, seconds: float) -> AudioStreamWAV:
	var air: PackedFloat32Array = _noise(dull_start, dull_end, seconds)
	for i: int in air.size():
		air[i] *= sin(PI * sqrt(float(i) / air.size()))
	return _pack(air)


## A steady tone that loops forever. Whole numbers of Hz only: the loop is exactly one second long,
## so every wave ends where it began and you never hear the seam.
static func hum(notes_hz: Array[int], wobble_hz: int) -> AudioStreamWAV:
	var wave := PackedFloat32Array()
	wave.resize(MIX_RATE)
	for i: int in MIX_RATE:
		var t: float = float(i) / MIX_RATE
		var sum: float = 0.0
		for hz: int in notes_hz:
			sum += sin(TAU * hz * t)
		wave[i] = sum / notes_hz.size() * (0.85 + 0.15 * sin(TAU * wobble_hz * t))
	var stream: AudioStreamWAV = _pack(wave)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = MIX_RATE
	return stream


## Random numbers are hiss. Smoothing them takes the high part off, and dull says how much is left.
static func _noise(dull_start: float, dull_end: float, seconds: float) -> PackedFloat32Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1  # the same hiss every time the game starts
	var wave := PackedFloat32Array()
	wave.resize(int(seconds * MIX_RATE))
	var smooth: float = 0.0
	var loudest: float = 0.001
	for i: int in wave.size():
		var dull: float = lerpf(dull_start, dull_end, float(i) / wave.size())
		smooth += (dice.randf_range(-1.0, 1.0) - smooth) * (1.0 - exp(-TAU * dull / MIX_RATE))
		wave[i] = smooth
		loudest = maxf(loudest, absf(smooth))
	for i: int in wave.size():
		wave[i] /= loudest
	return wave


static func _note(freq_start: float, freq_end: float, seconds: float) -> PackedFloat32Array:
	var count: int = int(seconds * MIX_RATE)
	var wave := PackedFloat32Array()
	wave.resize(count)
	var phase: float = 0.0
	for i: int in count:
		var t: float = float(i) / MIX_RATE
		phase += TAU * lerpf(freq_start, freq_end, t / seconds) / MIX_RATE
		var envelope: float = minf(t / ATTACK, 1.0) * exp(-FADE_EXPONENT * t / seconds)
		# The last 10 ms go fully to zero, so the note never ends with a click.
		envelope *= minf((seconds - t) / 0.01, 1.0)
		wave[i] = (0.8 * sin(phase) + 0.2 * sin(phase * 2.0)) * envelope
	return wave


## Adds notes together at the given start times. One note in the list means reuse it every time.
static func _mix(notes: Array[PackedFloat32Array], times: Array[float], levels: Array[float]) -> PackedFloat32Array:
	var mixed := PackedFloat32Array()
	mixed.resize(int(times[-1] * MIX_RATE) + notes[-1].size() + 1)
	for n: int in times.size():
		var note: PackedFloat32Array = notes[n % notes.size()]
		var from: int = int(times[n] * MIX_RATE)
		for i: int in note.size():
			mixed[from + i] += note[i] * levels[n]
	return mixed


static func _pack(wave: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(wave.size() * 2)
	for i: int in wave.size():
		data.encode_s16(i * 2, int(clampf(wave[i], -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.data = data
	return stream
