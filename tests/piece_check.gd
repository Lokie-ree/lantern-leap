extends Node2D
## A scripted runner times each piece against the Brief's time rules. Run it after changing a piece
## or the player:
## "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/piece_check.tscn
## It loads the same piece scenes you play, so what gets timed is what gets played.
## To time one piece, add "-- gap", "-- lip", "-- hook", "-- half", "-- back", "-- crumble", "-- trap" or "-- pit" to the end.

const TILE: float = 16.0
const STEPS_PER_SECOND: float = 60.0
const PLAYER: PackedScene = preload("res://scenes/player.tscn")
const HALF_WIDTH: float = 6.0 / TILE
const FULL_HOLD: int = 60
## Where the runner starts, in fractions of a step. Averaging over these takes grid luck out.
const NUDGES: Array[float] = [0.0, 0.25, 0.5, 0.75]

var _player: Player
var _piece: Piece
var _failed: bool = false
## Steps before a try counts as stuck. The switchback is long, so it gets more.
var _give_up: int = 360


## What happened on one try.
class Try:
	var seconds: float = INF
	## True if you never dropped well below top speed after the start post.
	var kept_speed: bool = true

	func made_it() -> bool:
		return seconds < INF


func _ready() -> void:
	_player = PLAYER.instantiate() as Player
	_check("Hitbox is 12 x 24 px", ((_player.get_node("Shape") as CollisionShape2D).shape as RectangleShape2D).size == Vector2(12, 24))
	_check("Air acceleration is 15", is_equal_approx(_player.air_acceleration, 15.0))
	add_child(_player)
	var only: PackedStringArray = OS.get_cmdline_user_args()
	if only.is_empty() or "gap" in only:
		await _check_gap()
	if only.is_empty() or "lip" in only:
		await _check_lip()
	if only.is_empty() or "hook" in only:
		await _check_skip_and_hook()
	if only.is_empty() or "half" in only:
		await _check_half_press()
	if only.is_empty() or "back" in only:
		await _check_switchback()
	if only.is_empty() or "crumble" in only:
		await _check_crumble()
	if only.is_empty() or "trap" in only:
		await _check_trapdoor()
	if only.is_empty() or "pit" in only:
		await _check_pit()
	print("PIECE CHECK ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


func _check_gap() -> void:
	_load_piece("gap")
	var good: Array[Try] = []
	var window: float = await _window(func(late: int, nudge: float) -> Try: return await _edge_jumps([4.0], [late], FULL_HOLD, nudge), -30, good)
	print("Gap: %.2f s, flat ground %.2f s, take-off window %.2f s" % [_fastest(good), _flat(), window])
	_check("Gap: the window is easy (0.3 s or more)", window >= 0.3)
	_check("Gap: jumping it costs no time", _fastest(good) - _flat() < 0.05)


func _check_lip() -> void:
	_load_piece("lip")
	var held: Try = await _edge_jumps([4.0], [0], FULL_HOLD, 0.0)
	_check("Lip: a full jump from the edge clips it", held.made_it() and not held.kept_speed)
	var good: Array[Try] = []
	for hold: int in [1, 4, 8, 12, 16, FULL_HOLD]:
		var clean: Array[Try] = []
		var window: float = await _window(func(late: int, nudge: float) -> Try: return await _edge_jumps([4.0], [late], hold, nudge), -30, clean, true)
		print("Lip: hold jump %s, clean take-off window %.2f s" % ["all the way" if hold == FULL_HOLD else "%.2f s" % (hold / STEPS_PER_SECOND), window])
		good.append_array(clean)
	print("Lip: clean %.2f s, clipped %.2f s, flat ground %.2f s" % [_fastest(good), held.seconds, _flat()])
	_check("Lip: there's a clean way through", not good.is_empty())
	_check("Lip: clipping it costs time", held.seconds - _fastest(good) >= 0.2)


func _check_skip_and_hook() -> void:
	_load_piece("hook")
	var good: Array[Try] = []
	var window: float = await _window(func(late: int, nudge: float) -> Try: return await _edge_jumps([4.0, 18.0], [late, -3], FULL_HOLD, nudge), -20, good, true)
	var skip: float = _fastest(good)
	var mashed: Try = await _mash()
	_check("Hook: holding right and mashing jump doesn't get you out", not mashed.made_it())
	var hooks: Array[float] = await _hooks()
	_check("Hook: there's a way out", not hooks.is_empty())
	if hooks.is_empty():
		return
	print("Skip: %.2f s, flat ground %.2f s, take-off window %.2f s" % [skip, _flat(), window])
	print("Hook: %.2f s at best, %.2f s typical (%d ways out found)" % [hooks[0], hooks[hooks.size() / 2], hooks.size()])
	print("Skip saves %.2f s against a perfect hook" % (hooks[0] - skip))
	_check("Skip: saves 0.5 s or more", hooks[0] - skip >= 0.5)
	_check("Skip: the window is near 0.14 s", absf(window - 0.14) <= 0.03)


## Too short falls in, too long hits the roof. Somewhere between is the skip.
func _check_half_press() -> void:
	_load_piece("half_press")
	var good: Array[Try] = []
	var windows: Dictionary[int, float] = {}
	for hold: int in [1, 4, 6, 8, 9, 10, 11, 12, 13, 14, 16, 20, FULL_HOLD]:
		windows[hold] = await _window(func(late: int, nudge: float) -> Try: return await _edge_jumps([4.0, 18.0], [late, -3], hold, nudge, FULL_HOLD), -20, good, true)
		print("Half-press: hold jump %s, take-off window %.2f s" % ["all the way" if hold == FULL_HOLD else "%.2f s" % (hold / STEPS_PER_SECOND), windows[hold]])
	var skip: float = _fastest(good)
	var hooks: Array[float] = await _hooks()
	_check("Half-press: there's a way out underneath", not hooks.is_empty())
	if hooks.is_empty():
		return
	print("Half-press: %.2f s, flat ground %.2f s. Underneath: %.2f s at best, %.2f s typical" % [skip, _flat(), hooks[0], hooks[hooks.size() / 2]])
	_check("Half-press: a tap falls short", windows[1] == 0.0)
	_check("Half-press: half a press beats a full one", windows[10] >= 2.0 * windows[FULL_HOLD])
	_check("Half-press: saves 0.5 s or more", hooks[0] - skip >= 0.5)


## Miss the gap and the way out runs right, back left, then right again.
func _check_switchback() -> void:
	_load_piece("switchback")
	_give_up = 600
	var good: Array[Try] = []
	var window: float = await _window(func(late: int, nudge: float) -> Try: return await _edge_jumps([4.0, 17.0], [late, -3], FULL_HOLD, nudge), -20, good, true)
	var over: float = _fastest(good)
	var mashed: Try = await _mash()
	_check("Switchback: holding right and mashing jump doesn't get you out", not mashed.made_it())
	# Each jump on its own: how many steps can you wait after turning around, and still make it?
	var ways: Array[float] = []
	var first: int = 0
	var second: int = 0
	for wait: int in range(0, 40, 2):
		var one: Try = await _switchback(24.6, wait, 18.4, 8)
		first += 2 if one.made_it() else 0
		ways.append(one.seconds)
		one = await _switchback(24.6, 16, 18.4, wait)
		second += 2 if one.made_it() else 0
		ways.append(one.seconds)
	for turn: float in [24.0, 24.6, 25.2]:
		for wait: int in [6, 10, 14]:
			for back: float in [18.4, 19.2, 20.0]:
				ways.append((await _switchback(turn, wait, back, 6)).seconds)
	var around: float = ways.min()
	print("Switchback: over the gap %.2f s, flat ground %.2f s, take-off window %.2f s" % [over, _flat(), window])
	print("Switchback: around it %.2f s at best, first jump window %.2f s, second %.2f s" % [around, first / STEPS_PER_SECOND, second / STEPS_PER_SECOND])
	_check("Switchback: there's a way out", around < INF)
	_check("Switchback: missing costs 0.5 s or more", around - over >= 0.5)
	_check("Switchback: both jumps on the way out are easy (0.3 s or more)", mini(first, second) / STEPS_PER_SECOND >= 0.3)
	_give_up = 360


## Jump onto a floor that falls away, then hop its hole under the low rock without stopping to line up.
func _check_crumble() -> void:
	_load_piece("crumble")
	var floor_tiles := _piece.get_node("Floor") as Crumble
	var whole: int = floor_tiles.get_used_cells().size()
	var good: Array[Try] = []
	var windows: Dictionary[int, float] = {}
	for hold: int in [1, 3, 5, FULL_HOLD]:
		windows[hold] = await _window(func(late: int, nudge: float) -> Try: return await _edge_jumps([4.0, 14.0], [-3, late], FULL_HOLD, nudge, hold), -20, good)
		print("Crumble: hold the hop %s, take-off window %.2f s" % ["all the way" if hold == FULL_HOLD else "%.2f s" % (hold / STEPS_PER_SECOND), windows[hold]])
	_check("Crumble: running through never costs speed", good.all(func(one: Try) -> bool: return one.kept_speed))
	_check("Crumble: a short hop is easier than a full press", windows[3] >= 0.14 and windows[FULL_HOLD] < windows[3])
	var fallen: int = whole - floor_tiles.get_used_cells().size()
	_check("Crumble: the floor falls behind you", fallen > 0)
	# Land, let go of the stick for a moment, then carry on.
	var longest: int = -1
	for pause: int in range(0, 40, 2):
		var one: Try = await _hesitate(pause)
		if one.made_it():
			longest = pause
	print("Crumble: %.2f s across, flat ground %.2f s. Longest you can let go and still get across: %s" % [_fastest(good), _flat(), "none" if longest < 0 else "%.2f s" % (longest / STEPS_PER_SECOND)])
	_check("Crumble: stopping drops you", longest / STEPS_PER_SECOND < floor_tiles.countdown)
	floor_tiles.regrow()
	_check("Crumble: a fresh run gets the whole floor back", floor_tiles.get_used_cells().size() == whole)


## Three ways on: jump the gap, stop and let the floor drop you into the tunnel, or miss and climb out.
## Stopping has to cost something, and missing has to cost more, or there's nothing to choose.
func _check_trapdoor() -> void:
	_load_piece("trapdoor")
	_give_up = 600
	var good: Array[Try] = []
	var window: float = await _window(func(late: int, nudge: float) -> Try: return await _edge_jumps([14.0, 27.0], [late, -3], FULL_HOLD, nudge), -14, good, true)
	var over: float = _fastest(good)
	var drops: Array[float] = []
	var stops: int = 0
	for stop: float in [6.5, 7.5, 8.5, 9.5, 10.5, 11.5]:
		var one: Try = await _let_it_drop(stop)
		stops += 1
		if one.made_it():
			drops.append(one.seconds)
	var ways: Array[float] = []
	for turn: float in [34.0, 34.6, 35.2]:
		for wait: int in [6, 10, 14]:
			for back: float in [28.4, 29.2, 30.0]:
				ways.append((await _switchback(turn, wait, back, 6)).seconds)
	var missed: float = ways.min()
	_check("Trapdoor: stop anywhere on it and you still get through", drops.size() == stops)
	_check("Trapdoor: there's a way out of a miss", missed < INF)
	if drops.is_empty() or missed == INF:
		return
	var drop: float = drops.min()
	print("Trapdoor: jump %.2f s, flat ground %.2f s, take-off window %.2f s" % [over, _flat(), window])
	print("Trapdoor: let it drop you %.2f to %.2f s, miss the jump %.2f s at best" % [drop, drops.max(), missed])
	# Jumping wins on average once p x over + (1 - p) x missed is less than drop.
	print("Trapdoor: the jump is the better bet if you land it more than %.0f%% of the time" % (100.0 * (missed - drop) / (missed - over)))
	_check("Trapdoor: the jump costs no time", over - _flat() < 0.05)
	_check("Trapdoor: the jump is as hard as a skip", absf(window - 0.14) <= 0.03)
	_check("Trapdoor: letting it drop you costs 0.5 s or more", drop - over >= 0.5)
	_check("Trapdoor: a miss costs at least 1 s more than that", missed - drop >= 1.0)
	_give_up = 360


func _check_pit() -> void:
	_load_piece("pit")
	var over: Array[Try] = []
	var window: float = await _window(func(late: int, nudge: float) -> Try: return await _edge_jumps([4.0], [late], FULL_HOLD, nudge), -30, over, true)
	var through: Array[Try] = []
	for step: int in 30:
		# Drop in, then jump out from here.
		var one: Try = await _edge_jumps([5.5 + step * 0.15], [0], FULL_HOLD, 0.0)
		if one.made_it():
			through.append(one)
	print("Pit: jumped clean over in a %.2f s window, dropped through in %.2f s at best (%d ways), flat ground %.2f s" % [window, _fastest(through), through.size(), _flat()])
	_check("Pit: dropping in costs 0.3 s or more", _fastest(through) - _flat() >= 0.3)
	_check("Pit: jumping clean over it is as hard as a skip, or worse", window <= 0.15)


# --- Ways of playing -------------------------------------------------------------------------

## Holds right and jumps at each edge. "late" is how many steps after the last step on the floor.
## "hold" is for the first jump. "then_hold" is for the ones after it, if they're different.
func _edge_jumps(edges: Array, late: Array, hold: int, nudge: float, then_hold: int = -1) -> Try:
	var per_step: float = _player.top_speed / STEPS_PER_SECOND
	var next: Array[int] = [0]  # arrays are shared with the function below, plain numbers aren't
	var held: Array[int] = [0]
	return await _play(nudge, func() -> void:
		Input.action_press("move_right")
		if held[0] > 0:
			held[0] -= 1
			if held[0] == 0:
				Input.action_release("jump")
		var at: int = next[0]
		if at < edges.size() and _x() - HALF_WIDTH + per_step >= float(edges[at]) + int(late[at]) * per_step:
			Input.action_release("jump")
			Input.action_press("jump")
			held[0] = hold if at == 0 or then_hold < 0 else then_hold
			next[0] += 1)


func _mash() -> Try:
	var step: Array[int] = [0]
	return await _play(0.0, func() -> void:
		Input.action_press("move_right")
		step[0] += 1
		if _x() > 5.0 and step[0] % 2 == 0:
			Input.action_press("jump")
		elif step[0] % 30 == 1:
			Input.action_release("jump"))


## Every way out of the hook a scripted runner finds, fastest first.
func _hooks() -> Array[float]:
	var found: Array[float] = []
	for turn: float in [19.0, 19.5, 20.0, 20.5, 21.0, 21.5]:
		for wait: int in [0, 3, 6, 9, 12, 15]:
			for run: int in [0, 3, 6]:
				var one: Try = await _hook(turn, wait, run)
				if one.made_it():
					found.append(one.seconds)
	found.sort()
	return found


## Drops into the pit, turns back left at "turn", jumps onto the shelf, then jumps right over the wall.
func _hook(turn: float, wait: int, run: int) -> Try:
	var since: Array[int] = [-1, -1]  # steps since turning, steps since landing on the shelf
	return await _play(0.0, func() -> void:
		if since[0] < 0 and _x() < turn:
			Input.action_press("move_right")
			return
		since[0] += 1
		var on_shelf: bool = _player.is_on_floor() and _player.position.y < 3.0 * TILE and since[0] > wait + 5
		if since[1] < 0 and not on_shelf:
			Input.action_release("move_right")
			Input.action_press("move_left")
			if since[0] == wait:
				Input.action_press("jump")
			return
		since[1] += 1
		Input.action_release("move_left")
		Input.action_press("move_right")
		if since[1] == 0:
			Input.action_release("jump")
		if since[1] == run:
			Input.action_press("jump"))


## Drops in, turns back left at "turn", jumps to the shelf, runs left to "back", then jumps out to the right.
func _switchback(turn: float, wait: int, back: float, pause: int) -> Try:
	var since: Array[int] = [-1, -1]  # steps since the first turn, steps since the second
	return await _play(0.0, func() -> void:
		var going_left: bool = since[0] >= 0 and since[1] < 0
		if since[0] < 0 and _x() >= turn:
			since[0] = 0
			going_left = true
		elif going_left:
			since[0] += 1
			if _player.is_on_floor() and _player.position.y < 3.0 * TILE and _x() <= back:
				since[1] = 0
				going_left = false
				Input.action_release("jump")
		elif since[1] >= 0:
			since[1] += 1
		Input.action_release("move_right" if going_left else "move_left")
		Input.action_press("move_left" if going_left else "move_right")
		if going_left and since[0] == wait or since[1] == pause + 1:
			Input.action_press("jump"))


## Lets go of the stick at "stop", waits for the floor to fall, then runs on. Never jumps.
func _let_it_drop(stop: float) -> Try:
	return await _play(0.0, func() -> void:
		if _x() < stop or _player.position.y > 0.0:
			Input.action_press("move_right")
		else:
			Input.action_release("move_right"))


## Jumps onto the crumble, lets go of the stick at tile 11 for some steps, then runs and hops the hole.
func _hesitate(pause: int) -> Try:
	var waited: Array[int] = [0]
	var jumps: Array[int] = [0]
	return await _play(0.0, func() -> void:
		var stopping: bool = _x() >= 11.0 and _player.is_on_floor() and waited[0] < pause
		if stopping:
			waited[0] += 1
			Input.action_release("move_right")
		else:
			Input.action_press("move_right")
		if jumps[0] == 0 and _x() >= 3.9 or jumps[0] == 1 and _x() >= 13.9:
			Input.action_release("jump")
			Input.action_press("jump")
			jumps[0] += 1
		elif jumps[0] == 2 and _x() >= 14.3:
			Input.action_release("jump"))


# --- Plumbing --------------------------------------------------------------------------------

func _load_piece(file: String) -> void:
	if _piece:
		_piece.free()
	_piece = (load("res://scenes/pieces/%s.tscn" % file) as PackedScene).instantiate() as Piece
	add_child(_piece)


func _x() -> float:
	return _piece.tiles_in(_player.position.x)


## Runs one try. "choose" is called before every physics step to press and release actions.
func _play(nudge: float, choose: Callable) -> Try:
	for action: String in ["move_left", "move_right", "jump"]:
		Input.action_release(action)
	get_tree().call_group(Crumble.GROUP, "regrow")
	_player.position = _piece.start_position() + Vector2(nudge * _player.top_speed * TILE / STEPS_PER_SECOND, 0.0)
	_player.velocity = Vector2.ZERO
	for i: int in 3:
		await get_tree().physics_frame
	var result := Try.new()
	var before: float = _x()
	var started: float = 0.0
	for step: int in _give_up:
		choose.call()
		await get_tree().physics_frame
		var now: float = _x()
		if before < 0.0 and now >= 0.0:
			started = step - 1 + inverse_lerp(before, now, 0.0)
		if now > 0.0 and _player.speed_share() < 0.9:
			result.kept_speed = false
		if now >= _piece.length:
			result.seconds = (step - 1 + inverse_lerp(before, now, float(_piece.length)) - started) / STEPS_PER_SECOND
			break
		if _player.position.y > _piece.miss_depth * TILE:
			break
		before = now
	return result


## Tries every take-off step from "earliest" to past the last coyote step, and returns how many
## seconds of them work. The tries that worked are added to "good".
func _window(attempt: Callable, earliest: int, good: Array[Try], need_speed: bool = false) -> float:
	var worked: int = 0
	for nudge: float in NUDGES:
		for late: int in range(earliest, 9):
			var one: Try = await attempt.call(late, nudge)
			if one.made_it() and (one.kept_speed or not need_speed):
				worked += 1
				good.append(one)
	return worked / float(NUDGES.size()) / STEPS_PER_SECOND


func _fastest(tries: Array[Try]) -> float:
	var best: float = INF
	for one: Try in tries:
		best = minf(best, one.seconds)
	return best


func _flat() -> float:
	return _piece.flat_seconds(_player.top_speed)


func _check(label: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("%s %s" % ["ok  " if ok else "FAIL", label])
