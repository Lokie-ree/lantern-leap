# Lantern Leap

A 2D run-and-jump racer being made in **Godot 4.7.2**. It's the last of the Lantern trilogy, after [Lantern Drift](https://github.com/Lokie-ree/lantern-drift) and [Lantern Echo](https://github.com/Lokie-ree/lantern-echo).

Run and jump through a dark cave. Every course teaches one trick, and its shortcut asks for that trick chained with the ones before it. The last course, the Fork, asks for all of them.

**Status:** all four courses are built, painted and joined into one run, with splits, medals and saved bests. Still to come before v0.5: feedback from new players, the last pick for the game's twist, and polish on the title and end screens.

Everything you see is drawn by short scripts in `tools/`, and every sound is made in code by `scripts/tone.gd`. The runner's legs are sine and cosine, the string of lamps under the bridge of light is a parabola, and the cracks in the rock come from the distance formula.

| File | What's in it |
| --- | --- |
| `GAME_BRIEF.md` | The design: the question the game tries to answer, its pillars, the features, and the ideas saved for later |
| `studio/PHASE.md` | What's being built right now |
| `studio/DECISIONS.md` | Every decision, with the date and the reason |
| `CLAUDE.md` | The rules the AI builder follows |

## License
[MIT](LICENSE). You can read, copy, change, and reuse this code, including in your own games. Just keep the license notice.
