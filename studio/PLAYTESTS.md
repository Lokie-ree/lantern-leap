# Lantern Leap: what was built, and what each playtest showed

**Spoilers:** every trick, shortcut and best time is in here. [Play the game](https://lantern-leap-tau.vercel.app) first.

This is the history, kept so nobody has to guess why something is the way it is. You don't need it to play, or to change the code. What's left to do is in [PHASE.md](PHASE.md), and the calls that came out of these playtests are in [DECISIONS.md](DECISIONS.md).

Each note says what was true on its date, so an early number may have changed since. The current ones are in the [Game Brief](../GAME_BRIEF.md) and the files in [courses/](../courses).

**Phase 2, the core:** [Test room and piece gym](#test-room-and-piece-gym) · [Ledge](#ledge) · [Medals, saving, title and end screen](#medals-saving-title-and-end-screen) · [The rough Fork](#the-rough-fork) · [Low Roof](#low-roof) · [Switchback and crumble](#switchback-and-crumble) · [Bridge](#bridge) · [All four in one run](#all-four-in-one-run) · [The finished Fork](#the-finished-fork) · [Painting the courses](#painting-the-courses)

**Phases 3 and 4:** [The first new player](#the-first-new-player) · [Sound, medals and the end screen](#sound-medals-and-the-end-screen) · [Into the dark](#into-the-dark)

**Tables:** [Piece gym results](#piece-gym-results) · [Tune rounds](#tune-rounds)

## Test room and piece gym
- **Sitting 1, the player in one test room:** run, jump, hold to jump higher, coyote time, jump buffer. Check on a phone that pixels stay crisp and the camera moves smoothly. Done when jumping feels good on controller and touch
  - Built 2026-12-21. The real player measured against the Brief's jump numbers (`tests/jump_check.tscn`): all pass
  - Playtest 2026-12-22: run and jump feel the same on touch, keyboard and controller, and the camera follows smoothly. Black borders had to go. The full-screen picture then passed on an Android phone. **Pass, 2026-12-22.** Not tried on a real iPhone yet
- **Sitting 2, piece gym 1:** lock the hitbox and air acceleration, then build and time the gap, the lip, the skip and the hook. Done when each piece passes the time rules or is cut
  - Built 2026-12-22, and timed by a scripted runner (`tests/piece_check.tscn`): all pass. The hitbox stays 12 x 24 px and air acceleration stays 15, the values that passed the test room
  - Playtest 2026-12-22: the lip seems fair. The 7-tile skip is very difficult to hit, as it should be. That is one player's view, so it doesn't say how hard students will find it. The hook doesn't feel like a chore. The gap wasn't mentioned, so it's still open. Pieces are hard to judge on their own, so the rest of the feel calls wait for the painted course
- **Trial, the dark switch** (added 2026-12-22, see the decision log): your light reaches 3.5 tiles standing still and 17 after 1.2 s of running flat out, and shrinks in 0.35 s when you slow down. Unlit lanterns stay visible as markers. Question for the playtest: does the dark make you think, or only annoy you?

## Ledge
- **Sitting 3, piece gym 2** (the switchback and the crumble moved to the next list)**:** the recessed pit, the switchback and the crumble. Course 1 painted with tiles, with the camera following
  - Built 2026-12-22: the pit, and Ledge (80 tiles) painted from it and the gym's pieces, with the dark switch in it. The switchback and the crumble aren't in Ledge, so they aren't built yet
  - Ledge timed by a scripted runner (`tests/course_check.tscn`): 9.03 s landing every jump, 10.07 s missing the skip, 10.72 s falling at the first gap. The skip is 6 tiles as a placeholder, with a take-off window of about 0.22 s. The Brief asks for about 0.14 s on this course
  - Playtest 2026-12-22: the dark adds ambiance and isn't annoying. The fast path never felt risky, and the course was a little easy. Then **9.03 s on five runs in a row**, exactly the scripted runner's time, so there was nothing left to find: "definitely too shallow". It also feels too rigid. Not passed
- **Sitting 4, sound and effects in Ledge** (added 2026-12-22): the Brief's sounds that Ledge can use, plus landing and lantern effects
  - Built 2026-12-22. Every time on the course is unchanged. The crumble's sound waits for the crumble. Question for the playtest: does it still feel rigid, and can you hear a good run?
  - Playtest 2026-12-22: "10 times more playable", and one run was spent just setting off sounds. No sound is annoying so far. Still a little too rigid
- **Sitting 5, depth in Ledge** (added 2026-12-22): a best line should stay worth chasing after five runs
  - Trial built 2026-12-22, **play the tune**: the fast lanterns hang at different heights and you have to reach them. Each has its own note, so one you skip leaves a hole. Lighting all eight adds a deep chord at the finish. No counter on screen
  - Timed by a scripted runner: only jumping the gaps, 9.03 s with 3 notes. Seven notes, 9.03 s with more risk. All eight, 10.20 s, because the high lantern before the skip can't be reached in the same run-up as the skip
  - Missing a note costs a first-timer nothing: the route and the gaps haven't changed
  - Questions for the playtest: do you choose between the time and the tune, or does one always win? Does it feel like collecting things?
  - Playtest 2026-12-22: some runs went for the light and others for speed, and it doesn't feel like a checklist. Lantern 5 forces a decision. Lighting all eight feels like an Easter egg most people won't catch
  - Fixed 2026-12-22: the lantern on the hook's shelf played its note on its own as you climbed out from below, which sounded odd. It now lights only if you drop in from above
  - Still open: is chasing the time fun for someone else, and does anyone go back for a note? A couple of people play Ledge before Saturday, with nothing explained. Watch whether they start another run unasked, what they talk about, and whether they go back for a missed lantern
  - Only if that works: each note grows your light in the dark, and a miss shrinks it. It should make the next jump tenser, never end the run
  - Playtest by someone else, logged 2026-12-25: fun, but it needs more levels. Whether they started another run unasked isn't known yet
- **Sitting 6, a bridge of light in Ledge** (added 2026-12-25, see the decision log): light has to pay back in time, or players learn the course and ignore it
  - Trial built 2026-12-25. Each lantern grows your light, and landing on the lower route costs two notes of it. The gap at 48 is now 10 tiles, too wide to jump, with a bridge over it you can always see. Light the five lanterns before it and it turns solid. Five lamps under the bridge show how close you are
  - Lantern 3 now hangs behind a new rock, 3 tiles tall. A normal jump sails over it, so you brake in the air or turn back
  - Timed by a scripted runner: ignoring the light, 9.87 s through the hook. Lit, braking behind the rock, 9.10 s. Lit, turning back for it, 10.05 s. So the best lit run saves 0.77 s, detour included
  - Nothing can beat about 9.03 s on 80 tiles: that's the whole course at top speed. So the check is lit against dark on this course, not lit against the old 9.03 s
  - Simulated shaky timing: going for the light beats ignoring it 57% of the time at 35 ms off, and 41% at 50 ms off. Rough numbers from a copy of the physics, not from people
  - Playtest 2026-12-25: about 10 runs. The rock is a fair challenge, the bridge is "a really cool idea", and the first five lanterns are essential to a good run. Someone else played it several times too. But the lanterns after the bridge had no use, and it wasn't clear the light fits the later courses
  - Reshaped 2026-12-25, **three ways across**: the wide gap is now 8 tiles with the far side 1 tile lower, so it can be jumped again. The three lanterns after the bridge are gone, so the tune ends as the bridge opens. The Fork's big gap would use the same shape, with a tier at stake
  - Timed by a scripted runner: landing the long jump, 9.03 s, from 4 take-off steps (about 0.07 s, where the Brief asks for about 0.14 s on this course). Lit, 9.10 s. The hook, 9.87 s. Lit by turning back, 10.05 s. Falling at the first gap, 10.28 s
  - Simulated shaky timing: the long jump lands 87% of the time at 20 ms off, 62% at 35 ms and 46% at 50 ms. Rough numbers, not people
  - Questions for the playtest: are the jump and the light both worth picking, or does one always win? Does the long jump feel hard but learnable?
  - Playtest 2026-12-25: the long jump is "very learnable" and took a handful of tries. Much closer, but not done yet. Not passed. The main concerns are that the jump always wins now and that the stretch before the gap is plain. Running and jumping feel great. The big moments need more punch
  - Last round built 2026-12-25, **a second rock**: 2 tiles tall at tile 45, so you land off it right at the gap's edge and have to jump again at once. Every route's time is unchanged
  - Simulated shaky timing, with the rock against without it: the long jump lands 84% against 86% at 20 ms off, 51% against 61% at 35 ms, and 30% against 46% at 50 ms. The same rock at tile 44 or earlier changed nothing. Rough numbers, not people, and they leave out how much harder it is to react with no flat ground to line up on
  - It passes if, over about 10 runs, the long jump lands on some but not most, and the light is sometimes the better pick. Pass or not, the next courses come next
  - Playtest 2026-12-25: the long jump landed 3 times in about 12. The light wasn't tried, because the jump gives the best time and the new rock was what was being tested. **Pass, 2026-12-25**
  - On paper, going for the jump at that rate averages about 9.66 s, against 9.10 s for a clean run with the light. So the light may be the smarter pick inside a longer run, where a miss can't be restarted for free. Not tested yet

## Medals, saving, title and end screen
- `CourseData`, medals, saved bests, the end screen and a plain title, in small pieces. **Pass, 2026-12-26.** The splits and the fade moved to the rough Fork (Randall, 2026-12-26):
  - `CourseData` for Ledge, and the medal you earned next to your time at the finish. **Pass, 2026-12-26.** Starting medal times: gold 9.10 (a clean run with the light), silver 9.50, bronze 9.90 (the hook with no mistakes). By the Brief's rule, gold becomes Randall's best clean run on controller
  - The clock waits for your first move when the game first loads. It used to start as the runner settled onto the floor. **Pass, 2026-12-26**
  - Bests that save: finish Ledge, close the game, and your best is still there. **Pass, 2026-12-26**
  - The end screen, first half: your time, `NEW BEST` or how far off, your medal, and go again after a one-second guard. **Pass, 2026-12-26.** It works but looks very plain, so it's on the polish list
  - The end screen, second half: run number and input used. Every run you start counts, finished or not. **Pass, 2026-12-26**
  - A plain title: the dark, the name, your best, and an unlit lantern that lights as you begin. Going again skips it. Built 2026-12-26
    - Playtest 2026-12-26: it works but looks very plain. On a phone, one tap turned on sound and full screen and also started the level, which felt wrong. Now the first tap only wakes the game and lights the lantern, and the second begins. **Pass on a phone, 2026-12-26**

## The rough Fork
- A rough Fork in plain blocks: the top route, the big gap to jump or light, and a middle tier to land on. Done when Randall has played Ledge into the Fork and can say whether the choice at the gap is real
  - Built 2026-12-26. Timed by a scripted runner in single continuous runs (`tests/fork_check.tscn`): long jump 13.70 s from 4 take-off steps (about 0.07 s), and 16.88 s after a fall from any gap. The light by which lantern you skip: the first 14.85 s, the nook 14.17 s, the low rock 14.80 s, the pocket 14.28 s
  - A fall costs the same from every gap because both tiers cover the same distance at the same speed until the way back, which is the whole price. Dropping into the middle's dip adds 0.34 s
  - Straight out of the pocket, the long jump still lands from 4 take-off steps, so there's room to get back to top speed
  - Temporary: the middle's dip stands in for a drop to the bottom tier, and the crumbling bridge is plain floor
  - Questions for the playtest, on controller and touch: miss each gap once at full speed. Do you know where you landed, which tier you're on and what it cost? Do the nook and the pocket feel fair with thumbs? Does the drop with no hook feel unfair after Ledge? Is it clear how many lanterns the bridge needs?
  - Playtest 2026-12-26, on touch, 23 runs: **not passed.** The light is worth the most to a newer player, and took the best time from 16.28 to 14.73 s. The long jump then landed for 13.70 s, exactly the scripted runner's best, so nothing was left to improve. The second half is a lot of running with few decisions. Open: what makes the Fork worth replaying once the jump lands?
  - Round 1 built 2026-12-26, **crossing a bridge spends your light** (a trial, see the decision log). The big bridge needs four lanterns and takes them all as you cross. Jump over it and you keep them. A last gap near the finish, under a low roof, needs three lanterns or the hook underneath. The middle's way back moved 14 tiles left to make room, and costs the same
  - Timed by a scripted runner in single continuous runs: three lanterns, the long jump and the last bridge, 14.17 s. No lanterns, the long jump and the hook, 14.87 s. All four lanterns, across both safely, 15.97 s. A fall from any gap, 16.87 s, or 17.22 s if you also drop into the dip
  - Break-even at the gap: the jump has to land a bit under half the time to beat the safe line, with three lanterns or with none. Corrected 2026-12-27: this used to say 1 time in 3 with three lanterns, which left out what collecting them costs when you miss. Three lanterns and then a miss is 17.33 s, or 16.87 s with none. The safe line beats those by 1.36 s and 0.90 s
  - Simulated shaky timing at 40 ms, on the safe line's hook only: 28 of 30 runs took 16.00 to 16.17 s, and the other two needed another go at the hook. The shelf is 4 tiles, one longer than Ledge's, because at 3 tiles most runs needed a second try. Rough numbers, not people
  - Simulated shaky timing on the lanterns: a runner who can't correct itself got all four in 1 of 60 runs at 20 ms and none of 30 at 40 ms, so the safe line may be hard to reach for the people who need it. Runs that kept three lanterns took 14.08 to 14.50 s, one slip aside. Runs of 15.3 s and up had missed a lantern and taken the hook
  - The last gap can't be jumped without light: 0 of 210 tries
  - Questions for the playtest: is the fourth lantern a real choice? Can you see and hear why the last bridge went dark? Does the low roof look like something you can't jump? Do the nook and the pocket feel fair with thumbs?
  - **Kept as it is and merged, 2026-12-27** (see the decision log). Not a playtest pass: round 1 hasn't been playtested, so its questions above are still open

## Low Roof
- Course 2, Low Roof, in plain blocks. **Pass for now, 2026-12-27.** Its new skip was built in the piece gym first
  - **The half-press:** a 6-tile gap, far side 1 tile lower, under a roof 4 tiles above the near side that ends 2 tiles past the gap. The hook goes underneath, with its floor 5 tiles below the far side
  - Tried 2026-12-26 with the real player in a throwaway scene: 3.56 s against 4.44 s through the hook, so it saves 0.88 s. Holding jump 10 to 11 steps (about 0.17 s) works best. A tap always falls short. A full press works only from the last 3 take-off steps
  - Simulated shaky timing, take-off and hold both: it lands 95% of the time at 20 ms off, 70% at 35 ms and 50% at 50 ms. Rough numbers, not people
  - If it's too easy, make the far side level: a full press never works, and it lands 39% at 35 ms
  - Built in the piece gym 2026-12-27, as piece 4. The gym now opens on it. Timed by a scripted runner (`tests/piece_check.tscn -- half`): 3.56 s, against 4.53 s for the best way out underneath. Holding jump 10 steps (0.17 s) gives a 0.12 s take-off window, a full press gives 0.05 s, and a tap never makes it
  - Question for the playtest: does the hold feel like a skill or a guess?
  - Playtest 2026-12-27, from the phone preview link: it feels more like a skill than a guess. One player's view. **A go for now, 2026-12-27.** The real test is the whole course
  - **The course**, round 1, built 2026-12-27 in plain blocks, and painted once it passes. 84 tiles: two shallow dips under a roof 3 tiles up (3 wide, then 4), the lip, a 4-tile hop inside the tunnel, the half-press, and an open 5-tile gap to finish
  - Timed by a scripted runner (`tests/roof_check.tscn`): clean 9.48 s, missing the half-press 10.45 s, falling at the lip or in the tunnel 10.80 s, dropping into both dips and falling at the lip 11.58 s
  - Under the 3-tile roof, a short hop gives a 0.17 s window at a 4-tile gap and a full press 0.07 s. At the lip, the window stays about 0.13 s but moves: hold longer and you have to leave earlier
  - Starting medal times: gold 9.60 (clean), silver 10.50 (one miss, at the half-press), bronze 11.00 (a fall at the lip with no other mistakes)
  - Weak spot: trying the half-press always beats dropping on purpose, because both cost the same if you miss. So the skill is in the holds, with no choice of route
  - Questions for the playtest: do the two dips teach the short hop with no text? Do you want another run after a clean one?
  - Playtest 2026-12-27, on touch: 9.48 s and gold on run 27, which was 0.80 s better than the best before it and ties the scripted runner's clean run. It took quite a few attempts, and all five lanterns lit. Trying to light every one in a single run is what kept it going. There are no choices to make: it's mostly timing and focus, building to a perfect run. **Pass for now, 2026-12-27.** Randall may see it differently once all the courses are in
  - Left for the look-and-sound pass: painting it with tiles

## Switchback and crumble
- The switchback and the crumble, built and timed as pieces, one at a time:
  - **The switchback:** a way out of a missed gap that runs right, back left along a shelf, then right again
    - Built in the piece gym 2026-12-27, as piece 5. The gym now opens on it. It hangs under a 7-tile gap, with a 3-tile hole after it where the way out comes up
    - Timed by a scripted runner (`tests/piece_check.tscn -- back`): 4.00 s over the gap, 6.04 s around it at best, so a miss costs about 2 s. That's twice the hook. Each of the two jumps out has a window of about 0.33 s, nearly as easy as a 5-tile gap
    - The shelf is 6 tiles. Each extra tile should add about 0.22 s, because you run it twice, so the Fork's bottom tier can use a longer one. That's worked out, not timed
    - Question for the playtest: does the way back feel like a fair price, or a chore?
    - Playtest 2026-12-27: it seems fair, but it needs a whole course around it for an honest verdict. So ask again once it's in Bridge. **Pass for now, 2026-12-27**
    - Fixed 2026-12-27: the second lantern lit through the ceiling while you were still climbing out. It now lights only once you're on top
  - **The crumble:** a floor where each tile falls 0.35 s after you touch it
    - Built in the piece gym 2026-12-27, as piece 6. The gym now opens on it. A 5-tile gap onto five crumbling tiles, a 4-tile hole under a low rock, five more tiles, then solid ground. It's the Bridge shortcut from the Brief in small: a running jump in, then a short hop
    - A miss puts you back at the run-up. There's no way out underneath yet, because in Bridge that's the switchback's job
    - Timed by a scripted runner (`tests/piece_check.tscn -- crumble`): 3.11 s across, the same as flat ground. The hop has a window of 0.16 s with a short press and 0.07 s with a full one. Let go of the stick for more than about 0.23 s and you fall
    - Question for the playtest: does the floor make you hurry, or does it feel like decoration?
    - Playtest 2026-12-27: the tiles definitely make you hurry, and should spice up any level they're in. **Pass, 2026-12-27**
- Fixed 2026-12-27: a jump pressed just before a restart carried into the new run as a hop. It cost the scripted runner 0.14 s on Low Roof. `tests/jump_check.tscn` now checks for it

## Bridge
- Course 3, Bridge, in plain blocks. **Pass for now, 2026-12-27.** Its old skip saved no time either, so it got a new one, tested as a piece first
  - **The trapdoor**, Bridge's new skip. Built in the piece gym 2026-12-27, as piece 7. The gym now opens on it
    - Eight crumbling tiles, then a 7-tile gap with the switchback under it. Jump the gap, or stop and the floor drops you into a tunnel that runs under everything
    - Timed by a scripted runner (`tests/piece_check.tscn -- trap`): 5.22 s jumping, 5.93 s letting it drop you, 7.28 s missing. So the jump is the better bet if you land it more than about two times in three. The jump's window is 0.13 s
    - Also tried, in a throwaway copy: a 3-tile climb off the last crumbling tiles, and a crumbling island in the middle of a wide gap. Each saves about 2 s over missing, but trying it is always right, so there's no choice to make
    - The gym's camera now shows 10 tiles below you, so the tunnel is in view. Bridge needs the same
    - Questions for the playtest: do you ever choose to stop? Can you tell what the tunnel is before you fall in? Does the switchback feel like a fair price here?
    - Playtest 2026-12-27: it feels good, but only after enough attempts. Dropping was the better pick at first, and once the jump landed it was the only pick. High risk and high reward, but easy as a piece on its own. **Pass, 2026-12-27**
    - Still open, for Bridge: is the jump still an easy pick when you reach it once per run? If it is, make a miss cost more before making the jump tighter
  - **The course**, round 1, built 2026-12-27 in plain blocks, and painted once it passes. 100 tiles: four crumbling tiles with solid ground just below, a low rock over a shallow dip, a 5-tile jump onto a crumbling bridge with a hop under a rock, then the trapdoor
    - Falling off the bridge lands you in a pit with Ledge's hook as the way out. The first plan let that pit run straight into the trapdoor's tunnel, but then running off the edge would have cost nothing, because the tunnel is just as long as the top
    - Timed by a scripted runner (`tests/bridge_check.tscn`): clean 11.27 s. Letting the trapdoor drop you, 11.93 to 12.17 s. Falling off the bridge and landing the trapdoor jump, 12.23 s. Falling off the bridge and letting the trapdoor drop you, 12.93 s. Missing the trapdoor jump, 13.30 s
    - So the trapdoor jump is still the better bet if you land it more than about two times in three. Its window is still 0.13 s
    - Stopping on the first crumbling tiles costs 0.93 s, and running into the dip costs 0.41 s
    - Starting medal times: gold 11.40 (clean), silver 12.20 (one drop, or one small mistake), bronze 13.00 (a fall off the bridge, then the drop)
    - Questions for the playtest: at the trapdoor, do you ever choose to drop now that you reach it once per run? Does the switchback feel like a fair price? Do the first crumbling tiles teach "keep moving" with no text?
    - Playtest 2026-12-27: never chose to drop. The fast route was mastered in under 10 attempts, though the last jump can still throw off a run when focus slips. A small sample, from one player. No verdict on the switchback yet. **Pass for now, 2026-12-27.** No changes until it's been played inside the full run. If the trapdoor jump is still too easy there, make a miss cost more first
    - Left for the look-and-sound pass: painting it with tiles

## All four in one run
- All four courses joined into one run, with the rough Fork as it is (moved ahead of the finished Fork by Randall, 2026-12-27). **Pass for now, 2026-12-27.** It needs the splits, and the fade between courses that shows how far ahead of or behind your best you are
  - Built 2026-12-27: Ledge, Low Roof, Bridge, the Fork. The courses themselves haven't changed. The end screen shows all four splits with their medals, and restarting goes back to Ledge from anywhere
  - The fade takes 1.7 s with the clock paused. It compares you with the same point in your best full run, as the Brief says. With no full run saved yet, it shows only your time so far. That second part is a starting choice, not a logged decision
  - The scripted runner's best times on each course add up to 43.95 s: 9.03, 9.48, 11.27 and 14.17
  - Checked by a scripted runner that plays each course's last few tiles (`tests/run_check.tscn`)
  - Playtest 2026-12-27, on touch, the first two full runs: 51.65 s (9.45, 12.35, 13.28, 16.57), then 51.62 s (9.97, 11.58, 11.27, 18.80). The second run reached the Fork about 2.26 s ahead and gave nearly all of it back there when focus slipped. Low Roof is a large step up in difficulty from Ledge: neither run earned a medal on it. The Fork is the only course that seems unfinished. The joined run is good for now, and could use minor polish later. Still no verdict on the switchback
  - Questions for the playtest: do you want another run after a full one? At the big gaps, did being ahead or behind change what you tried? Does the switchback feel like a fair price?
- **A fix: the odd tune on the bottom route.** Reported from a playtest of Low Roof, 2026-12-27. Jumping along the floor under a skip played the chord meant for landing the skip itself, on all four courses. Now only a jump from the top route plays it. No times change. **Pass, 2026-12-28**
- **A fix: the stutter on the first switch to dark. Pass, 2026-12-28.** Reported from a playtest, 2026-12-28, on every course. The browser was building its shaders the first time a light touched something. Now the title builds them all while the game loads. In a fresh Chrome on the computer, the longest frame at the first switch went from 324 ms to 7 ms, and loading takes about a second longer. Not measured on a phone
- Pick the twist. **Picked 2026-12-28:** learn it in the light, then run it in the dark

## The finished Fork
- Course 4, the finished Fork. Its big gap uses Ledge's shape, with a tier at stake. Built in small pieces, each waiting for a pass:
  - **The crumbling bridge. Pass 2026-12-27.** Built 2026-12-27: the eight tiles under the low rock now fall 0.35 s after you touch them, where the rough version had plain floor
    - Running through costs nothing: the best scripted line is still 14.17 s. Let go of the stick for more than about 0.18 s and you drop to the middle, which finishes in 17.67 s. The third lantern hangs just past the low rock, over the crumbling tiles
    - Playtest 2026-12-27: it feels fine. Something still feels missing between lanterns 2 and 3
  - **A hop between lanterns 2 and 3. Pass 2026-12-27** (round 1, built the same day). After the jump at tile 33 there was nothing to press for about 2.2 s if you go for lantern 3. Now that jump lands on five crumbling tiles, then there's a 4-tile hole before the low rock. It's the crumble piece that passed in the gym, with the low rock just after the hole instead of over it
    - The best scripted line is still 14.17 s. The hop's window is 0.17 s with a very short press, 0.22 s with a short one and 0.47 s with a full one. Miss it and you drop to the middle
    - Question for the playtest: does that stretch feel finished now, or just busier?
    - Playtest 2026-12-27, two full runs on touch with this version. Lights on: 56.07 s (10.03, 11.92, 14.63, 19.48), tried the top. Then lights off: 47.62 s (9.87, 9.48, 11.27, 17.00), fast, with gold on Low Roof and Bridge. The dark looks better and may make it a little easier. The dark run came second, so some of that could be practice. To check, play the dark one first next time. The hop passes, and the game is starting to come together
  - **The bottom tier. Kept as it is for now, 2026-12-27** (round 1, built the same day), where the middle's dip was. Miss the middle's gap and you fall to the bottom: run right, climb back onto a long shelf, run left, and climb out onto the floor that leads to the finish. It's the gym's switchback with a longer shelf
    - Timed by a scripted runner: 21.12 s, against 16.87 s through the middle and 14.17 s for the best line. The Brief wants about 21.7 s
    - The middle's gap went from 5 tiles to 3. Under its low ceiling the 5-tile gap had a window of 0.15 s at best, which was fine when a miss cost 0.34 s but not when it costs about 4. It's now 0.25 to 0.38 s
    - Both climbs work first time if you run to the wall and then jump back. Jump too early and it usually takes a second try, about 0.75 s
    - The end screen can now say "safe", for a run that reached the bottom without getting past the tunnel entrance
    - Question for the playtest: does the way back feel like a fair price, or a chore? (The same question is still open for Bridge)
    - Playtest 2026-12-27: not played long enough to say. Rather than guess what other players will think, it stays as it is, and new players answer the question
  - Paint it with tiles. **Pass, 2026-12-28**

## Painting the courses
- **Paint the courses,** one small PR each, in the order Ledge, Low Roof, Bridge, the Fork. Only the look changes: every tile sits where it did
  - Ledge, 2026-12-28: jagged slate, and a new runner, lanterns, gate and bridge of light, which all four courses share. The results wait half a second so you see the gate light up. **Pass, 2026-12-28**
  - Low Roof, 2026-12-28, in slate. **Pass, 2026-12-28**. An earlier look, lit edges, was tried first and dropped for the slate
    - Still to watch with new players: with the lights on, do they see the low lip in time, now that it isn't a lighter color?
  - Bridge, 2026-12-28, in slate. **Pass, 2026-12-28**. It has new art for the crumbling floor, which the Fork shares: pale, broken slate with gaps in it. Its cracks light up when you step on it, and it falls in chunks
    - Still to watch with new players: can they tell the crumbling floor from solid rock before they land on it?
  - The Fork, 2026-12-28, in slate (the same item as "Paint it with tiles" above). **Pass, 2026-12-28**
    - A few scripted times moved by 0.03 to 0.1 s. On the plain blocks, stopping exactly flush with the first pit's edge got the runner stuck, sliding slowly down the wall. On tiles they stay standing, so the script now picks a different best timing there
    - Still to watch with new players: with every tier in the same slate, can they still tell where each route goes?
  - Playtest 2026-12-28, on touch, two full runs of the fully painted version. Lights on: **46.73 s** (9.68, 9.48, 11.27, 16.30), fast, with gold on Low Roof and Bridge. Then lights off: 54.45 s (9.88, 11.82, 15.93, 16.82), fast. The day before it was the other way around: the dark run was faster. The faster run has been a different mode each day, so there's no sign yet that the dark is easier or harder

## The first new player
Full runs on 2026-12-28, watched, with nothing explained:
- Over 100 s at first, about 70 s within 10 runs, mostly on the lowest route. Never stuck, shrugged off misses, and felt each course was a step harder than the last
- Went for time, not lanterns. Liked the crumbling tiles, and noticed the ahead-or-behind message between courses
- After about 5 runs, hadn't noticed there are two kinds of jump. They seem to have used long presses only
- Had to be shown the dark switch. It looked daunting, and they'd try it after mastering the courses in the light
- You could hear them improve: the tune got closer to a practiced player's. But not every run should sound or feel the same
- **Broken:** nothing. **Watch with students:** whether they find the short hop on their own. Change it only if several don't. **Polish:** the dark is hard to find, and sound (below). **For v1.0:** practicing one course, and more courses

## Sound, medals and the end screen
Phase 3, 2026-12-28 to 2026-12-30. A juice session on sound came first, then level tuning.
- A tune for each course, on the same lantern chime. First draft, in half steps from the chime's first note: Ledge 0 4 7 9 12, Low Roof -3 0 -1 0 4, Bridge 5 0 9 5 12, the Fork 7 11 14 12. Question for the playtest: after a few runs in the light, can you tell which course you're on with your eyes closed?
  - Round 1 built 2026-12-28. The notes are in each course's file in `courses/`. No times change, and the scripted runners hear all four tunes in order, with a hole where a lantern was skipped (`tests/fork_check.tscn -- light`)
  - First playtest 2026-12-29, two runs on touch (best 54.48): the tunes all sound different, but can't be matched to a course yet. A tune per course may not be what keeps players going. Merged 2026-12-29, with no pass or fail given: the question asks for a few more runs
- **The gate performs your run** (off hold 2026-12-30, see the decision log), on Ledge first. The cave goes dim, the view pulls back to the whole course, and a shadow runs your exact path in two seconds. Lit lanterns flare and sing in your rhythm. Missed ones are a silent beat with a pale ring
  - Round 1 built 2026-12-30, with `AnimationPlayer`. No times, medals or courses change. The show takes 3.4 s and replaces the half-second wait at the gate, so it adds about 2.9 s after Ledge on every run. On its own (`#ledge`), it plays before the end screen. The deep chord for lighting every lantern moved from the finish to the end of the show
  - Checked by a scripted runner (`tests/gate_show_check.tscn`): the same notes, holes and rhythm as the run, in the light and the dark, and a restart at any point puts everything back
  - Playtest 2026-12-30: "sick", and an instant pass. **Pass, 2026-12-30**
  - Still open: does a hole make players want to go fix it, and after ten runs is it still welcome, or in the way?
- **The gate performs your run on Low Roof, Bridge and the Fork too** (Randall's go, 2026-12-30). Crumbling floor falls again behind the shadow, and bridges of light open and go dark again
  - Round 1 built 2026-12-30. All four shows together add about 12 s to a full run, with the clock stopped. No times, medals or courses change. It also fixes a rare miss in Ledge's show: two things in the same instant could lose one of them, like a lantern's note.
  - Playtest 2026-12-30: all four feel helpful and special. They may help newer players spot their own mistakes much faster, which teachers call immediate feedback and scaffolding. **Pass, 2026-12-30**
  - Still open, for students: is it still welcome after ten runs?
- **Not built, on hold since 2026-12-29:** footsteps, landings and crumbling tiles that vary slightly each time
- **Level tuning before v0.5** (added 2026-12-29, see the decision log), one small PR each:
  - **Medals mean the same thing on every course** (merged 2026-12-29): gold is the hardest line with no mistakes, silver means you never fell, and bronze means you fell once. Gold, silver and bronze: Ledge 9.10, 9.70, 10.60. Low Roof 9.60, 10.30, 11.30. Bridge 11.40, 12.20, 13.60. The Fork 14.40, 16.50, 17.50
    - Ledge round 1 only loosened its medals. Playtest 2026-12-29, 5 runs in the light: gold for the long jump feels deserved, but there was no reason to go for the light, because a run with a fall earned a better medal than a clean run with the light
    - Ledge round 2: its third lantern moved from behind the tall rock to in front of it. Turning back for it took about 10.1 s. Now you stay low to touch it, jump late and climb over, for 9.32 to 9.53 s. The long jump is still 9.03 s and the only gold. Ledge is on version 2, so old bests for it and for full runs stop counting
    - A simulated player about 35 ms off on each press gets gold on about 40% of runs on Ledge, 45% on Low Roof, 87% on Bridge and 20% on the Fork. All four in one run is about 3%, so golds are collected across runs. Rough numbers, not people
    - Every silver time has been beaten on touch
    - Playtest 2026-12-29: much better, and merged. Whether each medal feels earned is still a question for students
  - **An overall medal,** built 2026-12-29: the lowest of your four course medals, collected across runs. One line on the end screen names it, and the courses to improve for the next one up. It's worked out from the saved bests, so nothing new is saved, and the dark has a set of its own
    - Question for the playtest: after a full run, does it make you want to go back for one course?
    - Playtest 2026-12-29, two full runs on touch: 47.40 in the light (overall bronze) and 49.92 in the dark (no overall medal yet). It feels much better, and it leaves best scores to improve in both modes. Whether students go back for one course is still a question for them
  - Low Roof stays as it is for now. Playtest 2026-12-29, the course on its own (`#roof`), 10 runs on controller, 6 in the light and 4 in the dark: gold 3 or 4 times, and a clean 9.48 s on the first run and the last. It doesn't seem unfair, only a very tight window that takes focus
  - Watch with students: do they keep falling at the hanging lip? The dips before it teach a short hop, but a short hop at that 5-tile gap has a window of only 0.07 s. If several do, make the gap 4 tiles. Timed on a copy: the window becomes 0.15 s, and a clean run is still 9.48 s
  - Bridge and the Fork stay as they are
- Left for the student playtest: which sounds are only decoration, or annoying
- **The end screen, at the title's level** (added 2026-12-29, see the decision log): the same cave with the gate lit, the medals as hanging lanterns, and the text in mirrored pairs. Round 1 built 2026-12-29 from mockups Randall passed. No times or medals change
  - Question for the playtest: right after a run, do you find your time first, and then what to chase next?
  - Playtest 2026-12-29, two full runs on touch: 51.33 in the light and a first full run in the dark on this build, 49.45. Merged. The middle felt a little jumbled, and everything else had enough room
  - Round 2, 2026-12-29: the total went from size 50 to 40, so there's now an even gap of about 19 pixels between it and the medals above, and between the line under it and the gate below. Before, the gaps were 16 and 12. **Really clean, pass, 2026-12-29**

## Into the dark
Phase 4, the twist, 2026-12-29 to 2026-12-30.
- **The lights go out** (built 2026-12-29): with a medal on every course in the light, the end screen's lanterns go out one by one, then the gate, until there's only the runner's lantern. It grows and finds four unlit ones, and the dark stays until you press jump. Once ever. Round 1 played 2026-12-30: works, but the dark was too quick and too careful. Round 2 of 2 built the same day: about 10 seconds from the finish to the whole dark cave, which now waits for you. After that the switch glows there, and it shows your bests in the other cave. `#lights` on the end of the web address plays the moment with made-up medals and a save of its own
  - Playtest 2026-12-30, round 2: once it's fully dark, it makes you want to go in. The easiest call of the project so far. **Keep, 2026-12-30**
  - Question for students: without being told anything, do they try the switch, or start a run in the dark?
- **Your best run lights the dark** (built 2026-12-30, round 1): a shadow of you carries a lantern along your best run in the light, at its exact speed, and never waits. Your own light reaches 5 tiles at most while it leads, where it was 17 at top speed. It leaves a glowing trail. Bests from before this have a time but no path, so the next finished run in the light becomes the guide, even a slower one. After that, only a faster run replaces it
  - Playtest 2026-12-30, on Ledge: it landed on the first try, and may make the dark easier to get into for new players. **Keep** for now
  - Playtest 2026-12-30, on all four courses, and on a controller: **Pass.** The trails stay, because they draw the jump's own parabolas
  - Questions for students: with the shadow, is the dark still a challenge? On the Fork, is following it down to a lower route a dare or a trap?

## Between courses
Phase 5, asked for 2026-12-30 after full runs on a phone.
- **Built 2026-12-30. Pass in round 1, the same day.** No course, medal or clock changes. Question for the playtest: does it carry you into the next course, and is it still welcome after ten runs?
  - The way across: the dark closes in on the gate's flame, the flame leaps over your time on a parabola, and the next course opens out of your lantern. It takes about 2 s, where the plain fade took 1.7
  - The view used to stop dead at the gate, and on Bridge and the Fork it dropped for a quarter of a second and jumped back. Now it follows you to a stop
  - The playback's sound: crumbling floor and landings played up to 60 times a second, each one cutting off the last. Now they're softer and spaced out, and the notes are plucked, with no echo to smear them together
  - The jitter: never seen in a test browser, even slowed down four times. What did show up was a freeze while a course loads, about twice as long on Bridge and the Fork (0.7 s against 0.4 s, slowed down). Every light was drawing its own copy of one picture. They share it now, and all of them load in about 0.15 s. The flame also waits for smooth frames before it leaps
  - Playtest 2026-12-30, on an Android phone: the flame's leap is one of the game's big moments, the animation problems are gone, and no jitter showed up. The playback's sound is fine too, so it needs no more tuning. No verdict yet on ten runs in a row

## Full screen on phones
- [x] **A home screen copy** with its own icon, which opens full screen on its own
  - Chrome's message about leaving full screen can't be turned off by a page, and iPhones don't let a page go full screen at all. The copy never has to ask, so neither gets in the way
  - Playtest 2026-12-30 on an Android phone: the right way to play on mobile, and the icon beats Godot's default one. **Pass, 2026-12-30.** Not tried on a real iPhone yet

## Leaving the page mid-run
- **Built 2026-12-31.** The browser stops sending frames to a hidden page, so the clock always stopped while you were away. But it started again by itself when you came back: 3 seconds with nothing pressed cost 3 seconds. Now the clock, the runner, the crumbling floor and the shadow all wait for your next move, jump or restart. If your first tap only brings back full screen, it doesn't count as a move
  - Checked by `tests/hold_check.tscn`, and in a test browser on keyboard and touch. No course, medal or save changes
  - Playtest 2026-12-31: looks good. **Pass, 2026-12-31**

## Piece gym results
A skip passes if it saves at least 0.5 s against the way around it. A tier passes if it lands within 1 s of its target.

| Piece | Time | Pass? |
| --- | --- | --- |
| The gap (5 tiles) | Costs nothing. Take-off window 0.35 s | Yes, passed as part of Ledge |
| The lip (2 tiles up, 1 tile after a 5-tile gap) | Clean costs nothing, clipping it costs 0.27 s. Clean take-off window about 0.14 s | Yes, but it's as tight as the skip. One tile further back, a full jump from the edge clears it and it teaches nothing. Randall: fair |
| The skip (7 tiles), then a 5-tile gap | Saves 0.98 s against the best hook found. Take-off window 0.13 s | Yes. Randall: very difficult, as it should be |
| The hook (under the skip) | 4.53 s at best, against 3.56 s for the skip | Yes. Randall: not a chore |
| The pit (5 wide, 3 deep, under a low roof) | Dropping through costs 0.33 s at best. Jumping clean over it has a 0.11 s window. 4 wide is too easy to clear, and 6 wide costs nothing | Yes, passed as part of Ledge |
| The half-press (6 tiles, 1 down, under a roof 4 up), then a 5-tile gap | Saves 0.97 s against the best way out underneath. Take-off window 0.12 s with the right hold, 0.05 s with a full press | Yes on time. Randall: more a skill than a guess |
| The switchback (under a 7-tile gap, shelf 6 tiles long) | 6.04 s at best, against 4.00 s for the gap | Yes on time. Randall: seems fair, but judge it in a course |
| The crumble (5-tile gap, 5 tiles, 4-tile hole under a rock 3 up, 5 tiles) | Costs nothing if you keep running. Hop window 0.16 s with a short press, 0.07 s with a full one | Yes. Randall: definitely makes you hurry |
| The trapdoor (8 crumbling tiles over a tunnel, then a 7-tile gap over the switchback) | 5.22 s jumping, 5.93 s letting it drop you, 7.28 s missing. Take-off window 0.13 s | Yes. Randall: high risk, high reward, but easy on its own |

## Tune rounds
Two per target, then keep, cut or park.
| --- | --- | --- |
| Screen fill | 1 | **Keep**, 2026-12-22 |
| Ledge's wide gap | 2 | **Keep**, 2026-12-25 |
| Ledge's medal times and its light | 2 | **Keep**, 2026-12-29 |
| The rough Fork's choice at the gap | 1 | **Keep** as it is, 2026-12-27, without a playtest of round 1. No more rounds before students play, unless something is broken |
| The lights going out | 2 | **Keep**, 2026-12-30 |
| The gate performing your run | 1 | **Keep**, 2026-12-30 |
| The same show on the other three courses | 1 | **Keep**, 2026-12-30 |
| Your best run lighting the dark, on Ledge | 1 | **Keep** for now, 2026-12-30 |
| The same guide on the other three courses | 1 | **Keep**, 2026-12-30 |
