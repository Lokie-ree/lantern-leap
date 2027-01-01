# Lantern Leap: what I learned

> **Draft, waiting for Randall's annotations.** Claude drafted the facts from `GAME_BRIEF.md`, `DECISIONS.md`, `PLAYTESTS.md`, the scripts and PRs 1 to 53. The **My take** lines come from Randall's reflection on 2027-01-01, lightly tidied.

**Spoilers:** tricks and shortcuts are in here. [Play the game](https://lantern-leap-tau.vercel.app) first.

## The prototype in one paragraph
Lantern Leap is a small 2D run-and-jump racer made in Godot 4.7.2, planned from December 18, 2026 and built from December 21 to 31. It's the last of the Lantern trilogy. You run four courses through a dark cave. The first three each teach one trick, and the last one, the Fork, asks for all of them. You learn the courses in the light, then run them in the dark, where a shadow of your best run carries a lantern ahead of you. It plays on touch, keyboard and controller, in the browser.

## Did it answer the Question?
*If nobody explains anything, will players keep finding faster ways through, and go again to try them?*

**Not yet.** Students play v0.5 after the break, and their session decides it. It's a yes if at least 3 of 5 start another run without being asked, and can then name one thing they'll do differently.

The one sign so far: the first new player went from over 100 seconds to about 70 within 10 runs with no coaching, and asked for more courses.

## What I noticed about how I work
**My take:** Every move I make, whether I'm directing a game or designing a lesson, begins with the end in mind. Then I track progress, adjust, ship, and expect feedback so I can improve the work.

Where that shows up in this game:

| The habit | In Lantern Leap |
| --- | --- |
| **Begin with the end in mind** | The Fork was designed first, and the other three courses lead into it |
| **Track progress** | One page says what's left, and every decision is logged with its reason |
| **Adjust** | Two tune rounds for each target, then keep it, cut it or park it |
| **Ship** | 52 merged pull requests, each one small, and a link anyone can open |
| **Expect feedback** | The Question's test and the student tally sheet were written before students play |

**My take:** I noticed how much fun I was having. I highlighted and annotated first, before deciding what I wanted to say about it, and I started asking myself questions.

## What went right
- **Testing pieces before painting courses.** The first paper layouts had shortcuts that saved no time. Each obstacle then got built and timed on its own first
- **Going bolder on the big moments.** The lights going out was too careful in round 1. Round 2 was the easiest decision of the project
- **Every big idea found a job.** `AnimationPlayer` sat unused until the gate started playing your run back

## What went wrong, and what I'd do differently
- **Ledge was too shallow at first:** the same 9.03 seconds five runs in a row. *Next time: ask what's left to improve after the first clean run*
- **Sound was designed too early,** before the game had a story for it to tell. *Next time: decide what the sound has to say first*
- **A rule in the Brief went unbuilt until the last day.** Leaving the page was meant to freeze the run, and it didn't until PR 53. Echo had the same kind of gap. *Next time: give every Brief rule a test when it's written*

## Math and reading, in a real project
**My take:** Basic math, reading, writing, critical thinking and problem solving are still required, even in the age of AI. I read and write far more now than I did in school.

| Skill | Where to find it here |
| --- | --- |
| **Parabolas** | Every jump, and the glowing trail in the dark that draws them. `scripts/player.gd`, `scripts/guide.gd` |
| **Working backward from a formula** | Pick how high and how long a jump is, and gravity and take-off speed follow. `_jump` in `scripts/player.gd` |
| **Rate, distance and time** | How wide a gap can be, and how many hundredths of a second you have to jump it. "Measuring stick" in the Brief |
| **Sine, cosine and the distance formula** | The runner's stride and the cracks in the rock. `tools/make_runner.gd`, `tools/make_slate_tiles.gd` |
| **Reading a technical document** | The README, which starts with "New here?" |
| **Reading tables and diagrams** | The course tables in the Brief, and Godot's editor itself |

**Where do I start?** Make one change and see what happens. The README's [Your first change](../README.md#your-first-change) walks through it.

## Godot concepts I used (with a React / Python comparison)
The first four are the ones this prototype was built to teach.

| Godot | What it did here | Comparison |
| --- | --- | --- |
| **Custom Resources** (`class_name`) | One file per course: its name, trick, tune and medal times | A typed JSON file / a dataclass saved to disk |
| **Sprites and animation** (`AnimatedSprite2D`, `AnimationPlayer`) | The hooded runner, and the gate playing your run back | A flip book / `@keyframes` written while you play |
| **TileMapLayer** | All four courses, and the floor that crumbles | A 2D array you can change while the game runs |
| **Camera2D** | Follows you, looks ahead and stops at the edges | The scroll position of a page |
| **Pausing the tree** (`get_tree().paused`) | Everything waits when you leave the page | One `isPaused` value in context |
| **Inheritance** | The title and the end screen share one painted cave | A base class with two children |

The Brief also listed `Timer` nodes as a habit to build, and the scripts never use one. The crumbling floor counts fixed steps instead, so every device gets the same race.

## What's next
Students play v0.5, and what they say shapes v1.0: course select, a pause menu, settings and fuller audio. Parked ideas are in the [Game Brief](../GAME_BRIEF.md#parking-lot).
