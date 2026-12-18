# Mergevale phase 5 design: polish and story foundations

Date: 2026-12-13. Status: decided. Updated 2026-12-18 (step SPEC-5B): the 5B part now describes the approved story, "Make the Poster True" (`docs/story/chapter-1-cast-poster.md`, approved by Flynn 2026-12-14, "1a 2a 3a"). The poster is the Goal card, Tansy Platen leads the tutorial, and the six villagers, their orders and the scene conditions are set in section 5. The choices made in this update are in section 2.2, each the recommended option under Flynn's standing rule of 2026-12-14. Part 5A is built and merged (PR #5). History: on 2026-12-13, later the same day, Flynn answered the follow up list ("1a 2a 3a 4a"): story premise 1, Make the Poster True (`docs/story/premises-2026-12-13.md`); art style B, gouache; every proposed change in section 2.1 as recommended; and the ai-bridge Gemini fix. He also asked for a new game name based on the premise, and for coding jobs to go through ai-bridge where it fits to save usage. The cast and chapter 1 for the new premise were still to come back for his approval then. Before that: Flynn answered section 2 on 2026-12-13 ("1a 2a 3a 4a"): decisions 1, 2, 3 and 5 are approved as written; for decision 4 he asked for a new story ("revamp the story"), so the cast and chapter 1 were redrafted. Flynn set the direction on 2026-12-13 (handoff `docs/HANDOFF.md` sections 7 and 8) and his standing rule is to go with the recommended option and stop only for large decisions. Every choice below is the recommended one; the large ones are in section 2 for his yes. Builds on the main spec (`2026-12-10-mergevale-design.md`) and phases 2 to 4. Branch `phase-5`, made from `main` after PR #4 (phase 4B) was merged. Research behind it: `docs/research/travel-town-notes.md` (Flynn's Travel Town recording, mechanics only). The cast and chapter 1 are in `docs/story/chapter-1-cast-poster.md`; `docs/story/chapter-1-draft.md` is the dropped first story, kept only as a record.

## 1. Goal

Today the game plays correctly but feels plain: code drawn art, no characters or story, no sound or haptics, six small animations, a big hint panel instead of goals, and an empty board at the start (handoff section 4). Phase 5 makes it feel finished and gives it a reason to play, without changing the merge and town rules that already work:

- feel: motion, haptics, sound and music on every main action, all respecting Reduce Motion and the silent switch;
- villager orders: cards above the board, each a villager asking for board pieces; orders become the main "what next" and replace the hint panel;
- story: Tansy Platen, a traveling printer, has posted a poster for a town that is not built yet, and the people it promised things to are arriving. They are met in short portrait scenes whose stills move slightly; chapter 1 runs from first launch until every line of the poster is true and the town is at level 3;
- a first run tutorial led by Tansy instead of hint text;
- a board that starts with things to discover;
- the new look: art made through ai-bridge, and the top bar, menus and Shop redone in one style.

The idle layer (phase 6), the server (phase 7) and the store and Gems (phase 8) are not part of phase 5.

## 2. Large decisions (recommended option first; Flynn to confirm)

1. Three parts, each with its own plan, branch, reviews and tester build, in this order:
   - 5A, feel and sound. Motion, haptics, sound effects, music and a small Settings sheet, on today's art. No story, no new save data.
   - 5B, orders, story and tutorial. The poster's Goal card and villager order cards replace the hint panel; story scenes; chapter 1; the tutorial led by Tansy. Needs the approved cast (done 2026-12-14) and the character portraits.
   - 5C, the discover board and the new look. Overgrown cells on a new board; pieces, generators, buildings and scenes redrawn in the approved style; top bar, menus and Shop restyled.
   Why: 5A changes how every tap feels and needs nothing from Flynn but a sound batch yes, so it can build while he reviews the cast and the art style. 5B carries the most new rules (orders, scenes, save version 7). 5C carries most of the art and is easier once the style is proven on the portraits in 5B. The art style preview page (section 9) is made right after this spec is approved, so Flynn's pick is ready before 5B needs it.
