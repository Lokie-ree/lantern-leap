# Lantern Leap (Prototype 3): Game Brief

**Approved by Randall, 2026-12-18 (Phase 1 locked). Reopened the same day as a logged decision to add course depth (see Locked decisions). Re-approved 2026-12-21 after the outside review: time rules, piece gym, open twist. Numbers and plans that the build had overtaken were cleaned up 2026-12-26, and again 2026-12-29 with all four courses built.** Approving this locks the Features list (7 items) and the core scope fence. Jump feel, timings, camera offset and room layouts stay open to tune inside Godot.

Randall's third Godot prototype, the final entry in the Lantern trilogy (Lantern Drift → Lantern Echo → Lantern Leap), and the first half of the beginner capstone. Prototype 4 turns this same game into a finished package with course select, pause, settings, real audio and a polished title (Randall, 2026-12-18). Both halves are designed backward from the final course, the Fork.

## Learning goal (Godot)
This one comes first, because learning is the point of this prototype. Each concept has a job here:
1. **Custom Resources + `class_name`** (a data file you design yourself, like a typed JSON file or a Python dataclass saved to disk): one `CourseData` file per course, holding its name, scene, trick and medal times.
2. **Sprites and animation** (`AnimatedSprite2D` for frame-by-frame, `AnimationPlayer` for timed changes to any property): the player's idle, run, jump and fall frames, plus the medal pop and crumbling tiles.
3. **TileMapLayer** (paint a level from a grid of tiles instead of placing shapes by hand): every course is painted. Crumbling tiles get changed while the game runs.
4. **Camera2D** (a view that follows the player): it follows you, looks ahead, and stops at each course's edges.

**Habits:** the debugger (breakpoints, watching values) and `Timer` nodes.

