## Carried to the 5C plan and later

- Flynn's look at the story art (`build/art/characters/preview-r2.html`, `build/art/scenes/preview.html`). After his approval, step ART-LLC makes the shipping set on an account the LLC holds; it goes into `App/Resources/Assets.xcassets` under the same names, and the optional `build/art/DraftArt.xcassets` source leaves `project.yml`.
- The music loop (MUS-01). The player and the Settings switch already handle `music-loop.m4a`.
- The rename to Printwick (NM-02): `TownName.current`, plus the places NM-02 lists.
- From the 5A review: item 5, the first sounds may lag because players are made on the first tap (listen on the phone first); item 6, the Settings text stops growing at xxxLarge and the level card at accessibility2 (with the 5C restyle); item 7, the audio session is not started again after an interruption (unconfirmed).
- A Story list to replay scenes (spec 5.2 leaves it for later).
- Before a later version adds a villager or a scene: an older build that opens such a save cannot read it and starts a new game (D10). Decide then whether ids a build does not know are skipped instead.
- Order rewards and blueprint prices are starting values. Spec 3.1 says to change the Town Hall price first if testers buy it too early.
- The held "Ready in 15 min." banner of a started build can come a little late when a scene and the notes card come first. Accepted.
- The spawn under an idle hand: while the tutorial's hand drags one Twig to the other, the idle wiggle can also play. Accepted.

- From the 5B phase end (5B-16, walkthrough and whole branch review; all minor):
  - `OrderRow`: a fast double activation of Hand over with VoiceOver says the delivery twice, though only one happens. Announce only when `handOver` delivered.
  - A piece an order wants has nearly the same gold border as a top piece (`CellView`). Give it its own color or badge with the 5C restyle.
  - A filler card's line that a scene interrupts plays again after the scene (`GameModel.play`). Put back only story orders, if it bothers anyone.
  - `isDragging` is one switch for the board, the storage and the town grid, so with two fingers dragging two things a scene can start when the first one lets go. Nothing sticks.
  - The tack on the poster stretches into an oval at large text sizes (`PosterSheet`).
  - The Town tab's "One blueprint at a time" line fills its box at three lines (older than 5B).

## Appendix: what was checked while this plan was written

- Every task was built as one commit in a scratch copy of the repo and the app's and the core's full suites ran at each commit that changes them. Final: core 328 and app 552 tests, 0 failures, on the spare iPhone 17e simulator (iOS 27). The blocks in this file were taken from those commits by a script, then put back into a fresh copy with `tools/session/plan_code.py`; the result was identical file by file, and so were the two sound files that Task 6's command makes. (After the last full round, 6 points of padding changed in Task 10; the final code ran in full again, the commits in between did not.)
- The real app ran from a fresh install through the first delivery, and from the two seeded saves through the first loaf, the second cottage's start, the bell and the closing scene (Task 16's scripts). Pictures were looked at for each moment, also with Reduce Motion and at two larger text sizes.
- That run found one bug that no test had: a piece handed over from the left card seemed to fly to the neighbor, because that card moved over at once. The emptied place now stays (D8, `orderPlaces`).
- Card row, HTML mockup, longest real texts, two 76 point cards, 8 point gaps. Large text on 375, 390 and 402 wide phones: the old panel is 77 points tall, the row needs at most 74. xxxLarge: 98 against at most 97. accessibility1: 113 against at most 99.
- Card row in SwiftUI: 74.7 points at Large and at most 93.4 at larger sizes on a 358 wide row. The old panel was 74.7 at Large and 93.3 at xxxLarge and up. On the narrowest phone at xxxLarge the row may be a few points taller than the old panel was.
- Not checked: VoiceOver itself, sounds by ear, haptics, a real phone, iOS 17, and whether the new lines match something known (Task 5 does that).

### What the review changed (step 5B-P2, 2026-12-18)

- Code, both in Task 12: the Goal card's tick waits while the Send to town row has the card's place (D7), and Voice Control knows an order card as "Hand over" and by the villager's name. All 15 code tasks were then put into a fresh copy from the plan text, and both full suites ran on the result. The commits in `build/5b-scratch` are from before these two changes.
- Also tried on the spare simulator: Send to town does not open the poster as well. In a core test, a player who does only what the Goal card says reached the closing scene in 20 of 20 random games, and no order broke a rule of spec 3. That player never sees `onlyTheBell`, because it needs level 3 before the bell.
- Known and left as is: when a sheet or scene closes, VoiceOver reads Tansy's line again; the tutorial keeps asking for Mavis's Plank until it is handed over, even when the player is already further on (spec 5.4).

### Notes for whoever changes this plan

- Spec coverage: 3 and 3.1 in Task 4; 4.1 in Tasks 6 and 13; 4.3 (bell, order delivered) in Task 6; 5.1 in Tasks 2, 4, 7, 11, 12, 13; 5.2 in Tasks 3, 8, 10; 5.3 in Tasks 1, 2, 3, 5; 5.4 in Tasks 3, 14; 7 in Task 3; 9 in Task 9; 10 and 11 in every task and Task 16.
- If a block has to change, change the code first, test it, then paste the new block. The blocks of later tasks are diffs against the earlier ones, so a change in an early file can make a later diff stop fitting: `plan_code.py <task file> --check` tells.