2. Art moves from code drawn SVG to images made through ai-bridge. The ChatGPT engine (`openai`) makes every image that ships; Gemini only makes quick drafts and variations. The SVG pipeline stays until each image is replaced, and every prompt and pick is kept in the repo so the style can be repeated. What the terms say (checked 2026-12-13 on the official pages, details in section 9.3): OpenAI's terms give the output to the account holder, so images made on Flynn's personal ChatGPT plan would belong to Flynn personally, not to Dune Water Studio LLC (an inference: no official page covers images made through Codex specifically), and OpenAI gives no protection against infringement claims. Recommended before the App Store release: make the shipping art on an account the LLC holds (ChatGPT Business or the API), whose terms say the business owns the output. A written assignment of earlier art from Flynn to the LLC is the other route, but OpenAI's terms say rights under them may not be assigned, and whether that covers output already received is unclear, so that route needs a lawyer's view. This is not legal advice; Flynn decides. Approved 2026-12-13 ("2a"): drafts on Flynn's personal plan now, the final shipping art on an account the LLC holds before launch. Flynn also wrote, the same day: "i grant dune water studio permission to use my images" (his permission for Dune Water Studio LLC to use the images he makes).
3. Orders and a Goal card become the main guide, and orders the main source of coins. The row above the board holds one Goal card (what the town needs next, and Send to town) and up to two villager order cards, each asking for one board piece (tiers 1 to 5), never a town piece, so the town still needs merged top pieces. The hint panel goes away. Orders never cost energy.
4. The story cast and chapter 1 outline (approve, or ask for changes). Nothing of the story is drawn or coded before that yes. 2026-12-13: Flynn asked for a new story after the first draft's premise (coming home to a childhood valley with a stopped mill) turned out close to a live merge game's; the new draft replaces `docs/story/chapter-1-draft.md` and is checked for originality before he sees it. 2026-12-13, later: Flynn picked premise 1, Make the Poster True (`docs/story/premises-2026-12-13.md`), with the working names Tansy Platen, Otto Brindle and Mavis Trot. The cast and chapter 1 for it come next. 2026-12-14: approved ("1a 2a 3a"), recorded in `docs/story/chapter-1-cast-poster.md`: Tansy hired the player directly, a household child comes in a later chapter, and the six characters stand as written.
5. Music: one calm loop made with ElevenLabs, at Flynn's yes for that batch. ElevenLabs allows sounds and music in a sold game only when they are made on a paid plan, and its music only while the game stays an "Indie Game": under 500,000 dollars of lifetime revenue for the game and under 1,000,000 dollars of revenue from all of the studio's games in its last financial year, both after Apple's cut (with 60 days to move to a higher plan if the game outgrows that). Its Free to Pro plans say "for individual use", so a plan held by the LLC may need to be Scale. If Flynn prefers to avoid those conditions, the fallback is a CC0 loop or no music at first. Sound effects come from Kenney's CC0 packs either way. Approved 2026-12-13 ("4a"); the batch itself still needs his yes, after a balance check, and 5A can ship before the loop is made.

### 2.1 Changes from the 5A planning (2026-12-13; Flynn answered "3a": all six as recommended)

Reading the code for the 5A plan turned up places where the approved rules in section 4 cannot work as written, or need a choice. Recommended option first. Flynn's answer, 2026-12-13: "3a", the recommended option for all six items, so 5A builds them as D4, D6, D7, D8, D9 and D10 in the 5A plan.

1. Settings gear and Start over. A fifth 44 point button in the board header squeezes "Mergevale" below half size on smaller phones and at large text sizes (measured from the bundled fonts). Recommended: the gear takes the New game button's place, and "Start over" moves into the Settings sheet as a red row with today's confirmation question. Other choice: the gear on the Town header only (Settings could not be reached from the board).
2. Music switch. No music loop exists until the ElevenLabs batch (decision 5). Recommended: the Music switch stays hidden until a loop is in the app, so testers never see a switch that does nothing. Other choice: show it from the start.
3. Send to town. The system tab bar cannot bounce and gives no position to fly to. Recommended: the piece flies toward the Town tab's usual spot and fades, and the Town tab shows a number badge (how many pieces arrived since you last looked) instead of a dot, cleared when you open Town. A real bounce comes with the custom tab bar in 5C (section 6.2).
4. Buildings that finish while the app is closed. Recommended: the dust puff and settle play only for buildings that finish while you watch the town; ones that finished while you were away just show finished, with the banner, sound and haptic as usual. Other choice: hold the puff until you next open the Town tab.
5. New town level card. Recommended: the card is a full screen moment that holds the "Town level N!" banner until you close it (the order section 5.2 asks for). This changes 10 existing app tests, which then close the card first.
6. Refused taps. A generator tap refused because the game clock is waiting (phase 4B) also shakes, like a full board or no energy.

### 2.2 Changes for the poster story (2026-12-18, step SPEC-5B)

