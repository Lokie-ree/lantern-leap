extends Node2D
## Measures the real player against the Brief's jump numbers. Run it after any change to the jump:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/jump_check.tscn
## Course sizes come from these numbers, so if one moves on purpose, update the Brief's table too.

const TILE: float = 16.0
const PLAYER: PackedScene = preload("res://scenes/player.tscn")
const HALF_WIDTH: float = 6.0

var _player: Player
var _failed: bool = false


func _ready() -> void:
	# A floor from x = -40 to 0 tiles, then nothing.
	var floor_block := Block.new()
	floor_block.tiles = Vector2i(40, 2)
	floor_block.position = Vector2(-40 * TILE, 0)
	add_child(floor_block)

	var run_up: int = await _time_to_top_speed()
	_report("Seconds to top speed", run_up / 60.0, 0.3, 0.02)

	var full: Vector3 = await _jump_on_flat(60)
	_report("Full jump, peak", full.x, 3.35, 0.05)
	_report("Full jump, carry at top speed", full.y, 6.6, 0.16)
	_report("Full jump, seconds in the air", full.z, 0.73, 0.02)

	var tap: Vector3 = await _jump_on_flat(1)
	_report("Tap hop, peak", tap.x, 0.8, 0.05)
	_report("Tap hop, carry at top speed", tap.y, 3.3, 0.16)

	_report("Widest gap from the edge", await _widest_gap(0), 7.35, 0.16)
	_report("Widest gap with all the coyote time", await _widest_gap(6), 8.25, 0.16)
	var too_late: float = await _widest_gap(7)
	_check("One step past coyote time, no jump", too_late < 5.0)
	_check("A standing jump fails a 5-tile gap", await _standing_gap() < 5.0)
	_check("A jump pressed 6 steps early still fires", await _buffered(6))
	_check("A jump pressed 8 steps early doesn't", not await _buffered(8))
	_check("A jump pressed just before a restart stays in the old run", not await _hops_after_restart())

	print("JUMP CHECK ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


func _report(label: String, got: float, wanted: float, slack: float) -> void:
	var ok: bool = absf(got - wanted) <= slack
	_failed = _failed or not ok
	print("%s %s: %.2f (Brief: %.2f)" % ["ok  " if ok else "FAIL", label, got, wanted])


func _check(label: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("%s %s" % ["ok  " if ok else "FAIL", label])


func _step() -> void:
	await get_tree().physics_frame


## A fresh player standing still, with its back edge at the given tile.
func _spawn(back_edge_tiles: float) -> void:
	if _player:
		_player.free()
	for action: String in ["move_left", "move_right", "jump"]:
		Input.action_release(action)
	_player = PLAYER.instantiate() as Player
	_player.position = Vector2(back_edge_tiles * TILE + HALF_WIDTH, -12.0)
	add_child(_player)
	for i: int in 5:
		await _step()


func _time_to_top_speed() -> int:
	await _spawn(-39)
	Input.action_press("move_right")
	var steps: int = 0
	while _player.speed_share() < 1.0 and steps < 120:
		await _step()
		steps += 1
	return steps - 1  # the first step only delivers the button press


## Runs up, jumps holding for some steps, and returns (peak, carry, seconds in the air).
func _jump_on_flat(hold_steps: int) -> Vector3:
	await _spawn(-39)
	Input.action_press("move_right")
	for i: int in 40:
		await _step()
	var from: Vector2 = _player.position
	Input.action_press("jump")
	if hold_steps == 1:
		Input.action_release("jump")
	var peak: float = 0.0
	var steps: int = 0
	await _step()
	from = _player.position
	while steps < 120:
		await _step()
		steps += 1
		peak = maxf(peak, from.y - _player.position.y)
		if _player.is_on_floor():
			break
	return Vector3(peak / TILE, (_player.position.x - from.x) / TILE, steps / 60.0)


## Runs off the edge, jumps some steps after leaving it, and returns the widest gap that would clear.
func _widest_gap(late_steps: int) -> float:
	await _spawn(-20)
	Input.action_press("move_right")
	# The last step where the back edge is still on the floor.
	var per_step: float = _player.top_speed * TILE / 60.0
	while _player.position.x - HALF_WIDTH + per_step < 0.0:
		await _step()
	# Steps land up to 0.15 tiles short of the exact edge. Take that bit of luck out of the result.
	var short_of_edge: float = -(_player.position.x - HALF_WIDTH) / TILE
	for i: int in late_steps:
		await _step()
	Input.action_press("jump")
	return await _front_edge_at_floor_height() + short_of_edge


func _standing_gap() -> float:
	await _spawn(-0.05)
	Input.action_press("move_right")
	Input.action_press("jump")
	return await _front_edge_at_floor_height()


## How far the front edge gets before the feet drop below the floor's height.
func _front_edge_at_floor_height() -> float:
	var before: Vector2 = _player.position
	var has_risen: bool = false
	for i: int in 90:
		await _step()
		has_risen = has_risen or _player.velocity.y < 0.0
		if has_risen and _player.position.y > -12.0 and _player.velocity.y > 0.0:
			break
		before = _player.position
		if not has_risen and _player.position.y > 3.0 * TILE:
			return 0.0  # never jumped
	# The feet passed floor height partway through this step, so find where.
	var part: float = inverse_lerp(before.y, _player.position.y, -12.0)
	return (lerpf(before.x, _player.position.x, part) + HALF_WIDTH) / TILE


## Presses jump again in the air, then gets put back at the start. Did the runner hop there?
func _hops_after_restart() -> bool:
	await _spawn(-20)
	Input.action_press("jump")
	for i: int in 15:
		await _step()
	Input.action_release("jump")
	Input.action_press("jump")
	for i: int in 2:
		await _step()
	_player.place(Vector2(-30 * TILE, -12.0))
	for i: int in 10:
		await _step()
		if _player.velocity.y < 0.0:
			return true
	return false


## Presses jump again some steps before landing. Did a second jump come out?
func _buffered(early_steps: int) -> bool:
	await _spawn(-20)
	Input.action_press("jump")
	await _step()
	var air_steps: int = 0
	while air_steps < 120:
		await _step()
		air_steps += 1
		if _player.is_on_floor():
			break
	Input.action_release("jump")
	await _spawn(-20)
	Input.action_press("jump")
	await _step()
	for i: int in air_steps - early_steps:
		await _step()
	Input.action_release("jump")
	Input.action_press("jump")
	for i: int in early_steps + 6:
		await _step()
	return _player.position.y < -12.0 - TILE * 0.5 and _player.velocity.y < 0.0
