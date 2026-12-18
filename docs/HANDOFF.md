# Mergevale handoff

> To orchestrate the build (run the autopilot, relay reports), start with `docs/handoff-orchestrator-2026-12-14.md`.
> Since 2026-12-13 the work runs one step per Claude Code session: start with `CLAUDE.md` and `docs/sessions/README.md`, not this file. This handoff is background for spec, plan and phase-end steps.

Written 2026-12-13, at the end of the Claude Code session that built phases 2A to 4B. A new session (any model) should read this whole file before doing anything; it is meant to stand alone. A copy is in `~/Desktop/Handoff/mergevale-handoff-2026-12-13.md`.

## 0. First steps for the new session (in this order)

1. Read this file. Your global rules are in `~/.claude/CLAUDE.md` (Claude Code loads them). Project memory for this repo is in `~/.claude/projects/-Users-flynnkavanaugh-Documents-GitHub-mergevale/memory/` (`MEMORY.md` is the index).
2. Read the brain notes: `~/Library/Mobile Documents/com~apple~CloudDocs/Claude-Obsidian-Brain/00-Home.md`, then `70-Projects/Business-and-Life/Mergevale.md`, `10-Profile/Flynn Profile.md` and `10-Profile/Corrections Log.md`.
3. Check the repo: `cd ~/Documents/GitHub/mergevale && git status && git branch -vv && git log --oneline -5 && gh pr list`. Expected: branch `main`, clean, up to date with `origin/main`, with PR #4 (phase 4B and this handoff) merged. Local branches left: `main` and `phase-4b`. If it differs, report the mismatch to Flynn.
4. Read section 13: Flynn answered every open decision on 2026-12-13. What is left are later approvals (story cast, art style, ElevenLabs batches); ask each when you reach it. Push, merge, publish and upload still need his yes each time.
5. Study Flynn's Travel Town video (section 11, it has arrived) before writing the phase 5 spec.
6. Start phase 5 with the workflow in section 15: brainstorm, then the spec for Flynn's review, then the plan, then the build.

## 1. What Mergevale is

A free iPhone merge game by Dune Water Studio LLC (owner Flynn Kavanaugh). The player taps generators for pieces and merges two of a kind into the next tier. The top tier of each chain leaves the board and is placed in a town, which is built only from merged pieces. The town feeds the board back (producers, baskets, coins). Energy and timers set session length; a store will sell skips later.

Flynn's new direction (2026-12-13, section 7): more polish, a storyline with characters, and an idle layer, with Mergevale's own features. It must not be a copy of any game.

## 2. Places, accounts and identifiers (no secrets here)

