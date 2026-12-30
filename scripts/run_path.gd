class_name RunPath
extends RefCounted
## Everywhere you were on one run of a course, one spot for every fixed step, and what you were doing there.
##
## It gets saved with your bests, so it packs itself small: 5 bytes a step, then base64, which turns any bytes into
## plain letters that fit in a JSON file. Ten seconds of running is about 4 KB. It's like Python's struct.pack.

## What the runner can be doing, in the order they're numbered in the save.
const POSES: Array[StringName] = [&"idle", &"run", &"jump", &"fall"]
## Spots are saved to the nearest eighth of a pixel.
const FINENESS: float = 8.0
const STEP_BYTES: int = 5
## Longer runs than this aren't worth following, and would make the save file big. Two minutes.
const LONGEST: int = 7200

var _spots := PackedVector2Array()
## The pose's number, plus 128 if you faced left.
var _looks := PackedByteArray()


func add(spot: Vector2, pose: StringName, left: bool) -> void:
	_spots.append(spot)
	_looks.append(maxi(POSES.find(pose), 0) + (128 if left else 0))


func size() -> int:
	return _spots.size()


## Where you were this many steps into the run. Past the end, you're still at the gate.
func spot(step: int) -> Vector2:
	return _spots[clampi(step, 0, size() - 1)]


func pose(step: int) -> StringName:
	return POSES[_looks[clampi(step, 0, size() - 1)] & 127]


func faces_left(step: int) -> bool:
	return _looks[clampi(step, 0, size() - 1)] >= 128


func pack() -> String:
	var bytes := PackedByteArray()
	bytes.resize(size() * STEP_BYTES)
	for i: int in size():
		bytes.encode_s16(i * STEP_BYTES, roundi(_spots[i].x * FINENESS))
		bytes.encode_s16(i * STEP_BYTES + 2, roundi(_spots[i].y * FINENESS))
		bytes[i * STEP_BYTES + 4] = _looks[i]
	return Marshalls.raw_to_base64(bytes)


## Null if it's missing or damaged.
static func unpack(saved: Variant) -> RunPath:
	# Checked first, because Godot reports an error for letters that aren't base64.
	if not saved is String or RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$").search(saved as String) == null or (saved as String).length() % 4 != 0:
		return null
	var bytes: PackedByteArray = Marshalls.base64_to_raw(saved as String)
	if bytes.is_empty() or bytes.size() % STEP_BYTES != 0:
		return null
	var path := RunPath.new()
	for at: int in range(0, bytes.size(), STEP_BYTES):
		var look: int = bytes[at + 4]
		if (look & 127) >= POSES.size():
			return null
		path._spots.append(Vector2(bytes.decode_s16(at), bytes.decode_s16(at + 2)) / FINENESS)
		path._looks.append(look)
	return path
