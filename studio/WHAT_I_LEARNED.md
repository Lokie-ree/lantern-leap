# Lantern Leap: what I learned

> Facts drafted by Claude from `GAME_BRIEF.md`, `DECISIONS.md`, `PLAYTESTS.md`, the scripts and PRs 1 to 54. The **My take** lines and the questions are Randall's own words, lightly tidied, from notes handwritten on a printed Brief and a reflection on 2027-01-01. No tricks or shortcuts are given away here.

## The prototype in one paragraph
Lantern Leap is a small 2D run-and-jump racer made in Godot 4.7.2, planned from December 18, 2026 and built from December 21 to 31. It's the last of the Lantern trilogy. You run four courses through a dark cave. The first three each teach one trick, and the last one, the Fork, asks for all of them. You learn the courses in the light, then run them in the dark, where a shadow of your best run carries a lantern ahead of you. It plays on touch, keyboard and controller, in the browser.

## Did it answer the Question?
**Not yet.** Students haven't played, and only they can answer it. The Question stays off this page until they have, because knowing what we're watching for could change how they play.

**My take:** I think so. But it's a hunch and not a verified fact, and AI won't help me here. If I had to call it today, I'd vote yes. I wish I could predict what they'll say, but I'll have to wait.

## What I noticed about how I work
**My take:** Every move I make, whether I'm directing a game or designing a lesson, begins with the end in mind. Then I track progress, adjust, ship, and expect feedback so I can improve the work.

| The habit | Where it shows up in Lantern Leap |
| --- | --- |
| **Begin with the end in mind** | The last course was designed first, and the other three lead into it |
| **Track progress** | One page says what's left, and every decision is logged with its reason |
| **Adjust** | Two tune rounds for each target, then keep it, cut it or park it |
| **Ship** | More than 50 small changes merged, and a link anyone can open |
| **Expect feedback** | The student playtest was planned before the game was finished |

**My take:** I highlighted and annotated what stood out before I thought about what I wanted to say. Then I noticed how much fun I was having, and that I was starting to ask myself questions.

## Questions I wrote in the margins
The questions are mine. Claude looked up the answers in the project's notes and code.

| I asked | What the project shows |
| --- | --- |
| **Shortcuts exist in games. Why can't I accept shortcuts when I partner with AI, if it can build the whole thing?** | I drew an arrow from this one to the line that says learning is the point of this prototype |
| **Depth comes from many small choices. Why is that so complicated to put into motion?** | Every choice has to be worth making. If one way is always best, there's no choice left. The first drawings had shortcuts that saved no time at all |
| **Why would anyone think of timing a course with a scripted runner?** | It runs the same way every time. So when the time changes, it's the course that changed, not the player |
| **The Brief was approved, then reopened the same day. What happened?** | The courses were too simple. Three more days of planning gave them more than one good way through |
| **The twist took a whole week to pick. Why?** | A different idea was tried first. The four courses had to be joined into one run before the right one was clear |
| **All four courses were painted in one day. Really?** | Yes. Scripts draw the rock, so once one course looked right, the other three could use the same tiles |
| **How could sound be related to math?** | A note is a sine wave. Multiply its frequency by 2 and it goes up an octave. The fade at the end is an exponential |
| **Was the sound not good before? What made it better the second time?** | Every course played the same first notes. Now each one has its own tune, because we decided what the sound had to say first |
| **Brain fatigue? Even for a math teacher who knows code?** | Yes. By December 29, the number of decisions had worn me out |
| **Might some players need text?** | Still open. The game explains nothing on purpose, and the playtest will show whether that leaves anyone behind |

## What went right
- **Moving the next prototype to after the student playtest.** It made room for everything, and no planned feature was cut. **"Best decision I made all holiday."**
- **Testing pieces before painting courses.** Each obstacle was built and timed on its own first. **"Initial hypotheses are sometimes no better than a guess!"**
- **Going bolder on a big moment.** Round 1 was way too conservative. Round 2 was the easiest decision of the project. **"Keep going!"**

## What went wrong, and what I'd do differently
- **The first course was too shallow:** the same 9.03 seconds, five runs in a row. *Next time: ask what's left to improve after the first clean run*
- **Sound was designed too early,** before the game had a story for it to tell. *Next time: decide what the sound has to say first*
- **Something we planned to learn was nearly missed.** `AnimationPlayer` was in the Brief, but sat unused until December 30. *Next time: check the Brief's learning goals at every gate, not only at the end*
- **A rule in the Brief went unbuilt until the last day.** Leaving the page was meant to freeze the run, and it didn't. *Next time: give every Brief rule a test when it's written*

**My take:** The light that leads you through the dark is safe for non-gamers, but it could be boring for hardcore gamers.

## Math tells a story
**My take:** Math becomes code, code becomes sound, and sound becomes a story. It also runs in reverse, from the story back to the math, like an inverse function. And parabolas are not the only functions in the game.

We worked in that reverse direction. We chose the story first, or how high a jump should feel, then found the math that makes it happen.

| Math | Where to find it |
| --- | --- |
| **Parabolas** | Every jump, and the glowing trail in the dark that draws them. `scripts/player.gd`, `scripts/guide.gd` |
| **Working backward from a formula** | Pick how high and how long a jump is, and gravity and take-off speed follow. `_jump` in `scripts/player.gd` |
| **Exponentials** | How a note fades, and how each half step raises its pitch. `scripts/tone.gd`, `scripts/sfx.gd` |
| **Sine and cosine** | Every sound wave, and the runner's stride. `scripts/tone.gd`, `tools/make_runner.gd` |
| **The distance formula** | The cracks in the rock. `tools/make_slate_tiles.gd` |
| **Rate, distance and time** | How wide a gap can be. "Measuring stick" in the Brief (spoilers) |

**My take:** Basic math, reading, writing, critical thinking and problem solving are still required, even in the age of AI. I read and write way more now than I did in school.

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

**My take:** They all feel like mine, because I remember the concepts from web dev. I want more time with Camera2D. It seems like it would help with 3D in the future, and I want to master 2D complexity before 3D.

## What's next
Students play v0.5, and what they say shapes v1.0: course select, a pause menu, settings and fuller audio. Parked ideas are in the [Game Brief](../GAME_BRIEF.md#parking-lot) (spoilers).

**My take:** I wonder how *deep* level design actually is. After this, maybe a new genre and feel.