**Reused on purpose,** for more reps with them in a new kind of game: the autoloads (`Run`, `Sfx`, `Touch`), Input Map actions, a state machine (now the player's idle, run, jump and fall), scene instancing, save and load, and fixed steps.

## Question (one bet to check at the playtest)
If nobody explains anything, will players keep finding faster ways through, and go again to try them?

**Because** the first new player to try full runs (2026-12-28) mostly finished on the lowest route, went from over 100 s to about 70 s within 10 runs with no coaching, and asked for more courses. The first version of this Question only counted players who missed the Fork's top route, so it would have missed that.

**Checked at the first student session after the break, on v0.5.** It's a yes if at least 3 of 5 students start another run without being asked, and can then name one thing they'll do differently. Ask only after they've started again, and write down what they say: their explanation matters as much as the count. Counted by hand, along with each player's first and best time.

## One-line pitch
Run and jump through a dark cave. Every course teaches one trick, and its shortcut asks for that trick chained with the ones before it. The Fork asks for all of them.

## Core loop
1. **Run** a course the safe way.
2. **Spot** the fast route above you. The camera keeps you low in the frame so the fast route is on screen.
3. **Try** the trick. If you miss it, you drop to the safe route and lose time, but the run goes on.
4. **Finish, see your splits and medals, and go again faster.**

## Courses (designed backward from the Fork)
| Course | Trick it teaches | Shortcut it hides |
| --- | --- | --- |
| 1. Ledge | Running jump: a wide gap you only clear at full speed | A wider gap near the end: jump it, light a bridge over it (trial), or take the hook underneath |
| 2. Low Roof | Short hop: a rock ceiling with a hanging entrance lip over a gap. Hold jump too long and you clip the lip, kill your momentum, and drop to the slow floor below. No spikes, no new hazard | The half-press: a gap under a low roof that needs a jump held about half as long as a full one |
| 3. Bridge | Crumbling tiles: keep moving | The trapdoor: jump a 7-tile gap at full speed off crumbling tiles, or stop and let them drop you into a safe, slower tunnel |
| 4. The Fork | All three, back to back | The whole top route. Its big gap is as wide as Ledge's, with a tier at stake and no hook underneath. A last gap near the finish needs light, or the hook under it |

Each shortcut chains the new trick with the earlier ones, so the Fork isn't a jump from single tricks to a triple combo (the Lantern Drift L2/L3 trap).

### Depth: how a run-50 player differs from a run-10 player (Randall, 2026-12-18)
Design rule from Echo: **depth comes from many small choices of line, not one big choice of route.** Three layers, all of them level design, not new Features:
1. **Flow (every course).** Speed is earned by the run-up, and every stop, bonk or clumsy landing throws it away. Every gap and ledge becomes a small choice: take off early or late, hold long or short, land running. Gaps are sized from the jump math, with room for a better line.
2. **One visible skip per course.** You can see it from the top route, but it's hard to land (for example, a full-speed, edge-perfect, full-hold long jump over a whole section). Knowing it spreads, but doing it doesn't. Each skip gets tuned so it doesn't break the medal times.
3. **Three tiers on the Fork.** Top (fast, risky), middle (a couple of seconds slower, forgiving), bottom (safe). A miss drops you one tier, so failure is graded. The best route depends on how consistent you are.

**The Fork is many small decisions, not one** (Randall, 2026-12-26). Four lanterns each ask for a lesson from an earlier course: one high over the first gap, one in a nook you turn back for, one past the low rock on the crumbling bridge, and one in a pocket between two rocks. The bridge over the big gap needs all four and spends them as you cross. The last bridge needs three, so jumping the big gap keeps your light for it. (On trial since 2026-12-26 and kept as built 2026-12-27. It used to be any three for the big bridge.)

**Before painting any course, check that the obvious first move isn't the best one.**

The first drawings and beat sheets are out of date: their slow spots and skips saved no time, so don't build from their coordinates. Each course gets painted from pieces timed in the gym.

**Times,** measured by the scripted runners in `tests/` (2026-12-29):

| Course | Best line | Other ways through |
| --- | --- | --- |
| Ledge | 9.03 s with the long jump | 9.32 to 9.53 s with the light, 9.87 s through the hook |
| Low Roof | 9.48 s | 10.45 to 10.80 s after one fall |
| Bridge | 11.27 s | 11.93 to 12.17 s letting the trapdoor drop you, 13.30 s missing its jump |
| The Fork | 14.17 s with three lanterns, the long jump and the last bridge | 16.87 s after a fall to the middle, 21.12 s by the bottom |

The best lines add up to 43.95 s. Run length is an outcome, not a target.

## Measuring stick (Randall 2026-12-18, measured in the game 2026-12-22)
Everything in tiles (16 px) and seconds. Tuning can change these, but course sizes are always chosen relative to the jump, so a jump change resizes gaps by the same math.

**View:** at least 36 × 18 tiles, scaled to fill the whole screen with no borders (Randall, 2026-12-22). Wider screens show more behind you, and taller ones show more above and below. The runner is about 1 × 1.5 tiles. The camera keeps you about 6 tiles above the bottom of the screen (12 tiles visible above you), or 8 on the Fork, so the middle tier shows from the top, and shows about 24 tiles ahead while running (about 2.7 s of warning at top speed).

**Moving:** top speed 9 tiles/s, reached in about 0.3 s (ground acceleration ~30 tiles/s²). Air acceleration about half that (~15 tiles/s²), so a standing jump drifts only ~4 tiles and fails a 5-tile gap. Jump tuned for 3.5 tiles high and 0.4 s to the top (gravity = 2 × height ÷ time² ≈ 44 tiles/s²; falling is 1.5× heavier). Short hop = jump released early (velocity halved). Coyote time and jump buffer 0.1 s each (6 fixed steps). Runner hitbox: 0.75 × 1.5 tiles (12 × 24 px), locked in the piece gym (2026-12-22).

**The numbers every layout uses.** `tests/jump_check.tscn` measures the real player against them. These replace every older 3.5 / 6.5 figure:
- Full jump: peaks at **3.35** tiles, carries **6.6** at full speed, 0.73 s in the air. Tap hop: peaks 0.8, carries 3.3.
- **Widest clearable gap = travel + hitbox width (+ up to 0.9 with coyote time).** At full speed: 7.35 from the edge, 8.25 with all of coyote time.
- **Take-off window for a gap G at full speed ≈ (8.25 − G) tiles**, ÷ 9 for seconds. A 5-tile gap gives 0.36 s (easy); 7 gives 0.14 s; 8 gives 0.03 s (frame-tight). A far side 1 tile lower makes 8 tiles about 0.07 s, measured in Ledge (2026-12-25).
- **Fall carry:** dropping 4 tiles carries you 3.1 tiles forward, 5 tiles carries 3.5, 8 carries 4.4.
- **Crumble:** you fall only when the tile under your front foot falls, so you're safe while speed > 1 tile ÷ countdown (0.35 s → 2.9 tiles/s; 0.2 s → 5 tiles/s).
- **Whole tiles only.** Every edge sits on the 16 px grid; difficulty is tuned with the jump, hitbox and coyote time, not half tiles.

| Thing | Size | Why |
| --- | --- | --- |
| Running-jump gap | 5 tiles | Needs about 64% of top speed; a standing jump fails |
| Visible skip | Sized by take-off window, ~7 to 8 tiles | Ledge's is 8 tiles with the far side 1 lower, about 0.07 s. The Fork uses the same gap, so it's harder because a miss costs a tier, not because the window is tighter. It only counts as a skip if it cuts out distance or a stop |
| Low tunnel | 3 tiles tall | A short hop fits; a full jump bonks |
| Gap between tiers | 4 tiles or more, 6 on the Fork | Higher than a full jump, so a miss is a one-way drop. 6 leaves room to pass under the pit. You can always see the tier below you |
| Course length | Ledge 80 tiles, Low Roof 84, Bridge 100, the Fork 122 | About 9 to 11 s each for the first three, and about 14 s for the Fork |

**Time rules (2026-12-20, from checking the outside review):** time = horizontal distance ÷ speed, and jumping doesn't slow you down. So:
- **A route is slower only if it's longer** (a switchback, or a hook that turns you back left) **or forces a stop** (a bonk, a mistimed wall or pit). Stepping stones don't slow an expert; they're a rhythm and precision test only (gaps of 2+ tiles, or they can be run over).
- **A skip saves time only by cutting out distance or a stop.**
- **One-way tiers:** nothing raised under a gap. Anything you land on below a gap must sit more than 3.35 tiles under the floor above, or you can climb back.
- **Landing zone:** under every gap, the tier below is solid from the gap's start to 4 tiles past its end, so a miss drops exactly one tier.
- Each slow spot and skip is tested once in the piece gym and timed before it's painted into a course.

**Piece gym pass line (Randall, 2026-12-21):** a skip passes if it saves at least 0.5 s against the way around it. (The first version also wanted the window to tighten from about 0.14 s on Ledge to 0.05 s on the Fork. Ledge as built is already about 0.07 s, so that part no longer fits.) A tier passes if it lands within 1 s of its target (Fork middle +3 s, bottom +8 s). Budget: 2 sittings for the gym, and the usual 2 tune rounds per piece, then keep, cut or park.

## The look (Randall, 2026-12-18)
- **The runner:** a small dark figure carrying a lantern. The lantern is the game's only warm color, and it glows brighter at top speed (the speed tell).
- **Palette:** near-black blue background, two dark slate rock tones, lantern amber as the one warm accent, and a faint ember on crumble tiles.
- **The top must look risky; the bottom must look long** (Randall, 2026-12-21, after an early mockup's top route read as "fast and safe"). Thin, high ledges over drops you can't see the bottom of, crumble cracks, far lanterns fading into the dark; the safe route visibly winds.
- **Light to light (route readability):** the safe route is dimly lit the whole way, cool and steady. The fast routes run through darkness, marked only by unlit lanterns spaced along them, so the gaps between lights are visible. Each lantern flares as you pass, leaving a trail that shows your path to anyone watching. Uses Lantern Drift's lights (reused concept). It grew out of early feedback on this Brief.

## Sounds (made in code, as in Echo)
Every sound tells the player something, so a good run *sounds* different from a sloppy one.

**The story** (Randall, 2026-12-28): in the light you learn the song, and in the dark the song is your map. Lanterns guide and teach as much as the sounds do. A missed lantern leaves a hole in the tune, which hints at a way you haven't reached. Once you know a course's tune, the last note you heard tells you where you are.

| Sound | What it tells you |
| --- | --- |
| Footsteps that speed up, plus a low lantern hum at top speed | You've hit full speed (the sound half of the speed tell) |
| Jump: a full jump and a short hop sound different | Which jump you actually did |
| Landing: a soft thump if you land running, a heavier thud if you land stopped | Whether you kept your speed |
| Bonk | You held jump too long under rock |
| Lantern flare: a warm chime, one note per lantern. Each course has its own tune (2026-12-28) | Which course you're on and how far along. A miss leaves a hole. Spectators can hear a good run |
| Drop: a falling whoosh | You lost a tier |
| Crumble: crackle, then gone | Keep moving |
| Skip landed: its own chord | You did the hard thing |
| New best | Echo's new-record moment, reused |

## Title screen and end screen
Plain in layout, and painted to match the courses (2026-12-28). Prototype 4 polishes them.
- **Between courses** (Randall, 2026-12-26): the short moment in the dark shows how far ahead of or behind your best run you are, such as "0.4 ahead". It's what makes the light a real choice later in a run: protect a lead, or jump to catch up.
- **At the gate** (Randall, 2026-12-30, on every course): the cave plays your run back in about two seconds. It goes dim, the view pulls back to the whole course, and a shadow of the runner follows your exact path. Each lantern you lit flares and plays its note in your rhythm, and each one you missed is a silent beat with a pale, empty ring. Crumbling floor falls again behind the shadow, and bridges of light open and close again. With every lantern lit, it ends on the deep chord. The clock is already stopped and your time saved.
- **Title:** the dark, *Lantern Leap*, your best total, and "tap to begin". On a touch screen, a first tap lights a lantern and turns on full screen and sound, and a second one begins (Randall, 2026-12-26).
- **End screen** (Randall, 2026-12-29): the title's cave after the run, with the gate lit and the runner standing in it. Everything mirrors around the middle, like the title:
  - **Top:** the four courses, each with a lantern hanging from a chain, its name, this run's time and "Best: gold". The lantern shows your best medal on that course, collected across runs, and burns brighter the better it is. A time in amber beat your best there.
  - **Middle:** the total, the biggest thing on the screen, and under it "New best" or how far off your best you were.
  - **Corners:** your overall medal on the left, and the Fork route (Safe, Middle, Tried the top, or Fast; see the rule below) on the right. On the rock below them, the run number and the input used, with "Jump to go again" between.
  - **Type, on the title too:** three sizes of text under the title's name (the total, then times and the line under the total, then everything else). Every line starts with a capital and nothing is in all caps. Labels are quieter than their answers. Amber words only mean a new best.
  - **The invite into the dark** (Randall, 2026-12-29): the first time you have at least bronze on all four courses in the light, the lanterns go out one by one and the cave sinks with them. The gate goes last, and then there's only the runner's lantern. It grows, and finds four new lanterns that have never been lit. Nothing says why. It stays dark until you press jump, which lights your own lanterns again, and it only happens once. From then on the half-moon switch glows on this screen, with its key or button under it if you're not on touch. The switch works here at any time: it shows the other cave, with your bests and medals there. Going again starts in whichever one you're looking at.
  - Rivals and your own best drove replay in Echo, so the times come first. The screen ignores input for its first second so jumping across the finish line never skips it. "Go again" skips the title.

## Win and lose
- **Win:** reach the end of the Fork. Everyone who keeps going gets there.
- **Lose the race:** miss your best or a classmate's.
- **A miss:** you fall to the safe route below. There's no death and no restart, only lost time (the same rule as Echo's catch).
- **Fork route label** (everyone starts on the top tier): **Fast** = finished on the top tier; **Tried the top** = got past the tunnel entrance before dropping, which is a fixed spot on the course and not a lantern; otherwise **Middle** or **Safe** by the lowest tier you landed on. Losing a tier is remembered when you land on it, so the drop to the shared finish never counts. Checked in that order, so Tried the top beats Middle.
- **Course bests save right away** (Randall, 2026-12-22): finishing a course saves its best, even if you quit the run later. A blown course still leaves the next one to chase.
- **Restart:** one button restarts the whole run. Practicing one course alone comes with course select in prototype 4.

## Fair-race rules (carried over from Echo)
- The clock starts on your first move.
- **Between courses** (Randall, 2026-12-18): a short, fixed fade with the clock paused, then the next course waits, frozen, until your first move. A run is exactly the sum of four splits, and each course stands alone (prototype 4's course select).
- Clock and physics count fixed steps, not screen frames.
- Leaving the page freezes the run until your next move. Crumble countdowns pause with it (Timers stop while the tree is paused).
- The camera's bottom limit reaches each course's lowest floor (the Fork's switchback at −8).
- Every device sees 24 tiles ahead while running, so nobody gets more warning than anyone else. Safe and fast routes sit close enough to share one landscape frame.
- A changed course clears old bests for that version.
- The end screen says which input was used.
- The end screen ignores taps and presses for its first second, so nobody skips their time by accident.

## Controls
| Action | Touch | Keyboard | Controller |
| --- | --- | --- | --- |
| `move_left`, `move_right` | Drag on the left half (the stick appears under your thumb) | A/D, arrow keys | Left stick, D-pad |
| `jump` (hold for higher) | Touch and hold the right half | Space, W, Up | A / Cross |
| `confirm` (begin, go again) | Tap the right half | Enter, Space | A / Cross |
| `restart` | Small target in the top right corner | R | Start / Options |
| `lights` (the dark switch) | Small target in the top left corner | L | Y / Triangle |

`jump` and `lights` are the new actions. Touch needs press and release on the right half, so a tap is a short hop.

**Feel safeguards, all inputs:** jump buffering (a jump pressed just before landing fires on landing) next to coyote time. Movement snaps to full directional input past a small deadzone (no analog slow-walk on glass), paired with a short, snappy run-up acceleration (~0.25–0.4 s, tuned by building) so a running jump feels distinct from a standstill jump. Top speed has a clear visual tell.

## Design pillars
1. **Safe is slow; fast is brave.** Every course has a route to learn on run one, a route to master on run ten, and lines to perfect on run fifty.
2. **Learn each trick from one safe encounter, with no text.**
3. **A miss costs time, never the run.**
4. **One new trick per course, chained with the ones before it.** The Fork asks for all of them.
5. **Clean dark look.** Sprites stay simple and readable on a phone, and light is the accent color.
6. **Sound matters.** Jump, land, crumble and medal sounds each get real care (made in code, as in Echo; imported audio is prototype 4).

## Features (7 of 7, locked)
1. A run-and-jump player built as a state machine with an `AnimatedSprite2D` (variable jump height, coyote time, jump buffering, full directional input past a small deadzone with short run-up acceleration and a visible top-speed tell), on touch, keyboard and controller
2. Courses painted with `TileMapLayer`, including crumbling tiles that each break on their own countdown
3. A `CourseData` Resource for each course: scene, trick, medal times
4. A `Camera2D` that follows you, looks ahead, keeps you in the lower third so the fast route shows, and stops at course edges
5. Four courses built backward from the Fork, where a miss drops you to the safe route
6. Title screen, one clock for the whole run, whole-run restart, and an end screen (with a 1-second input guard) showing splits, medals, best, run number, input used, and the Fork route (Safe, Middle, Tried the top, or Fast); bests saved
7. **The twist (Phase 4): learn it in the light, then run it in the dark** (Randall, 2026-12-28). In the dark you only see what your lantern reaches: furthest while you run flat out, and each lantern you light widens what you see when you slow down. Same courses, with separate bests. Your best run in the light goes ahead of you as a shadow with a lantern, and your own light is smaller while it leads (Randall, 2026-12-30). The dark itself is already built. The end screen invites players in once they have a medal on every course in the light, because the switch is easy to miss

That's all seven. Anything new goes to the parking lot.

## Build order
Steps 1 to 6 are done (2026-12-28). What's left before v0.5 is in `studio/PHASE.md`.

1. **Repo setup.** One public repo, `lantern-leap` (public OK'd by Randall, 2026-12-21), for Lantern Leap covering both halves, tagged v0.5 at the end of prototype 3 and v1.0 at the end of prototype 4.
2. **The player in one test room:** running, jumping and animation. Check touch hold-to-jump (short hop vs. full jump) on Android and iPhone before painting Course 1. Stop and rethink if jumping doesn't feel good. Then the piece gym: build each slow spot and skip once, time it, and keep only pieces that pass the time rules.
3. **Course 1 painted with tiles,** with the camera following.
4. **`CourseData`, medals, splits, ahead or behind between courses, and the end screen.**
5. **A rough Fork in plain blocks** (Randall, 2026-12-26): the top route, the big gap to jump or light, and a middle tier to land on. It tests the choice at the gap, and gets repainted later.
6. **Course 2, then the switchback and crumble pieces, then Course 3, then the finished Fork.**
7. **No student playtests over the holiday break** (Randall, 2026-12-18). Randall's own playtests pass the gates. The students' first look is v0.5 after the break, and that session answers the Question. Prototype 4 comes after it, with their feedback (Randall, 2026-12-26). Without a student baseline before Phase 3, Randall's own times on each course are the "before" numbers.

**No cuts are planned** (Randall, 2026-12-26): moving prototype 4 to after the student playtest makes room for everything, crumbling tiles included. The old cut order is retired. If time does run short, Randall decides what goes. Flow is never cut: it comes from the jump math. Never cut the Fork, the clock, bests, medals, or the title and end screens.

## Locked decisions
- **Name:** Lantern Leap (Drift → Echo → Leap).
- **Art:** drawn in code by the scripts in `tools/` (logged decision, Randall 2026-12-28; it was going to be Piskel): the runner, the slate, the crumbling floor, the lanterns, the gate and the bridge of light. No license questions in a public repo.
- **Shortcuts:** chained across courses.
- **Repo:** one repo, tagged v0.5 (prototype 3) and v1.0 (prototype 4).
- **Clock:** one continuous clock for the whole run (single-course practice waits for prototype 4).
- **Question test:** another run without being asked, plus one thing they'll do differently, counted by hand (Randall, 2026-12-28). It replaces the 2026-12-18 test, which only counted "Tried the top" finishes.
- **Course depth (logged decision, 2026-12-18):** all three layers: flow, one visible skip per course, and three tiers on the Fork. Reason: Echo's lesson that the obvious move must not be the best one, and players enjoy hunting for a faster way through. Features unchanged; the cut order grew.
- **The twist is the dark (logged decision, Randall 2026-12-28).** It was left open on 2026-12-21 until the courses could be played as one run. The light that opens bridges stays in the courses, but isn't the twist. The Features list stays at 7.
- **Slow spots and skips get tested as pieces in Godot first (logged decision, Randall 2026-12-21).** The outside review and the box sim showed the paper stones and skips save no time. The step 2 test room becomes a piece gym: it locks the hitbox, jump, coyote time and air acceleration, then builds each slow spot (switchback, hook, recessed pit) and each skip once and times it against the time rules. The courses get painted from tested pieces.

## Open to tune inside Godot (not locked by this Brief)
- Jump height, gravity, run-up acceleration, coyote time, and jump-buffer window
- Camera vertical offset and look-ahead distance
- Crumble tile countdown duration
- Exact tile layouts, Course 2's hanging entrance lip height and width, and medal times. **Medal rule (Randall, 2026-12-29):** gold = the hardest line with no mistakes, silver = you never fell, bronze = you fell once. The overall medal is the lowest of your four course medals, and course medals are collected across runs.

## Keep
What passed, with the values behind it. The names in code font are settings in the scripts.
- **Running and jumping,** as built and measured. They "feel great" (2026-12-25). In `player.gd`: `top_speed` 9, `ground_acceleration` 30, `air_acceleration` 15, `jump_height` 3.5, `jump_time` 0.4, `fall_multiplier` 1.5, and 6 steps each of `coyote_steps` and `buffer_steps`
- **Sound from the first playable room.** It made Ledge "10 times more playable" (2026-12-22)
- **Ledge's wide gap,** with both rocks, the bridge of light and the hook (2026-12-25). 8 tiles, with the far side 1 lower. The light stays as part of the course, and isn't the twist (2026-12-28)
- **Crumbling floor that makes you hurry** (2026-12-27). In `crumble.gd`: `countdown` 0.35 s
- **One medal rule for every course** (2026-12-29). Gold, silver and bronze: Ledge 9.10, 9.70, 10.60. Low Roof 9.60, 10.30, 11.30. Bridge 11.40, 12.20, 13.60. The Fork 14.40, 16.50, 17.50
- **The look:** jagged slate, the hooded runner and hanging lanterns, all drawn in code (2026-12-28)
- **The lights going out** (2026-12-30). About 10 seconds, and the dark waits for you
- **The gate playing your run back** (2026-12-30). In `gate_show.gd`: `play_time` 2 s
- **Your best run lighting the dark,** with its glowing trail (2026-12-30, a keep for now until students play). In `dark.gd`: your own light reaches `reach_guided` 5 tiles while it leads, and `reach_fast` 17 without it
- **The flame's leap between courses** (2026-12-30). In `fade.gd`: `leap_time` 1 s

## Avoid
- A miss that restarts the course
- A trick that can only be learned from text
- A shortcut that's a secret (every route and skip is visible; the hard part is landing it)
- Fixed on-screen D-pads
- Recreating the look or levels of a specific existing platformer

## Out of scope (prototype 4 or later)
- Course select, pause menu, settings, imported audio and buses, polished title
- New moves beyond run and jump (wall jump, dash)
- Online leaderboard, portrait mode

## Parking lot
- 2026-12-18 (early feedback on this Brief): beating a friend's time is a stronger reason to go again than medals. This raises the shared-device leaderboard for prototype 4's Brief.
- 2026-12-18 (early feedback on this Brief): the "light to light" look, adopted the same day (see The look).
- 2026-12-21: twist candidate, the Echo ghost per course (position plus animation, showing your best run's route). Was Feature 7's default until the twist was reopened.
- 2026-12-25: twist candidate, your light opens the way. Each lantern grows your light, and enough of it turns a bridge solid. It stays in Ledge and the Fork, but wasn't picked (2026-12-28).
- 2026-12-27: for a future game, your light is your speed. Each lantern makes you run faster, and a fall costs you some of it. Tried only with a scripted runner on a copy of Ledge, at 0.5 tiles/s per lantern: taking every lantern always won, and the wide gap got much easier. So it needs courses designed around it from the start.
- 2026-12-27: well after v0.5, mix the small pieces (crumbling tiles, switchback, half-press and the rest) in creative ways, and play with the quirks each one adds.

Carried over from Echo:
- 2026-12-15: build the web export in GitHub Actions and deploy to Vercel on merge
- 2026-12-14: a speed burst or dash
- 2026-12-14: a shared-device leaderboard (initials plus times)
