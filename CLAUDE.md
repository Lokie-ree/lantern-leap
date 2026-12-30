# CLAUDE.md — Lantern Leap

Small 2D Godot run-and-jump racer, the last of the Lantern trilogy (Drift, Echo, Leap). The design source of truth is `GAME_BRIEF.md`. Read it before changing gameplay.

## Engine & language
- **Godot 4.7.2, GDScript only.** Never use Godot 3 syntax:
  - `@export`, `@onready`, `@tool` (not `export`, `onready`, `tool`)
  - `CharacterBody2D` + `velocity` + `move_and_slide()` with no arguments (not `KinematicBody2D`)
  - `signal_name.connect(callable)` and `signal_name.emit()` (not `connect("sig", self, "fn")` or `emit_signal`)
  - `await` (not `yield`); `queue_redraw()` (not `update()`)
- Use static typing on variables, parameters, and return types (`var speed: float = 10.0`, `-> void`).
- If an expression's type can't be inferred (dynamic node access), use an explicit type instead of `:=`.

## Input: touch, keyboard, and controller, always
- Gameplay reads **named actions** from the Input Map (Project Settings → Input Map), never raw keys or buttons. Every action has a touch, keyboard, and controller way in. Touch is turned into the same actions in one place, so gameplay never asks which device was used.

| Action | Touch | Keyboard | Controller |
| --- | --- | --- | --- |
| `move_left`, `move_right` | Drag on the left half | A/D, arrow keys | Left stick, D-pad |
| `jump` (hold for higher) | Touch and hold the right half | Space, W, Up | A / Cross |
| `confirm` (begin, go again) | Tap the right half (anywhere on the title) | Enter, Space | A / Cross |
| `restart` | Small target in the top right corner | R | Start / Options |
| `lights` (the dark switch) | Small target in the top left corner | L | Y / Triangle |

- Movement snaps to full speed input past a small deadzone. No analog slow-walk.
- A new action needs all three in the same change. A change that adds or alters input isn't done until it's been tried on all three.

## Tuning rules
- Every gameplay number (speeds, jump heights, timers, colors) is an `@export` variable, grouped with `@export_group`. Don't hard-code magic numbers in logic.
- Give each export a `##` doc comment so it shows a tooltip in the Inspector.
- Change values in the scene or the Inspector. Change script defaults only when the new value should apply everywhere.

