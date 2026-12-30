# Lantern Leap

A 2D run-and-jump racer made in **Godot 4.7.2**. Run through a dark cave, find a faster way, and go again.

**[Play it in your browser](https://lantern-leap-tau.vercel.app)** on a computer, phone or tablet. There's nothing to install.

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
- **Medals go by your time, and mean the same thing on every course.** A gold time takes the hardest route with no mistakes. Silver is for a run where you never fall, and bronze leaves room for one fall.
- **Your overall medal is the lowest of your four.** Course medals add up across runs, so you don't need four golds in one go.

## Where it stands
All four courses are built, painted and joined into one run, with a tune for each course, saved bests and medals. The end screen shows your best medal on each course, in the light and in the dark. Still to come before v0.5 are a few finishing touches and one more round of playtesting.

After that, v1.0 is planned to add course select, a pause menu, settings and fuller audio. [studio/PHASE.md](studio/PHASE.md) has the current list.

## Learn from the code
There are no image or sound files from anywhere else: scripts draw all the art and make every sound. The comments explain Godot ideas as they come up, often by comparing them to React or Python. Good places to start:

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

## Run it yourself
1. Get [Godot 4.7.2](https://github.com/godotengine/godot/releases/tag/4.7.2-stable), the standard version. The game doesn't use C#.
2. Clone or download this repo.
3. In Godot's Project Manager, choose **Import** and pick `project.godot`.
4. Press **F5** to play.

To change something, start with [CLAUDE.md](CLAUDE.md). It has the code conventions, the command for each check, and how to rebuild the web version in `web/`.

## How it's made
Randall directs the game and makes every creative call. Claude, an AI, writes the code. The whole process is in this repo:

| File | What's in it |
| --- | --- |
| [GAME_BRIEF.md](GAME_BRIEF.md) | The design: the question the game tries to answer, its features, and ideas saved for later |
| [studio/PHASE.md](studio/PHASE.md) | What's being worked on now, and what each playtest showed |
| [studio/DECISIONS.md](studio/DECISIONS.md) | Every decision, with the date and the reason |
| [CLAUDE.md](CLAUDE.md) | The rules Claude follows |

Lantern Leap is the last of a trilogy, after [Lantern Drift](https://github.com/Lokie-ree/lantern-drift) and [Lantern Echo](https://github.com/Lokie-ree/lantern-echo).

## License
[MIT](LICENSE). You can read, copy, change, and reuse this code, including in your own games. Just keep the license notice.
