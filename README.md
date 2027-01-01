# Lantern Leap

A 2D run-and-jump racer made in **Godot 4.7.2**. Run through a dark cave, find a faster way, and go again.

**[Play it in your browser](https://lantern-leap-tau.vercel.app)** on a computer, phone or tablet. There's nothing to install. On a phone, it's best from your home screen, where it fills the whole screen: open the browser's menu (in Safari on an iPhone, tap the menu beside the address, which is three lines on iOS 27 or three dots on iOS 26, then Share, then View More if you see it), choose Add to Home Screen, and start it from the lantern icon. On an iPhone that copy keeps its own bests, so add it before you chase times.

**New here?** Pick what brought you:
- **I want to play.** Use the link above, then see [Controls](#controls) and [Times and medals](#times-and-medals).
- **I'm learning Godot.** [Run it yourself](#run-it-yourself) and make a small first change, then [learn from the code](#learn-from-the-code).
- **I want to build on it.** Start with [Run it yourself](#run-it-yourself), then read [CLAUDE.md](CLAUDE.md) for the code conventions, the checks, and how to rebuild the web version in `web/`.
- **I want to see how a game gets made.** Go to [How it's made](#how-its-made).

| Learn it in the light | Then run it in the dark |
| --- | --- |
| ![The runner on a crumbling bridge, with the whole cave visible](docs/bridge_light.png) | ![The same moment in the dark, with only the rock near the runner's lantern visible](docs/bridge_dark.png) |

One run is four courses in a row: Ledge, Low Roof, Bridge and the Fork. The first three each teach one trick, and the Fork asks for all of them. Falling costs you time, but it never ends your run.

The game has no tutorial, so this page won't give away the tricks or the shortcuts. If you want spoilers, they're all in the [Game Brief](GAME_BRIEF.md).

## Controls
| | Touch | Keyboard | Controller |
| --- | --- | --- | --- |
| Move | Drag on the left half | A/D or arrow keys | Left stick or D-pad |
| Jump | Right half | Space, W or Up | A / Cross |
| Start over | Top right corner | R | Start / Options |
| Light or dark | Top left corner | L | Y / Triangle |

## Times and medals
- **Your bests are saved on your device,** for each course and for the whole run. The light and the dark have separate bests. If you switch between them partway through a run, that run doesn't count.
- **You don't go into the dark alone.** Once you've finished a course in the light, a shadow of your best run there goes ahead of you in the dark, carrying a lantern. Keep up with it and you can see.
- **Medals go by your time, and mean the same thing on every course.** A gold time takes the hardest route with no mistakes. Silver is for a run where you never fall, and bronze leaves room for one fall.
- **Your overall medal is the lowest of your four.** Course medals add up across runs, so you don't need four golds in one go.

## Where it stands
The game is finished enough to play from start to end: four painted courses, a tune for each, saved bests and medals, in the light and in the dark. What's left before v0.5 is the final checks. Then students play it. After that, v1.0 is planned to add course select, a pause menu, settings and fuller audio.

## Run it yourself
1. Get [Godot 4.7.2](https://github.com/godotengine/godot/releases/tag/4.7.2-stable), the standard version. It's free, and the game doesn't use C#.
2. Download this repo (the green **Code** button, then **Download ZIP**) and unzip it, or clone it.
3. In Godot's Project Manager, choose **Import** and pick `project.godot`.
4. Press **F5** to play from the title. To play only one course, open it from `scenes/courses/` and press **F6**.

### Your first change
You can't break anything that matters: this is your own copy.
1. In Godot, open `scenes/player.tscn` and click the top node, **Player**.
2. In the Inspector on the right, under **Running**, change **Top Speed** from 9 to 14. Rest your mouse on any setting to see what it does.
3. Save, then press **F5**. The runner is much faster, and every jump goes further.
4. Put it back to 9 when you're done. The gaps are all sized for a speed of 9, so at 14 the courses no longer fit the jump.

To see that last part in numbers, run the jump check while it's still at 14. It measures the real runner, and fails on every distance that no longer matches the design. The command is in [CLAUDE.md](CLAUDE.md), under Verification. It's written for one Windows PC, so swap in the path to your own Godot.

## Learn from the code
**What happens when you press play:**
1. [scripts/title.gd](scripts/title.gd) waits for you to begin, then opens the first course.
2. [scripts/course.gd](scripts/course.gd) runs one course, from your first move to the gate.
3. [scripts/player.gd](scripts/player.gd) moves the runner and announces what happened ("jumped", "landed"). [scripts/feel.gd](scripts/feel.gd) listens and adds the sounds and dust.
4. [scripts/gate_show.gd](scripts/gate_show.gd) plays your run back at the gate.
5. [scripts/run.gd](scripts/run.gd) keeps your times and saves your bests, and [scripts/fade.gd](scripts/fade.gd) takes you to the next course.
6. After the fourth course, [scripts/end_screen.gd](scripts/end_screen.gd) shows how you did.

There are no image or sound files from anywhere else: scripts draw all the art and make every sound. The comments explain Godot ideas as they come up, often by comparing them to React or Python. If you want to see how one thing works:

| If you're curious about | Open |
| --- | --- |
| A character that's always in one state: idle, running, jumping or falling | [scripts/player.gd](scripts/player.gd) |
| A data file you design yourself (a custom `Resource`) | [scripts/course_data.gd](scripts/course_data.gd), then the files in [courses/](courses) |
| Floor tiles that fall after you step on them | [scripts/crumble.gd](scripts/crumble.gd) |
| An animation the game writes while you play, then plays back | [scripts/gate_show.gd](scripts/gate_show.gd) |
| Light and darkness | [scripts/dark.gd](scripts/dark.gd) |
| Two screens that share one painted cave (inheritance) | [scripts/painted_cave.gd](scripts/painted_cave.gd), then [title_cave.gd](scripts/title_cave.gd) and [end_cave.gd](scripts/end_cave.gd) |
| Making sounds out of numbers | [scripts/tone.gd](scripts/tone.gd) |
| Drawing with math: a run made of sine and cosine, and rock cracks made with the distance formula | [tools/make_runner.gd](tools/make_runner.gd) and [tools/make_slate_tiles.gd](tools/make_slate_tiles.gd) |
| Testing a course with a scripted runner | [tests/course_check.gd](tests/course_check.gd) |
| How wide a gap can be, worked out from the jump | "Measuring stick" in the [Game Brief](GAME_BRIEF.md) (spoilers) |

## How it's made
Randall directs the game and makes every creative call. Claude, an AI, writes the code. The whole process is in this repo. Everything here but CLAUDE.md and WHAT_I_LEARNED.md is full of spoilers, so play first:

| File | Open it to find out | Length |
| --- | --- | --- |
| [studio/PHASE.md](studio/PHASE.md) | What's left to do, and what to watch for when students play | 1 page |
| [GAME_BRIEF.md](GAME_BRIEF.md) | What the game is trying to do, and the math behind every jump | Long |
| [studio/DECISIONS.md](studio/DECISIONS.md) | Why something is the way it is: every decision, with its reason | Long, newest first |
| [studio/PLAYTESTS.md](studio/PLAYTESTS.md) | What was built and tried, course by course, and what didn't work | Long, with a contents list |
| [studio/WHAT_I_LEARNED.md](studio/WHAT_I_LEARNED.md) | What went right, what went wrong, and where the math is | Medium |
| [CLAUDE.md](CLAUDE.md) | The rules Claude follows, and the checks to run after a change | Medium |

Lantern Leap is the last of a trilogy, after [Lantern Drift](https://github.com/Lokie-ree/lantern-drift) and [Lantern Echo](https://github.com/Lokie-ree/lantern-echo).

## License
[MIT](LICENSE). You can read, copy, change, and reuse this code, including in your own games. Just keep the license notice.