## Project conventions
- Scripts live in `scripts/`, scenes in `scenes/`. The game starts in `scenes/title.tscn`, which starts a whole run: every course in `Run.COURSES`, in order. `#fork` at the end of the web address (or `-- fork` on the command line) opens only the Fork, and `#ledge`, `#roof` and `#bridge` do the same for the others. `#gym` (or `-- gym`) opens the piece gym, for trying a piece on a phone. `#lights` plays the end screen's lights going out, with made-up medals and its own save file. Each obstacle is its own scene in `scenes/pieces/`, playable in `scenes/piece_gym.tscn` (open it in the editor and press F6). Courses in `scenes/courses/` get painted from the ones that pass, on a `TileMapLayer` that uses `art/cave_tiles.tres`.
- Each course has one `CourseData` file in `courses/`: its name, scene, trick, version, tune and medal times. Change medal times and notes there, in the Inspector. The tune needs one note for each lantern that isn't steady, from left to right, in half steps from the chime (12 is an octave). When a course gets easier or harder, raise its `version`, so bests from the old one stop counting.
- Autoloads: `Touch` (fingers into named actions), `Sfx` (every sound, by name, made in code by `scripts/tone.gd`), `Run` (the course order, this run's splits, your best run, each course's best, the run count, the input used, whether you've been shown the dark, and the save file) and `Fade` (the moment between courses: ahead or behind, and the scene swap). A run's time is the sum of its splits. There's no second clock.
- Tests that finish a course point `Run.save_path` at a file of their own, so they never touch real bests.
- The player only sends signals (`landed`, `dropped`, `lantern_lit`...). `scripts/feel.gd` listens and does the sounds, dust and squash, so feel work never touches the jump.
- A course with a `GateShow` (`scenes/gate_show.tscn`) plays your run back at the gate before the fade or the end screen. All four have one. A new course needs its own, just before the Camera in its scene, with `view_middle` set so the whole course fits on screen. `scripts/gate_show.gd` writes the run into an `Animation` while you play, and a second, hand-made timeline moves the view. It starts after the time is saved, so it can't change one.
- A course with a `Guide` (`scenes/guide.tscn`, just before the Player) sends your best run in the light ahead of you in the dark, carrying the big light, while your own gets smaller. Only Ledge has one, on trial. `scripts/run_path.gd` is the recorded run, saved with that course's best. After changing any of it, run `tests/guide_check.tscn` the way you run the checks below. It must end with `GUIDE CHECK PASSED`.
- Crumbling floor is a `TileMapLayer` of its own with `scripts/crumble.gd` on it: every tile painted there falls 0.35 s after you touch it. Anything that restarts a run also calls `regrow` on the `crumbles` group. The gym and `scripts/course.gd` both do.
- One tile is 16 px. Every course edge sits on the tile grid. Sizes and times in the Brief are in tiles and seconds.
- Clock and physics count fixed steps, never screen frames.
- The web build lives in `web/`, committed so Vercel can serve it. Rebuild it whenever the game changes, then commit it: `"C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe" --headless --path . --export-release "Web" web/index.html`
- All art is drawn by scripts in `tools/`, never by hand in the `.png` or `.tres`: `make_slate_tiles.gd` (rock), `make_crumble_tiles.gd` (the floor that falls), `make_runner.gd`, `make_lanterns.gd` (and the soft glow), `make_gate.gd` and `make_light_bridge.gd`. The top of each says how to run it. Change the look there, run it again and import. Art never changes a hitbox, and it never blocks code.
- Slate is cut from a pattern 8 tiles wide and 8 tall, so a tile's picture depends on where it sits: column `x mod 8` and row `y mod 8`, plus 8 columns if it's a floor top. Paint it any other way and the facets stop lining up.
- The title and the end screen stand in front of the same cave: `scripts/painted_cave.gd`, which `title_cave.gd` and `end_cave.gd` extend. Text on both starts each line with a capital, never uses all caps, and is amber only for a new best. The end screen mirrors around the middle, so anything added on one side needs a partner on the other.
- `scripts/warm_up.gd` runs on the title and draws one invisible speck of every kind of drawing, so the browser builds its shaders while loading, not mid-run. If you add a new kind (a custom shader, a new blend mode, a new kind of light), add it there too.
- Never edit the `.godot/` folder.

## Verification (required after every change)
Run from the project folder (adjust the Godot path if needed):

```
"C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe" --headless --path . --quit
```

For a runtime smoke test that runs about 2 seconds of gameplay logic:

```
"C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe" --headless --path . --quit-after 120 res://scenes/courses/ledge.tscn
```

A change counts as done only when the output has **no** `SCRIPT ERROR`, `Parse Error`, or `ERROR:` lines. If any appear, fix them and run again before reporting back.

After any change to the player, also measure the jump. It must end with `JUMP CHECK PASSED`, because every course is sized from these numbers:

```
"C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/jump_check.tscn
```

After any change to the player or a piece, time the pieces too. It must end with `PIECE CHECK PASSED`. Add `-- gap`, `-- lip`, `-- hook`, `-- half`, `-- back`, `-- crumble`, `-- trap` or `-- pit` to time just one:

```
"C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/piece_check.tscn
```

After any change to the player or a course, time every route through it. It must end with `COURSE CHECK PASSED`. Add `-- lit`, `-- forward`, `-- jump`, `-- dark` or `-- early` to time just one:

```
"C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/course_check.tscn
```

The Fork has its own check. It must end with `FORK CHECK PASSED`. Add `-- top`, `-- light`, `-- safe`, `-- falls`, `-- crumble`, `-- bottom` or `-- roof` to run one part:

```
"C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/fork_check.tscn
```

Low Roof has its own too. It must end with `ROOF CHECK PASSED`. Add `-- gaps`, `-- top` or `-- falls` to run one part:

```
"C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/roof_check.tscn
```

So does Bridge. It must end with `BRIDGE CHECK PASSED`. Add `-- gaps`, `-- top`, `-- drop`, `-- miss` or `-- falls` to run one part:

```
"C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/bridge_check.tscn
```

After changing a course file in `courses/`, check it. It must end with `MEDAL CHECK PASSED`:

```
"C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/medal_check.tscn
```

After changing the title, the end screen or any input, check beginning and going again on all three. They must end with `TITLE CHECK PASSED` and `END CHECK PASSED`:

```
"C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/title_check.tscn
"C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/end_check.tscn
```

After changing `scripts/run.gd`, check that saving still works. It must end with `SAVE CHECK PASSED`:

```
"C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/save_check.tscn
```

After changing `scripts/run.gd`, `scripts/fade.gd` or `scripts/course.gd`, play whole runs from the title to the end screen. It must end with `RUN CHECK PASSED`:

```
"C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/run_check.tscn
```

After changing `scripts/gate_show.gd`, `scripts/lantern.gd`, `scripts/light_bridge.gd`, `scripts/crumble.gd` or any course, check that the gate plays back what you did. It must end with `GATE SHOW CHECK PASSED`. Add `-- ledge`, `-- roof`, `-- bridge` or `-- fork` to check just one:

```
"C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/gate_show_check.tscn
```

## Studio rules (how we work)
Randall is the **Director** and makes every creative call. Claude works in three named hats and says which one is talking:
- **Producer:** tracks the phase, the scope lock, and the tuning budget in `studio/PHASE.md`. Says no to new ideas mid-phase and parks them.
- **Designer:** proposes 2–3 options, each checked against the pillars and the Keep/Avoid lists in `GAME_BRIEF.md`.
- **Builder:** writes the GDScript, runs the verification above, and briefly teaches one new Godot concept per change (a node, signal, tween, etc.).

### Five phases, each ending at a gate
1. **Brief:** Question, learning goal, pillars, Features (7 or fewer), Out of scope. Gate: Randall approves the brief. The Features list is then locked.
2. **Core slice:** the smallest playable loop with a way to win and a way to lose. Gate: it runs, and Randall can say whether the core is fun.
3. **Tune and juice:** numbers and feel only, no new features. Gate: tuning budget spent, or Randall says "good enough".
4. **One twist:** only the twist Randall picks. For Lantern Leap, that's the dark: learn it in the light, then run it in the dark. Gate: Randall's own playtest (no student playtests over the break).
5. **Finish:** title, end screen, Play Again, and a "what I learned" note. Gate: the done checklist in `studio/PHASE.md`.
A gate passes only when Randall plays it and says "pass". Never start the next phase before that. (Phase 1 has nothing to play, so its gate is Randall approving the brief.)

### Scope lock and parking lot
- Once a phase starts, its list is fixed. Any new idea (from Randall, Claude, or a student) goes into the **Parking lot** in `GAME_BRIEF.md` with a date. It is only looked at during the next Brief phase.
- Changing a locked item mid-phase is allowed only as a logged decision with a reason in `studio/DECISIONS.md`.

### Refinement budget (caps the polish loop)
- Each tuning target (a speed, a timer, a layout) gets **2 tune rounds**. A round is: change → Randall plays → Randall reacts. Count rounds in `studio/PHASE.md` as they happen.
- After round 2 there are only three outcomes: **keep**, **cut**, or **park** for the next prototype. Log which in `studio/DECISIONS.md`.
- Each phase gets about **3 sittings**. When they run out, the Producer runs a short cut review (what to cut, what to keep), then the gate.

### Working rhythm
- One change per branch and PR. Propose → Randall signs off → build → verify headless → Randall playtests.
- Each new piece gets a phone check before it goes into a course: set the gym's `first` to it, rebuild the web version, push the branch, and send Randall the pull request's Vercel preview link with `#gym` on the end. The preview asks for a Vercel sign-in, which can drop the `#gym`, so the link may need opening twice.
- Every call Randall makes goes in `studio/DECISIONS.md` the same day (date, decision, why). Don't re-open a logged decision unless Randall asks.
- Update `studio/PHASE.md` at the end of each sitting.
- Keep `README.md` current: it's the first thing a visitor sees. When a change affects what players see, the controls, how to run the game or what's finished, update the README in the same PR. Keep tricks and shortcuts out of it, because the game teaches them without words. Its screenshots live in `docs/`, which Godot skips.
- Players can read this repo. Before logging a playtest, paraphrase anything that judges or singles out a person. No names, initials, or relatives. The same goes for the Brief and every other file here.