Checking the approved cast and beat sheet against the rules and the code turned up places that needed a choice. Each one takes the recommended option (Flynn's standing rule, 2026-12-14); he can change any of them before the 5B plan is built.

1. When chapter 1 ends. The closing scene waits until all eight poster lines are true and the town is at level 3, in whichever order they come. The cast file suggested level 3 and the bell only, but both can happen with the oven, the Warehouse or the Park bed line still open, and then "the town kept the whole promise" would be false.
2. Whether a scene is due is worked out from the saved game, not from a passing event, so closing the app never loses a scene (section 5.2).
3. Length. Scenes are 1 to 3 lines and the closing scene up to 8, as the approved beats are written. The old rule was 3 to 8.
4. First order. The first delivery is Mavis's Plank, because merging the two starting Twigs always makes one. Tansy's Twig comes second.
5. Roofing orders. No villager in the cast orders Roofing, so its filler orders come from Otto (a mason) and Len (a carter).
6. Order cards show the portrait, the piece and the coins, not a quoted poster line or the spoken line: with a Goal card and two order cards side by side there is no room for a sentence. The spoken line shows in the banner when a story order arrives, and again when the card is tapped.
7. The whole poster opens from the Goal card (section 5.1), since the card has room for one line of it.
8. The Shop stays open from first launch, as today (the code has no unlock for it). From Len's arrival it shows his portrait: he keeps it, he does not unlock it.
9. The name. Flynn picked Printwick (2026-12-13, "2a"). The app, the repo and this spec's title keep Mergevale until step NM-02, which waits on the register search (NM-01c). The poster's headline is the town's name, read from one place in the code, and no story line contains the name, so the rename changes one string.

## 3. Numbers and smaller choices (starting values to tune)

| What | Value |
| --- | --- |
| Cards above the board | 1 Goal card and up to 2 order cards, side by side |
| Goal card | the poster: one line of it that is not true yet, and under it the next town piece the waiting blueprint needs (or the next town step, such as "Put the cottage blueprint down"); holds Send to town while a top tier piece is picked |
| Pieces per order | 1 (multi piece orders are left for later) |
| Pieces orders ask for | story orders: the six in section 5.3 (tiers 1 to 3); filler orders: tiers 2 to 5 of chains whose generator is on the board, up to tier 3 at town level 1, 4 at level 2, 5 at level 3 |
| Order reward | coins: 1 for a tier 1 piece, 2 for tier 2, 4 for tier 3, 8 for tier 4, 16 for tier 5; a story order also ticks that villager's copy of the poster (section 5.1). Rewards stay well below Shop prices (a tier 3 piece costs 15 coins in the Shop and pays 4 in an order), so buying a piece to hand over never pays |
| New order after a delivery | slides in after 1 second |
| Story orders | one fixed order for each of the six villagers (section 5.3), shown first while open; Ada and Bryn, who bring a generator, order from its chain |
| Filler orders | only once energy is on (after the first cottage); made from the rules above with the game's seeded random numbers, from villagers already in town and only from their own chains (section 5.3), never two cards asking for the same piece and never two from the same villager. Before that, only the chapter's story orders show, since taps are free until energy turns on |
| Overgrown cells on a new board | 18, around the edges, each hiding a tier 1 to 3 piece of Lumber, Stone or Roofing |
| Clearing an overgrown cell | a merge in any of the 8 cells around it |
| Idle nudge | after 10 seconds with no touch, two pieces that can merge wiggle once; off with Reduce Motion |
| Portrait scene length | 1 to 3 lines, the closing scene up to 8; tap to go on; Skip always shown |
| Save version | 7 in 5B (orders, story, tutorial), 8 in 5C (overgrown cells), so each tester build has its own format |

### 3.1 Order economy (the math behind the rewards)

- A generator tap drops tier 1 (weight 85) or tier 2 (weight 15), so one tap is worth about 1.15 tier 1 pieces on average. A tier N piece takes 2 to the power N minus 1 tier 1 pieces: about 1.7 taps for tier 2, 3.5 for tier 3, 7 for tier 4 and 14 for tier 5.
- Rewards double with each tier (1, 2, 4, 8, 16), so every order pays about 1.15 coins per tap spent on it, whatever the tier. A full bar of 100 energy spent only on orders makes about 115 coins; energy comes back at 30 an hour, so at most about 35 coins an hour from orders. Three cottages on roads make 30 an hour (capped at 30 each until collected). Orders roughly double an active player's coin income; they do not replace building.
- The Shop sells a tier 3 piece for 15 coins and a tier 4 for 30, about 4.3 coins per tap of pieces, nearly four times what orders pay. Buying a piece to hand over always loses coins.
- Before energy turns on, taps are free, so filler orders would pay unlimited coins. Only story orders show until the first cottage is finished (section 3). The six story orders pay 10 coins in all.
- What it changes: the Warehouse (120 coins) is about one bar of order taps and the Town Hall (300 coins, from level 2) about 2.6 bars, so buying blueprints early gets quicker. Recommended: keep these rewards and prices for the 5B tester build and retune the Town Hall price first if testers buy it too early. All numbers stay starting values to tune.

## 4. Rules, part 5A: feel and sound

### 4.1 Motion

Each item has a full version and a Reduce Motion version (a crossfade or no movement).

| Moment | Full | Reduce Motion |
| --- | --- | --- |
| Generator tap | the piece arcs from the generator to its cell; the generator squashes a little | the piece fades in |
| Tap refused (board full, out of energy) | the generator shakes once | no shake; the banner as today |
| Merge | both pieces pull together, the new piece pops (1.0 to 1.2 to 1.0) with a small sparkle; a higher tier gives a bigger pop | the new piece fades in |
| Send to town | the piece flies to the Town tab, which bounces | the piece fades out; the tab gets a dot |
| Collect coins (cottage bubble, gift, order) | coins fly to the coin count, which rolls up | the count changes at once |
| Energy refilled (new level) | the energy count pulses | no pulse |
| Building finished | a dust puff and the building settles in | a fade |
| New town level | a full screen moment: the level number, what it unlocked, a short burst of confetti; tap to close | the same card without confetti |
| Idle nudge | two mergeable pieces wiggle once after 10 seconds without a touch | none |

### 4.2 Haptics

Through SwiftUI's `sensoryFeedback`: a light tap for a merge, a medium one for a merge to tier 5 or 6, success for a delivered order, a finished building and a new level, and a soft warning for a refused tap. A Settings switch turns haptics off.

### 4.3 Sound and music

- Sound effects for: generator tap, merge (pitch rising with the tier), refused tap, send to town, coins, order delivered, building finished, new level, button taps and sheets opening. They come from Kenney's CC0 packs (Interface Sounds, UI Audio, Impact Sounds, Music Jingles); each pack's `License.txt` is kept beside the sounds in the repo. A few custom effects may come from ElevenLabs in the same approved batch as the music.
- One music loop on the board and town (decision 5), quiet and short enough to keep the app small.
- The audio session is "ambient": the silent switch mutes the game and the player's own music keeps playing.

### 4.4 Settings sheet

A gear button opens a small sheet with three switches: Sound effects, Music, Haptics (all on at first), plus a row that opens the system notification settings for Mergevale. The choices are kept in UserDefaults (already declared in the privacy manifest), not in the save.

## 5. Rules, part 5B: orders, story and tutorial

### 5.1 Orders

- The row above the board, where the hint panel is today, holds one Goal card and up to two order cards (section 3). With no order open (before the first merge) the Goal card takes the whole row.
- The Goal card is Tansy's poster. It shows one printed line that is not true yet, and under it what makes it true next. Which line: the open blueprint's own line if it has one (section 5.3), otherwise the first line in printed order that is not true, whose building is not already being built, and that can be worked on now: line 3 needs the Flour sack on the board, line 5 the Flower basket, and lines 7 and 8 town level 2, when the Town Hall can first be bought. When a line becomes true it shows ticked for a moment before the card moves on (a crossfade with Reduce Motion).
- Tapping the card, away from its button, opens the whole poster as a sheet: the town's name, the eight lines with the true ones ticked, and below them a portrait of each villager in town, ticked once their story order is delivered (their copy). The words are live text over a paper picture, never part of the picture, so they follow Dynamic Type and VoiceOver reads each line with "true" or "not yet".
- Under the poster line, the card says what the town needs next: the next town piece the waiting blueprint needs, with the generator whose chain makes it (for example "Next: a Timber wall, from the Tool shed"), or the next town step. Flynn's recording shows the reference game never saying where a needed item comes from; Mergevale always does. When a top tier piece is picked it shows "<piece> is ready for the town." and the Send to town button, as the hint panel does today. Open blueprint parts come before villager wishes, so orders fill the time while builders work.
- Each order card shows the villager's portrait, the piece wanted (with a tick when a matching piece is on the board) and the coins it pays. The villager's line ("One Plank, please. ...") shows with their portrait in the banner when a story order arrives, and for any order when its card is tapped; VoiceOver reads it with the card.
- When the wanted piece is on the board, the card shows a Hand over button and the matching piece gets a soft glow. Tapping Hand over takes that piece off the board (if there are several, the first in reading order: smallest `y`, then smallest `x`) and pays the reward, with the 5A motion.
- Pieces in the town's storage do not count; only board pieces do.
- A delivered card leaves, and a new order slides in after 1 second: the next open story order if there is one, otherwise a filler order (section 3). Orders never hold up the story: no scene and no poster line waits for a delivery.
- The row keeps the same height whatever it shows, so the board never moves.
- Orders are part of the save. No order asks for a chain whose generator is not on the board (Ada's and Bryn's story orders wait for theirs to land); if a generator is somehow missing, its orders are swapped for new ones at the next catch-up.

### 5.2 Story scenes

- A scene is a background, one or two character portraits at a time and 1 to 3 lines (the closing scene up to 8), each with the speaker's name. Tap anywhere to go on; Skip ends that scene. A scene counts as seen when it ends or is skipped.
- Slight motion (Flynn: "make the stills slightly move"): the background pans slowly, portraits breathe (a very small scale change over a few seconds), the speaking character leans forward a touch and the other dims a little, and the layers shift slightly against each other when lines change. With Reduce Motion everything holds still and lines crossfade.
- Every scene has a condition that is read from the saved game (the table in section 5.3), such as "two cottages are finished". A scene is due when its condition holds and it has not been seen. The app looks after every action and catch-up, so a scene the player missed by closing the app is still due next time, and one whose moment has passed (a build that started and has since finished) is simply not due any more. Deliveries start no scenes.
- Scenes never start in the middle of a drag or while a sheet is open; they wait and play next. Several due at once play one after another, in the table's order.
- A line that names the piece just made uses that piece's name. The first top piece can be a Timber wall, a Stone foundation or a Roof, so Tansy's "That Timber wall goes straight to the cottage plan." is written as "That <piece> goes straight to the cottage plan." The name comes from the save's list of discovered pieces: the top piece in it, or the first in chain order (Lumber, Stone, Roofing) if the scene plays late and there are several.
- VoiceOver reads each line with the speaker's name. Text follows Dynamic Type with the same size limits as the banners.
- When one event brings several things at once, they play in this order: the full screen level moment, then the story scenes, then the card that asks about notes, then the banners (which already queue). The notes card matters here because the second cottage is the first timed build: it opens the notes card and Otto's scene at the same moment.
- Each scene plays once. Seen scenes are kept in the save. A Story list to replay them is left for later.

### 5.3 Chapter 1: Make the Poster True

Chapter 1 runs from first launch until all eight poster lines are true and the town is at level 3, on the content that exists today. The cast, their looks and the approved lines are in `docs/story/chapter-1-cast-poster.md`; where that file says "proposed", this section decides. The player is unseen, unnamed and silent. Chapter 2 and later valleys come with later phases.

The villagers. Who is in town is worked out from the saved game, never saved on its own.

| Villager (id) | In town when | Story order: piece, coins | Opens | Filler orders from |
| --- | --- | --- | --- | --- |
| Mavis Trot (`mavis`) | always | Plank (Lumber 2), 2 | after the tutorial's first merge, or at once when the tutorial is already done | Lumber |
| Tansy Platen (`tansy`) | always | Twig (Lumber 1), 1 | after Mavis's is delivered | Lumber |
| Otto Brindle (`otto`) | a top piece has been made | Pebble (Stone 1), 1 | when he is in town | Stone, Roofing |
| Ada Kett (`ada`) | 1 cottage is finished | Wheat (Bakery 1), 1 | when she is in town | Bakery |
| Len Vale (`len`) | 2 cottages are finished | Board stack (Lumber 3), 4 | when he is in town | Lumber, Roofing |
| Bryn Marlow (`bryn`) | the town is at level 2 | Bud (Garden 1), 1 | when they are in town | Garden |

If more than two story orders are open, the cards show the first two in this order.

The poster. Whether a line is true is worked out from the town, never saved. Finished buildings are never removed, so a line that is true stays true.

| Line | True when | Goal card with no blueprint open |
| --- | --- | --- |
| 1. A cottage for the baker | 1 cottage is finished | Put the cottage blueprint down |
| 2. A roadside cottage for the shop | 2 cottages are finished | Put a second cottage blueprint down |
| 3. The finest bread in three valleys | a Bakery oven is in the town | Next: a Bakery oven, from the Flour sack |
| 4. Room for a gardener | the town is at level 2 (6 points; in a new game, always the third cottage) | Put a third cottage blueprint down |
| 5. A park in flower | a Park bed is placed as decor | Next: a Park bed, from the Flower basket |
| 6. A warehouse for town supplies | the Warehouse is finished | Put the Warehouse blueprint down (free from level 2, 120 coins before) |
| 7. A town hall at the crossroads | the Town Hall is finished | Put the Town Hall blueprint down (free at level 3, 300 coins from level 2) |
| 8. A bell you can hear from either road | the Town Hall is finished | the same as line 7 |

- An open blueprint's own line: the Warehouse has line 6, the Town Hall line 7, and a cottage has line 1, 2 or 4 while that is the next cottage line not true. A later cottage has no line; its card shows only the next part.
- When the piece a line or blueprint needs is already in the town's storage, the card says to place it or put it in.
- When no line left can be worked on now (often only the Town Hall is left and it is being built, for 4 hours), the card shows the first line being built with the time left.
- The second cottage does not have to touch a road for line 2; Len's scene says what a road does.
- All eight lines true but the town below level 3 is common (the smallest such town has 11 points, level 3 needs 16). The card then shows the points left and what gives them: a cottage 2, a Park bed 5.
- After the closing scene the card has no poster line. It keeps showing an open blueprint's next part, or that a blueprint can be put down, until chapter 2 brings the next poster.

The scenes, in playing order. Beat numbers are from the cast file, section 5.

| Scene id | Beat | Due when | Who |
| --- | --- | --- | --- |
| `welcomeBack` | none | a save from before phase 5 with a finished cottage was moved in (section 7); a new game starts with it marked as seen | Tansy |
| `arrival` | 1 | from first launch | Tansy, Mavis |
| `firstTopPiece` | 3 | a top piece has been made | Tansy, Otto |
| `bakerArrives` | 4 | 1 cottage is finished | Ada, Tansy |
| `secondCottageStarted` | 5 | exactly 1 cottage is finished and another has all its parts (so it can never play in a town with 2) | Otto, Tansy |
| `shopkeeperArrives` | 6 | 2 cottages are finished | Len, Tansy |
| `firstLoaf` | 7 | a Loaf has been made | Ada |
| `ovenPlaced` | 7 | line 3 is true | Ada |
| `gardenerArrives` | 8 | line 4 is true | Bryn, Tansy |
| `firstParkBed` | 9 | line 5 is true | Bryn |
| `warehouseStarted` | 10 | the Warehouse has all its parts and is not finished | Len, Otto |
| `townHallStarted` | 11 | the Town Hall has all its parts and is not finished | Otto, Tansy |
| `onlyTheBell` | 13, the short note | the town is at level 3, lines 1 to 6 are true and the Town Hall is not finished | Tansy |
| `bell` | 12 | the Town Hall is finished | Otto, Mavis |
| `posterTrue` | 13, the ending | all eight lines are true and the town is at level 3 | Otto, Mavis, Tansy |

- Beat 2 (the first merge) is not a scene: Tansy says it as part of the tutorial (section 5.4).
- The Warehouse has no scene when it finishes; line 6 gets its tick and the usual banner shows.
- `onlyTheBell` waits for lines 1 to 6 because its approved line is "Nearly there. Only the bell now."
- The bell: its first note sounds while Otto's pencil is over the last line, and the scene shows "The bell rings." as a caption that VoiceOver reads, so the moment works with the sound off. If the Town Hall finishes last, `bell` and `posterTrue` play one after the other.
- The ending: Mavis hands Tansy a folded second poster with one line circled in pencil, the footbridge. Only that line shows. It is the hook for chapter 2.

Text still to write, in the 5B plan's content task: the closing scene's lines (the cast file describes the moment but has no lines for it), the welcome back scene, Tansy's tutorial lines apart from beat 2, and a small set of filler order lines for each villager. New lines get the same web and store check as the approved ones (cast file, section 8) before they go in, and nothing is called original.

### 5.4 Tutorial

- Tansy guides the first session in short lines beside her portrait, with a pointing hand (it holds still with Reduce Motion), replacing the hint text. The steps: tap the Tool shed; drag two Twigs together ("Two alike make one better."); hand Mavis her Plank; make a first town piece; send it to the town; put the cottage blueprint down; put the pieces in until the cottage finishes. It ends there, when Ada arrives.
- Each step ends when the player does the thing, not on a timer, and a step already done is passed over. Other taps still work (Tansy never locks the board). Any top piece ends the "first town piece" step, whichever generator it came from. If Mavis's Plank was merged away, the hand points back to the Tool shed until there is one.
- While the tutorial runs, the Goal card shows the poster's first line and the tutorial's current step, so the card and Tansy never ask for different things.
- It runs once and is kept in the save. Start over in Settings begins a new game, so the tutorial and the chapter play again.
- A save from before phase 5 with a finished cottage skips the tutorial and the chapter beats it has already passed, and shows one short "welcome back" scene instead.

## 6. Rules, part 5C: the discover board and the new look

### 6.1 Overgrown cells

- A new game's board starts with 18 overgrown cells around the edges (section 3). Each shows a piece faintly under leaves. An overgrown cell cannot be picked, moved, merged into or used by a generator drop.
- A merge in any of the 8 cells around an overgrown cell clears it with a small leaf burst, and its piece becomes a normal piece.
- Existing saves keep their boards; only new games get overgrown cells.

### 6.2 The new look

- Pieces, generators, buildings, the board scenes, coins and energy are redrawn in the style Flynn picks from the preview page (section 9), keeping the same names in `ArtNames.swift` so the code barely changes. A new app icon in that style (still the valley, Flynn's icon 1) is shown to him before it replaces the current one.
- The top bar (coins, energy, town level, Shop, Settings), the Board and Town tabs, the Shop sheet, banners and the notes card are restyled to match. Fonts stay Grandstander and Mali unless the preview changes them.

## 7. Saves

- Version 7 (5B) adds: the open orders (wanted piece, reward, which villager, story or filler), the next order number, which story orders were delivered, the scenes seen and the tutorial step. Villagers and scenes are saved by the ids in section 5.3, which never change once a tester build has them. The poster's lines and who is in town are worked out, not saved.
- A version 6 or older save with a finished cottage reads with the tutorial done, every scene whose condition already holds marked as seen, and the welcome back scene due. Two exceptions: the closing scene is never marked as seen, so a town that has already done everything still gets its ending after the welcome back; and no story order counts as delivered, so the villagers introduce themselves through their first orders. A fresh set of orders is made at the first catch-up.
- A version 6 or older save with no finished cottage starts the story and the tutorial from the beginning, and passes over the tutorial steps it has already done.
- Version 8 (5C) adds overgrown cells on the board. A version 7 or older save reads with none.
- Flynn's save backup (`build/saves/flynn-iphone17-save-2026-12-12.json`) must still load, as every phase checks.

## 8. Code layout

- Core (`Packages/MergevaleCore`):
  - `Orders.swift`: an order, the rules for making filler orders, matching against the board and delivering.
  - `Poster.swift`: the eight lines, whether each is true for a town, and what the Goal card says next.
  - `Story.swift`: the villagers, their story orders and chains, and the scenes as data (id and condition), and which scene is due for a game state.
  - Board cells gain the overgrown kind; the spawn, move, merge and swap rules skip it, and a merge clears its neighbors.
  - `GameState` gains the orders, story state and tutorial step. `MilestoneNews` stays as it is: due scenes are read from the state, not carried as news.
- App:
  - `Feel/`: the motion helpers, `Haptics.swift`, `SoundPlayer.swift` (behind a protocol so tests use a fake) and `SettingsSheet.swift`.
  - `OrderRow.swift`, `GoalCard.swift` and `OrderCard.swift` replace `BoardHintPanel.swift`; the Goal card keeps its send row. `PosterSheet.swift` shows the whole poster.
  - `SceneView.swift` plays a scene; the lines live in a data file, by scene id, that the writers can edit.
  - `TutorialGuide.swift` shows Tansy's lines and the pointing hand.
- Art: images in `App/Resources/Assets.xcassets/Art/` under the same names; prompts, picks and notes in `Art/ai/`.
- Sound: `App/Resources/Sounds/` with the license files.

## 9. Art and sound pipeline

### 9.1 Style preview first

Picked 2026-12-13: style B, gouache (hand painted, picture book, soft flat shapes, fine brush and paper texture, slate blue stone), from the round 2b preview. Before that: one HTML page with phone mockups (Flynn's rule) showing 2 or 3 styles. Each style shows the same few pieces, one generator, a cottage, a board scene and one character portrait, inside the real board layout. All stay in the Soft family (no outlines, soft shading) unless Flynn picks otherwise. Gemini drafts the options quickly; ChatGPT makes the final candidates. A style passes only if its pieces work as transparent cutouts at real cell size on the phone (about 48 points wide), with chains told apart by shape and color at a glance. After the first draft, the stock patterns it used are listed and dropped next round (Flynn's "a little less generic").

### 9.2 Making the art

- Characters get a character sheet each (front view, three expressions: calm, happy, surprised or worried) so they stay the same across scenes.
- 5B needs: the six villagers' portraits (steps ART-01 and ART-01b), then, to match them, two scene backgrounds (the crossroads meadow for most scenes, the Town Hall steps for the bell and the ending), the poster's paper and the folded second poster (step ART-01c). No words are drawn into any picture.
- The bell sound comes from the Kenney Impact Sounds pack the game already uses (its `impactBell_heavy` files, CC0; chosen by name, not yet heard). If none sounds right, it joins the ElevenLabs batch with the music (decision 5).
- Each image is checked against the request before it is shown, and against the copyright line: nothing that looks like a reference game's characters, items, logos or art.
- Images keep their AI provenance data where the pipeline allows; nothing is done to remove it on purpose. The game and its listing never call the art hand drawn.

### 9.3 What the terms allow (checked 2026-12-13, official pages)

- ChatGPT images (OpenAI Terms of Use, effective 2026-01-01): the user owns the output, including the right to sell it; no infringing, no real person's likeness without consent, no claim that it was made by a person; OpenAI gives no infringement protection on a personal plan. Owner is the account holder (decision 2). Not confirmed: no official page covers images made through Codex specifically (the clearance is an inference from the general terms), and whether the terms' no-assignment clause blocks moving earlier art to the LLC.
- Gemini through Antigravity: Google does not claim ownership, but no official page grants commercial use in so many words. Antigravity's terms allow calling it from another tool in headless mode, but whether driving it only to make images counts is a gray area. That is why Gemini makes drafts only.
- ElevenLabs (Terms of Service and Music Terms, 2026-10-09): commercial use needs a paid plan; free plan output is non-commercial and needs credit; music is allowed in a game only while it is an Indie Game (both revenue tests in decision 5); effects may not be given out as separate sound files (shipping them inside the app is how games use them, but no page says so outright).
- Kenney packs: CC0, commercial use allowed, no credit needed; do not use the Kenney logo or suggest Kenney endorses the game.

## 10. Tests

- Core: order making (only chains on the board, only a villager's own chains, tier limits by level, no duplicate cards or villagers), matching and delivering (first cell in reading order, rewards), each poster line true and not true, the Goal card's line and text for each town state, each scene's condition (also after the app was closed, and in every order the game allows), the closing scene with each line and the level coming last, the tutorial steps, overgrown cells (spawn skips them, they cannot move, a neighboring merge clears them), reading version 6 and 7 saves and the impossible shapes, Flynn's save backup.
- App: the order row and Hand over, the Goal card's send row for a picked top piece, the poster sheet, scene playback order (level card, scenes, notes card, banners) and waiting while a sheet is open, settings switches, the sound player with a fake, Reduce Motion versions of each moment.
- Simulator checks on the spare iPhone 17e at three text sizes, with Reduce Motion on and off, VoiceOver through a scene, an order and the poster.

## 11. Done when

- 5A: every moment in section 4.1 plays (and its Reduce Motion version), sounds play and respect the silent switch and Settings, a tester build is on TestFlight at Flynn's yes.
- 5B: a fresh install plays from the arrival scene through Tansy's tutorial and chapter 1 to the closing scene, with the poster and the orders as the guide and no hint panel; an old save moves in cleanly; a tester build at Flynn's yes.
- 5C: a fresh board starts overgrown and clears by merging; every piece, generator, building and scene uses the new art; a tester build at Flynn's yes.
- Each part: core and app suites pass, the core tests pass on GitHub Actions, a final whole branch review, and the App Store compliance scan shows 0 critical.

## 12. Decided for later, not designed here

- Building levels (phase 6). Flynn's recording shows the reference game charging coins plus counted building materials, each the top of its own short merge chain (see the research notes). A Mergevale version could charge coins plus town pieces Mergevale already has, keeping one economy; to design in phase 6.
- Villagers working while away, a "while you were away" summary, producers that make coins and pieces (phase 6).
- A Story list to replay scenes, chapter 2 and the next valley. Hooks already in the cast file (section 7): the footbridge on the second poster, the innkeeper's well-worn poster, and a household child whose orders an adult handles (the child never gets orders or chat).
- Events, collections, a season pass and other live ops (after the store).
- Rewarded ads, Gems and buying energy (phase 8 or later).
- A reward tray beside the cards, so the daily gift and basket drops wait when the board is full (the research notes suggest it; it would also fix the 3B leftover where a full board blocks the Town Hall gift).

## 13. From the Travel Town research: taken and not taken

Flynn's recording (`docs/research/travel-town-notes.md`, section 5) suggested more than phase 5 takes. Taken:

- The Goal card names where a needed piece comes from (the reference never does, which matches Flynn's own confusion about upgrade items).
- Order cards that light up when the piece is on the board, a clear button to hand over, no order timers, and a quick first order.
- Covered cells that clear by merging next to them, with the rule shown (the reference's main board sand never cleared in the whole session).
- Short, quick to dismiss reveal moments; a coin count that rolls up; a generator that squashes when tapped.

Not taken in phase 5, and why:

- About 5 orders in a scrolling strip: Mergevale uses a Goal card plus 2 order cards, which fit the phone's width without scrolling.
- Orders that pay building materials, separate material chains, and steps inside a building level: Mergevale keeps one economy (town pieces and coins); revisit with building levels in phase 6.
- A reward tray and a town piece stash screen: left for later (section 12).
- Praise words on merges, random multi-piece drops and bonus copies in bubbles: not needed for the feel, and the bubbles lean on ads or Gems.
- Energy above the cap from rewards, side event boards, a season pass, card albums, friend invites and a gem shop: phase 8 or live ops at the earliest; card albums with random packs stay out of v1 (no paid random crates).

