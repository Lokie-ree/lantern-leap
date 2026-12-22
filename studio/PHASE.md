# Lantern Leap: current phase

**Phase:** 2 of 5, Core slice. Started 2026-12-21
**Sittings used:** 1 of 3
**Gate to pass:** Randall plays Course 1 and says "pass". He also picks the twist at this gate.
**Rule:** only what's on this list. New ideas go to the parking lot in `GAME_BRIEF.md`.

## This phase's list
- [x] **Sitting 1, the player in one test room:** run, jump, hold to jump higher, coyote time, jump buffer. Check on a phone that pixels stay crisp and the camera moves smoothly. Done when jumping feels good on controller and touch
  - Built 2026-12-21. The real player measured against the Brief's jump numbers (`tests/jump_check.tscn`): all pass
  - Playtest 2026-12-22: run and jump feel the same on touch, keyboard and controller, and the camera follows smoothly. Black borders had to go. The full-screen picture then passed on an Android phone. **Pass, 2026-12-22.** Not tried on a real iPhone yet
- [ ] **Sitting 2, piece gym 1:** lock the hitbox and air acceleration, then build and time the gap, the lip, the skip and the hook. Done when each piece passes the time rules or is cut
- [ ] **Sitting 3, piece gym 2:** the recessed pit, the switchback and the crumble. Course 1 painted with tiles, with the camera following

## For later sittings
- Once courses are linked, playtest builds count restarts and which course they happen in. If people keep restarting at the Fork, the choices are a cheaper miss, or a restart that goes back to the current course (that one changes the Brief)

## Piece gym results
A skip passes if it saves at least 0.5 s and its take-off window tightens course by course. A tier passes if it lands within 1 s of its target.

| Piece | Time | Pass? |
| --- | --- | --- |

## Tune rounds (2 per target, then keep / cut / park)
| Target | Rounds used | Status |
| --- | --- | --- |
| Screen fill | 1 | **Keep**, 2026-12-22 |

## Passed gates
- **Phase 1, Brief:** approved by Randall 2026-12-18, reopened the same day to add course depth, and re-approved 2026-12-21

## Done checklist (prototype 3, checked in Finish)
- [ ] The Question's test is ready to run: the Fork route label shows on the end screen (the answer comes from the first student session after the break)
- [ ] Every Feature is built, or cut with a reason
- [ ] Godot headless check passes with no errors
- [ ] Everything works on touch, keyboard and controller
- [ ] Keep list written, with the values behind it
- [ ] "What I learned" note: Godot concepts used, what to do differently
- [ ] Merged to main and tagged v0.5