- Repo: `~/Documents/GitHub/mergevale`, GitHub `Fkavo6/mergevale`, default branch `main`.
- Studio site repo: `~/Documents/GitHub/dunewaterstudio-site` (GitHub `Fkavo6/dunewaterstudio-site`), plain files on Cloudflare Pages. Every push to its `main` is a live deploy.
- Check any live page by its own title, not the status code: every path on the site answers 200 with the home page.
- Live pages: https://www.dunewaterstudio.com/mergevale/ (support page; the game clock reads the Date header of this URL) and https://www.dunewaterstudio.com/mergevale/privacy/ (privacy policy, effective 2026-12-13).
- Apple: team `7HGA3RHYGL` (Dune Water Studio LLC), bundle ID `com.dunewaterstudio.mergevale`, App Store Connect app Apple ID `6846626723`, SKU `mergevale`, primary language English (U.S.).
- Public contact email for the app: contact@dunewaterstudio.com (TestFlight feedback, beta review contact, privacy page, support).
- Git email: global and repo-local are both the GitHub noreply address `326753383+Fkavo6@users.noreply.github.com` (GitHub refuses pushes that show his private email).
- Claude Doc "Mergevale game plan" on claude.ai holds the original plan with sources (phases 1 to 8).
- ai-bridge (image generation through Flynn's own ChatGPT and Gemini plans): `~/repositories/ai-bridge`, see section 9.

## 3. Current state (2026-12-18)

- Phase 5B (orders, story scenes, chapter 1, tutorial): built on `phase-5b`, cut from `main`. Villagers with order cards and Tansy's poster as the Goal card replace the hint panel; 15 story scenes from the arrival to the closing scene; a tutorial led by Tansy; save version 7. The story art is AI drafts that stay out of git, so a clone shows simple stand-ins until Flynn approves the art. Step 5B-RL pushes it and merges it into `main` once CI passes; step 5B-TF uploads 0.6.0 (1). Tests: core 330, app 552.
- Phase 5A (feel and sound): merged into `main` through PR #5 on 2026-12-18 (merge `d034fd5`). Motion for every moment in spec section 4.1 with its Reduce Motion version, haptics, Kenney sound effects, the Settings sheet behind the gear (Start over moved into it), the Town tab badge, the level card and the idle nudge. No music loop yet (the ElevenLabs batch needs Flynn's yes), so the Music switch is hidden.
- Merged into `main`: phases 1, 2A, 2B (PR #1), 3A, 3B (PR #2), 4A energy (PR #3, merge `3354c53`).
- Phase 4B (game clock and notes) and this handoff: merged into `main` through PR #4 https://github.com/Fkavo6/mergevale/pull/4 on 2026-12-13 with Flynn's yes. Branches `phase-4b` (local and GitHub) and `phase-4a` (GitHub) are merged and still exist; deleting them needs his yes.
- Tests: core 330 and app 552 on `phase-5b`, all passing on the Mac (core 282 and app 469 on `main`). GitHub Actions runs the core tests (`core-tests`); it has not run on `phase-5b` yet (5B-RL pushes it).
- TestFlight: 0.3.0 (1), 0.4.0 (1) and 0.5.0 (1) are uploaded (0.5.0 on 2026-12-18 from commit `38abffb`). Whether 0.4.0 and 0.5.0 finished processing was not checked. No tester group exists. Flynn approved adding himself as an internal tester, but App Store Connect was signed out in Chrome, so he does it himself or signs in and asks. Testers stay internal only for now.
- The old local branches (`phase-2a-town`, `phase-2b`, `phase-3`, `phase-3a`, `phase-3b`, `phase-4`, `phase-4a`, `art-pass-1`) were deleted on 2026-12-13 with Flynn's yes, after `git branch --merged origin/main` and `git cherry` showed every one had 0 commits missing from `main`.
- Version in `project.yml` on `phase-5b`: `MARKETING_VERSION` 0.6.0, `CURRENT_PROJECT_VERSION` 1 (a new version, so build 1 is allowed). Not archived or uploaded.

## 4. What the game does today (through phase 4B)

- Board 7 by 9. Generators: Tool shed (Lumber), Quarry cart (Stone), Clay pit (Roofing), Flour sack (Bakery, arrives when the first cottage is finished), Flower basket (Garden, arrives at town level 2). Drops are tier 1 (weight 85) or tier 2 (15). Merge 2 into 1; tiers 1 to 5 stay on the board; tier 6 is a town piece.
- Chains: Lumber (Twig to Timber wall), Stone (Pebble to Stone foundation), Roofing (Clay to Roof), Bakery (Wheat to Bakery oven, a producer), Garden (Bud to Park bed, decor).
- Send to town: a tier 6 piece goes to storage (6 slots, 16 with the Warehouse; one slot per kind with a count).
- Blueprints, one waiting for parts at a time: Cottage (2 by 2: 2 Timber walls, 1 Stone foundation, 1 Roof); Warehouse (4 walls, 2 foundations, 1 roof; free at level 2 or 120 coins); Town Hall (4 walls, 3 foundations, 2 roofs, 1 Park bed; free at level 3, or 300 coins from level 2).
- Builder timers: cottage 15 min (the first is instant), Warehouse 1 h, Town Hall 4 h. One builder; the Town Hall adds a second and a daily gift (25 coins and a bread basket).
- Earning: a finished cottage that touches a road earns 10 coins an hour into a bubble, up to 30. A "No road" badge shows otherwise. Roads cost 5 coins in the Shop.
- Bakery oven: bakes a bread basket every 4 hours while on a road, up to 2. A basket on the board drops 4 tier 2 pieces of the chain the blueprint needs next.
- Shop: tier 3 (15 coins) and tier 4 (30 coins) pieces for Lumber, Stone and Roofing; each buy raises that price by half, rounded to 5; prices reset each calendar day.
- Town levels: points are residents (2 per finished cottage) plus Charm (5 per Park bed). Level 2 at 6 points, level 3 at 16. A new level refills energy.
- Energy: off until the first cottage finishes, then 100 max, 1 back every 2 minutes, 1 per generator tap. Baskets, merges and the town use none.
- Game clock: all timers run on game time read from the site's Date header over HTTPS; between readings it counts with the phone's time since restart. After a phone restart it holds until a web reading, or until 3 quick failures show the phone is offline (then it uses the phone's clock: the known gap). While holding, taps that use time wait with "Checking the time. Try again in a moment." Game time never goes backwards.
- Notes: a card asks once; with Yes and the system's Allow, leaving the app schedules "Energy is full." and building finished notes; opening the app clears them.
- Look: Soft style (no outlines, soft shading, frosted board), tier number on each piece, fonts Grandstander (titles) and Mali (text). The board background follows the next part the blueprint needs: lumberyard (walls), quarry (foundation or roof), meadow (Park bed).
- Since 5A and 5B: haptics, sounds, motion, Settings, orders, the poster, chapter 1 and the tutorial (README has the player's view). What it still lacks: an overgrown board at the start and the new painted look (5C), a music loop.

## 5. Code map and commands

- `Packages/MergevaleCore/`: pure Swift game rules (board, catalog, town, builds, energy, shop, levels, save format `GameState.currentVersion` 6 with upgrade code for older saves). Also tested on Linux CI.
- `App/Model/`: `GameModel` (the app's state and actions), `GameClock`, `WebTimeReader`, `BootClock`, `Notifications`, text helpers. `App/Views/`: SwiftUI screens (board, town, shop sheet, banners, notes card).
- `AppTests/` (target `MergevaleTests`): app unit tests.
- Art: SVG drawings in `Art/`, rendered by `tools/art/export.mjs` (needs Node and Google Chrome) into `App/Resources/Assets.xcassets/Art/`. Style previews in `docs/design/*.html`.
- Docs: `README.md`, specs in `docs/superpowers/specs/` (the game plan spec is `2026-12-10-mergevale-design.md`), plans with a Status section each in `docs/superpowers/plans/`, release steps and run log in `docs/RELEASING.md`.
- XcodeGen: `project.yml` is the source. Never commit `Mergevale.xcodeproj`, `App/Info.plist` or `build/`. Stage files by explicit path.
- Core tests: `cd Packages/MergevaleCore && swift test`
- App tests: `xcodegen generate -q && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=461422F8-FC96-45C1-B551-232ADC249BE9' test`
- Simulators: `461422F8-FC96-45C1-B551-232ADC249BE9` for unit tests; `E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED` (spare iPhone 17e) for UI checks; `60D753E3...` (iPhone 17) holds Flynn's own save: never install on it, erase it or touch it. A backup of his save (phase 2B era) is `build/saves/flynn-iphone17-save-2026-12-12.json` in the repo's ignored `build/` folder; each phase checks that it still loads with the new core.
- UI checks were done with a throwaway UI test target that is never committed. A copy of that harness is in `~/Desktop/Handoff/mergevale-ui-harness/` (its scripts still point at the old session's temp folder; fix the paths before use). `ui_target_on_4b.py` adds the target to `project.yml`; undo with `git checkout -- project.yml && rm -r AppUITests && rm -f AppTests/LiveTimeTemp.swift && xcodegen generate -q`.
- Release: follow `docs/RELEASING.md` (archive, export with `-allowProvisioningUpdates`, upload). Every upload and every tester change needs Flynn's yes.

## 6. Decisions made so far (summary; details in each phase's spec)

- 2026-12-10: a town (not a farm), merge 2 into 1, TileStride's iOS setup (SwiftUI, iOS 17+, iPhone portrait, XcodeGen, pure Swift core), name Mergevale (trademark not checked; Merge Valley exists, with a UK filing; mergevale.com not bought). No Android, iPad, accounts, multiplayer or paid random crates in v1 (accounts: superseded on 2026-12-13 by the later server and accounts phase, section 7 item 7). Not wanted: slide-out puzzle games.
- 2026-12-11: cartoon pieces that look like what they are; board background is a scene that follows the blueprint; free fonts only (not Helvetica, Arial, Inter, Roboto or Times New Roman); style choices shown first as one HTML preview page with phone mockups.
- 2026-12-12: Flynn's standing rule: "from now on just go with the recommended decisions, continue the build and only stop for large decisions." Rising shop prices; blueprints earned or bought; phase 3 design (timers, Garden, levels, Town Hall).
- 2026-12-13: internal TestFlight only; pages on dunewaterstudio.com (not GitHub Pages); contact email above; phase 4 design (energy, game clock, notes).

## 7. Flynn's answers on 2026-12-13 (the new direction)

His words in quotes, then what they mean for the build:

1. Roadmap "1a": phase 5 is polish plus story foundations, phase 6 the idle layer, then the store and Gems (the old phase 5), live ops, soft launch, launch. The art upgrade runs alongside. A later answer ("1b", same day) put the server and accounts phase before the store, so the order is in section 8.
2. Art: "use the ai-bridge routing skill" (section 9).
3. Story: "a combination of a&b if possible": the "coming home" story combined with the "travelling builders" story (section 10).
4. Story telling: "a but make the stills slightly move so it is like a combo of a&b": short scenes with character portraits at milestones, plus villager orders, where the stills move slightly (gentle pan, parallax, breathing) so they feel close to cutscenes.
5. Idle: "5a but with a cap and not too much progress, the buildings also generate coins ect.": villagers work generators while the player is away, building levels, and a summary on return; earnings while away are capped and small next to active play; buildings keep producing coins and other things.
6. Sound: "a&b no liscensed track": free sound libraries anyone may use (for example Kenney, CC0) plus sounds and music generated with ElevenLabs. No licensed music track.
7. Clock: "b": a game server with accounts later. Phase 5 does not change the clock; the known gap stays until that server phase. (Option a, freezing time after a restart with no internet, was not chosen.)
8. "ignore the mafia the story you provided i think will be enough": drop The Grand Mafia as a reference.

About his Travel Town video he said: "i am not sure how to get the items to upgrade the buildings. but there are a lot of features and events across the game." Read that as a warning that the video may not show how building upgrades are earned; report what it does and does not show (section 11).

## 8. Roadmap and phase scopes (drafts for the specs)

Phase 5, polish and story foundations (spec to write, Flynn reviews it):

- Feel: merge pop and sparkle, pieces arcing out of generators, coins flying to the counter, a level up moment, haptics (`sensoryFeedback`), sounds and music (section 9), all respecting Reduce Motion.
- Villager orders: a row of order cards above the board; each villager asks for specific pieces; delivering pays coins and story progress. Orders become the main "what next" and replace the big hint panel.
- Characters and chapter 1: the first villagers and the travelling builders (section 10), introduced in short portrait scenes with slight motion at milestones; chapter 1 is the home valley up to town level 2 or 3.
- First run tutorial led by a character instead of the hint text.
- A board that starts with things to discover (for example locked or sleeping pieces that open when you merge next to them). Recommended default; confirm in the spec.
- Screens: top bar, menus and Shop redone in one style with the new art.
- Art upgrade through ai-bridge, starting with a style preview page for Flynn.

Phase 6, idle layer: villagers who live in finished buildings work a generator slowly while the player is away, into a crate with a cap; building levels (a level 2 cottage earns more and holds more); more producers that generate coins and pieces; a "while you were away" summary on return. Keep the totals modest and capped (Flynn: "not too much progress"). Later chapters open new areas with new chains (the travelling builders' next valleys).

Phase 7: a server and accounts (Flynn, 2026-12-13: before the store). The server keeps the save and runs the timers, which closes the clock gap and blocks save editing, and brings cloud saves. Needs Sign in with Apple, account deletion inside the app, a privacy policy rewrite, hosting, and a plan for moving existing local saves into an account.

Phase 8: the store and Gems (needs Apple's Paid Apps Agreement, banking and tax first; update the privacy policy before any version with purchases).

Then live ops and events, soft launch, launch.

## 9. Art and sound pipeline

- The ai-bridge routing skill lives at `~/.claude/plugins/synced/12f5b384-5573-4604-8a59-f1b892ba6fc3_616a512c-4cd4-4998-b191-b9938bff5db6/ai-bridge-routing~g3/skills/ai-bridge-routing/SKILL.md` (the `~g3` copy is current; the other two copies are stale). Read it before any art job. In short: `generate_image` with `engine: "openai"` for game art, illustrations and anything with text; `engine: "gemini"` for fast drafts and variations; both when showing options. Output lands in `~/repositories/ai-bridge/output/jobs/<job id>/`. Keep the default light models; never put secrets in prompts.
- The ai-bridge server is connected in Claude Desktop and, since 2026-12-13 with Flynn's yes, in Claude Code at user scope (`claude mcp add --scope user ai-bridge -- /opt/homebrew/opt/node@22/bin/node /Users/flynnkavanaugh/repositories/ai-bridge/server.mjs`; `claude mcp list` showed it Connected). Its tools are named `...ai-bridge__*`; if they are missing, run `claude mcp list` and tell Flynn.
- Art plan: a style preview page first (his rule: one HTML page with phone mockups), keeping the Soft style family and the Grandstander and Mali fonts unless he picks otherwise. Characters need a consistent look across expressions (a character sheet per villager). Pieces, generators, buildings and scenes can be redrawn the same way. Check each generated image against the request before showing it, and keep prompts and picks in the repo so the style can be repeated. Whether ChatGPT and Gemini image outputs may be used in a sold game was not checked: check each plan's terms before shipping.
- Sound: Kenney CC0 packs (check the license file in each pack) for UI and merge sounds; ElevenLabs (`creative_*` tools) for custom effects and music. ElevenLabs spends credits: check the balance with `account_get_usage` first, get Flynn's yes for each batch, never repeat a generation to retry. No licensed music track.
- Copyright line: genre mechanics shared by many games (orders from characters, earnings while away, chapters, upgrades, events) are fine with Mergevale's own characters, art, items and chains. Never copy a reference game's look, characters, items, names or premise.

## 10. Story draft (combination of a and b; needs Flynn's approval before it goes in)

You come home to the valley you grew up in, Mergevale, and find it nearly empty: the old mill stopped years ago and people drifted away. A small band of travelling builders arrives and decides to stay a while to help. Each building you raise brings someone back, and each returning villager has wants (orders) and a little story. Town levels are chapters. Running through it is a gentle mystery: why the mill stopped, told through old letters, the mill itself and what the villagers remember. When the home valley is restored, the builders move on to the neighbouring valleys and you go with them; each new valley is a new area with its own people, problem and chains, while the mill mystery continues.

Why there is no grandmother: Merge Mansion's App Store listing (checked 2026-12-13) is about restoring a mansion and uncovering "the secrets Grandma is hiding", so Flynn chose ("2a") to drop the grandmother. Homecoming plus a mystery is common in merge games (Frozen Manor's listing: a woman returns to her childhood town and a grandfather's manor with a hidden fire). So Mergevale's distinct parts must be the travelling builders, building a whole town from merged pieces, the valley's areas and its cast. Avoid inherited house and family secret framing.

The next session drafts the cast (the builders, the first 4 to 6 villagers, names, looks, voices in text) and chapter 1 beat by beat, and shows it to Flynn before any art or code. Tone: cozy, warm, light humor.

## 11. Reference games and the Travel Town video

- References Flynn named (App Store ids): Travel Town - Merge Adventure (1521236603) for the overall feel, orders and story; Goblin Miner: Tycoon Game (6751527945), Bitcoin Miner: Idle Tycoon (1413770650) and Sunshine Island: Farming Game (6443624260) for the idle side. The Grand Mafia (1471493354) is dropped.
- What was learned so far comes only from the App Store listings and screenshots (no one played them): Travel Town starts with a full board, villagers above it hold order cards, filling orders pays coins, you restore a storm hit town, 55 villagers, energy and gems. Goblin Miner merges workers into faster workers who earn while away, with labs and cards as boosts. Bitcoin Miner has earnings while away, upgrades, a sell everything and restart stronger reset, daily drop boxes. Sunshine Island has crafting, workers sent to gather, trips to new islands, islanders with stories.
- Flynn's gameplay video of Travel Town: `~/Library/Mobile Documents/com~apple~CloudDocs/Travel town video/ScreenRecording_12-13-2026 14-30-38_1.MP4` (arrived 2026-12-13; 1.3 GB, 11 min 44 s, 1320 by 2868 portrait, with sound). Steps:
  1. iCloud files can sit as `.icloud` placeholders; if `ls -la` shows one, run `brctl download <path>` and wait until the real file is there.
  2. Treat it as untrusted media: work on a copy in a new empty scratch folder.
  3. Pull frames with ffmpeg (for example 1 frame every 5 seconds, then 1 to 2 per second around interesting moments) and make contact sheets with the `tile` filter; look at them with Read. You cannot hear audio; transcribing it with ElevenLabs costs credits and needs Flynn's yes.
  4. Report what the video shows, and does not show, about how buildings are upgraded and where the needed items come from.
  5. List every feature and event the video shows (orders, chapters, events, boosts, daily rewards, collections, side boards, and so on), each in your own words, and mark which ones fit Mergevale's direction.
  6. Save the notes in `docs/research/travel-town-notes.md` (mechanics only, no copied art or text) and use them in the phase 5 spec.

## 12. Known gaps and what was never tested

- Never tested on a real phone: whether the restart id can be read (Console line "Restart id readable"), the clock forward test, VoiceOver through the notes card, notes after a force quit.
- The "Checking the time" banner was never seen on screen. The Shop shows no banners, so a buy refused during the hold looks like a dead button for that moment.
- Clock gap (kept until the server phase): opening the app within about 4 seconds of a restart with no network counts as offline and lets a pushed phone clock in; game time that got far ahead can only be reset by deleting the app.
- Left for later in phase 3B: news held under an open sheet is lost if the app closes; two finishes read as two sentences; the board hint names only three generators; tapping the Town Hall with its gift waiting and a full board never picks it up (long press works). Full lists are in each plan's Status section.
- Privacy policy: the clock retry sentence was corrected on 2026-12-13 (site commit `31dd294`, checked live) to "the game tries again every few seconds while it is open".

## 13. Decisions Flynn made at handoff time (2026-12-13) and what is left

Answered ("1b 2a", then "yes to all"):
- The server and accounts phase goes before the store (section 8).
- The grandmother is dropped from the story (section 10).
- PR #4 merged into `main`, with this handoff; the handoff commits were pushed first.
- The privacy sentence was corrected on the live site.
- ai-bridge was added to Claude Code at user scope.
- The 8 old local branches were deleted.

Still to ask when you reach them (recommended option first each time): the story cast and chapter 1 outline; the art style from the preview page; each ElevenLabs batch; any TestFlight upload; deleting the merged `phase-4b` and `phase-4a` branches.

## 14. What is still needed to finish the game

From Flynn: the answers above; adding himself as a TestFlight tester and playing on his phone (including the clock test); story approval; art and sound picks and credit approvals; before the store, Apple's Paid Apps Agreement, banking and tax forms; a trademark check on "Mergevale" and maybe the domain; App Store listing material (screenshots, description, keywords, age rating answers, App Privacy answers, which stay "Data Not Collected" for now); Apple's beta review before any external testers.

From the build: phases 5 to 7 and the later phases in section 8, each with its spec, plan, tests, reviews, simulator checks and a TestFlight build at Flynn's yes.

## 15. How to work with Flynn on this project

- Workflow per phase: brainstorming, then a spec in `docs/superpowers/specs/YYYY-MM-DD-name-design.md` for his review, then a plan in `docs/superpowers/plans/`, then subagent driven building (cheaper models for clear tasks, a test first for each task, commit per task, review each builder's work against the plan), a final whole-branch review, simulator checks at three text sizes on the spare simulator, then a plain phase report: what changed, how it was checked with test counts, what was not tested, what is next, and 2 to 4 options with the recommended one first. Branch per phase.
- When Flynn has to act himself: one step per turn, with where it runs, the exact command, the expected output, and "reply with the output".
- Git: commits end with
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` and a `Claude-Session:` line when the harness gives one; PR bodies list what changed, what was tested and what was not, and end with the attribution line the harness gives. PRs are merged with a merge commit (`gh pr merge N --merge`), never rebased.
- Go with the recommended option and keep building; stop only for large decisions, keys, approvals and device checks. When asking, give numbered questions with the recommended option first; he answers like "1a 2b".
- Never push, merge, publish to the site, upload a build, add testers or delete anything without his yes for that action. Ask before each commit he has not asked for (docs and phase commits on the phase branch have been fine under his build approvals).
- Plain language, lead with the answer, define terms, no em dashes or en dashes in docs, code comments or messages. Corrections as old -> new.
- Say what was verified and what was not. Do the best testing available (simulator, tests) before handing back.
- Brain updates are done by a Haiku subagent at the end of meaningful sessions (project note and the week's session log in `80-Sessions/Claude-Code/`); review its diff.
- Design taste: "a little less generic", free fonts only; after a first draft, list the stock patterns used and drop them next round.
