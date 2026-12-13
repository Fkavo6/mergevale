# Mergevale phase 4 design: energy and the game clock

Date: 2026-12-13. Status: decided. Flynn asked to start planning Phase 4 and, as his standing rule, to go with the recommended option and stop only for large decisions. Every choice below is the recommended one; Flynn approved the design, including the six large decisions in section 2, on 2026-12-13. Builds on the main spec (`2026-12-10-mergevale-design.md`) and phase 3 (`2026-12-12-phase-3-builds-and-levels-design.md`). Branch `phase-4`, on `main` after PR #2 (3A and 3B) was merged; 4A is built on `phase-4a`.

## 1. Goal

The game plan's Phase 4 is "energy, generator cooldowns, producer and build timers on server time", and its timer table says: energy is used 1 per generator tap and refills 1 every 2 minutes up to 100; a generator rests 1 hour after 20 taps; every timer runs on server time, "so changing the phone clock does nothing". It also lists opt-in notifications for full energy and finished builds.

Phase 4 adds:

- energy, the main gate on a session;
- a game clock that the phone's clock setting cannot push forward, used by every timer (builds, cottage coins, the oven, the shop's day, the daily gift, energy);
- opt-in notifications when energy is full or a build finishes.

The generator cooldown is left out (decision 3).

## 2. Large decisions taken with the recommended option (approved 2026-12-13)

1. Two parts, each with its own plan, branch and review:
   - 4A, energy. It runs on the phone's clock, as every timer does today. It has no network and needs no new art beyond an energy symbol.
   - 4B, the game clock and notifications. It swaps the phone's clock for the game clock under every timer at once.
   Why: energy changes how a session feels and can be tested on its own; the clock is plumbing that touches every timer and adds the app's first network request. One tester build after 4B.
2. Energy uses the game plan's numbers: up to 100, 1 per generator tap, 1 back every 2 minutes (full in 3 h 20 min). Two changes protect the first session:
   - Generators cost no energy until the town's first cottage is finished. The first cottage takes about 110 taps (4 top pieces of 32 tier 1 pieces each, with 15% of drops at tier 2), so a 100 point bar would run out just before the first cottage.
   - Each new town level refills energy to full.
3. No generator rests in Phase 4. With the game plan's "rest 1 hour after 20 taps", one Timber wall (about 28 Tool shed taps) would rest the Tool shed at least once, and the first cottage would take hours. Energy is the one gate until tester numbers say otherwise.
4. The game clock needs no server of our own:
   - Between checks, time is measured with the phone's time since it was last restarted, which the clock setting does not change.
   - When online, the time is read from the Date line of the studio's web site, `https://www.dunewaterstudio.com/mergevale/` (Flynn, 2026-12-13: "run any pages from dunewaterstudio.com"; the draft used GitHub Pages). The site is plain files on Cloudflare Pages. On 2026-12-13 its Date line matched the Mac's clock to the second on a HEAD request, for the home page and `/mergevale/` (Cloudflare said DYNAMIC) and for a file (MISS, then REVALIDATED; no HIT was seen). Every path answers, even one with no page yet, so the clock does not wait for the Mergevale page.
   - Game time never goes back. If it ever got ahead of real time, it stands still until real time catches up, so nothing finished is undone.
   - This is the app's first network request. It sends no player data. The privacy manifest gains the "time since restart" reason, and the App Privacy answers should stay "Data Not Collected" (to confirm in App Store Connect).
   - Other options: (b) a small server of our own (for example a free Cloudflare Worker), which needs a new account and something to keep running; (c) keep the phone's clock until the store in Phase 5, when skipping timers costs Gems.
   - The privacy policy goes on the same site, at `https://www.dunewaterstudio.com/mergevale/privacy/`, with contact@dunewaterstudio.com as its contact. The site repo (`Fkavo6/dunewaterstudio-site`) goes live on every push to `main`, so the page's text needs Flynn's yes before any push. Testing is internal only for now (Flynn, 2026-12-13), so nothing waits on the page; the App Store needs it later.
5. Notifications are local, opt-in and asked once. The game's own card asks first. Only a yes there shows the system prompt.
6. No paid or ad refills until the store in Phase 5. Until then, buying shop pieces with coins is the only way around an empty bar.

## 3. Numbers and smaller choices (starting values to tune)

| What | Value |
| --- | --- |
| Energy cap | 100 |
| Energy per generator tap | 1, for the Tool shed, Quarry cart, Clay pit, Flour sack and Flower basket |
| Free taps | bread basket taps; any tap the board refuses (board full, out of energy) |
| Energy refill | 1 every 2 minutes of game time while below the cap; nothing is banked while full |
| Energy turns on | when the town's first cottage is finished, starting full |
| New town level | energy refilled to full |
| Web time check | when the app opens or comes back to the front, at most once a minute, 5 second timeout, silent on failure |
| Notification ask | the first time energy runs out or a timed build starts, whichever comes first; asked once |
| Notifications | "Energy is full." and the building's name with "is finished.", for example "Cottage is finished." |
| Save version | 6 |

## 4. Rules, part 4A: energy

### 4.1 Energy

- Energy is a whole number from 0 to 100. Before it turns on, the game has no energy at all: taps are free and nothing shows.
- Energy turns on, full, when the town's first cottage is finished. That is when catch-up finishes it, so a cottage that finished while the app was closed turns energy on at the catch-up that finishes it, when the app opens. The finish banner ends with "Energy is on: each tap uses 1, and 1 comes back every 2 min." It is short so the first cottage's banner ("Cottage finished! The Flour sack has arrived." and this) stays within 3 lines.
- A generator tap that drops a piece uses 1 energy. A refused tap uses none. Tapping a bread basket, moving, merging, sending to town, buying in the shop and everything in the town use none.
- Below 100, energy comes back 1 point per full 2 minutes, counted from the last moment it was counted; the leftover seconds carry over, as cottage coins do. At 100 the count stops, so time spent full is not banked. A clock set back adds nothing.
- Each new town level sets energy to 100. The level banner adds "Energy refilled."
- With 0 energy, a generator tap is refused with the banner "Out of energy. 1 more in 1 min 32 s." (the time until the next point).

### 4.2 On screen

- The board screen's top row shows energy beside the coins: a lightning bolt and the number, for example "57". It is hidden until energy turns on.
- Tapping it shows "Energy 57 of 100. Full in 1 h 26 min." or "Energy is full."
- VoiceOver reads "Energy, 57 of 100, 1 more in 1 minute 32 seconds" or "Energy, full".
- The count keeps 44 points of tap room and stays on one line at every text size; at the largest sizes the bolt and number may shrink before the coins do.

## 5. Rules, part 4B: the game clock and notifications

### 5.1 The game clock

The core already takes every "now" from the app, and the app passes the phone's clock. 4B passes the game clock instead:

- game now = the later of (the last game time used) and (the best estimate of real time).
- The best estimate of real time, first that applies:
  1. the last web time read, plus the change in the phone's time since restart since that reading;
  2. with no web reading since the phone restarted: the last saved estimate plus the same change, when the phone has not restarted since it was saved;
  3. otherwise the phone's clock.
- A restart is spotted when the phone's restart id has changed (the time since restart going backwards also counts). With no restart id to read, the time since restart going backwards is the only sign; a restart it misses leaves the estimate behind real time, never ahead, until the next web reading. (Added in the 4B review: the draft did not trust a saved estimate without a restart id.)
- After a restart, game time holds at the last game time used, and nothing is remembered while it holds, until a web reading comes in or the phone is found offline: 3 tries in a row that each failed within 6 seconds (the reader gives up after 5), 2 seconds apart, with no trip to the background during them or between them. A slow answer, a failure across a trip to the background or a cancelled check says nothing about the network, so the hold goes on and the check tries again (at most 10 tries a round; see below for coming back to the front). One check runs at a time. With the app in front, an offline hold lasts about 4 seconds when the phone has no network at all and at most about 19 seconds when requests time out; leaving and coming back during it makes it longer. A check dropped because one runs (the app came back meanwhile) makes the running check go on past its 10 tries. While game time holds, actions that use the time wait, with the banner "Checking the time. Try again in a moment.": generator and oven taps, putting a part in, tapping a town tile, moving a building, collecting from a bubble, buying a piece or a blueprint, and the gift. Merges and picking pieces go on. Otherwise an action would be stamped with the held time and gain the hold's gap when it ends (a build finishing at once, energy spent and given back, a bubble emptied and full again at once, two gifts across midnight). (Added in the 4B reviews: the catch-up when the app opens runs before the first web check, so without the hold it read a phone clock pushed forward and kept it, even online; and the first version let any finished check end the hold, so a check that failed before the network was up, or one paused by leaving the app, still let the pushed clock in.)
- A web answer is matched to the middle of its wait, and one that took more than 10 seconds is not used (the app was most likely paused).
- Kept in the app's own settings store, not in the game save: the last game time used, the last estimate with the time since restart at that moment, and the restart id. Start over keeps them.
- The day for shop prices and the daily gift is the game time's day in the phone's time zone.
- The web request is a HEAD request to `https://www.dunewaterstudio.com/mergevale/` over HTTPS, with no cookies, no cache and no player data; its user agent is just "Mergevale" and it sends no phone languages. Only the Date line of the answer is read, whatever the page returns, so a missing page still gives the time.
- The app's wait for the next build end is counted in game time and is at most a minute, so a reading that moves game time forward cannot leave a build finishing late on screen.

What a player sees: nothing, unless they change the phone's clock (and, after a restart, timers and the actions above wait a few seconds for the first web reading, up to about 19 seconds offline with the app in front). Pushing it forward does nothing while the phone is online when the app opens, or while the phone has not restarted. No network for the first few seconds after a restart counts as offline: 3 quick failures cannot tell "not up yet" from airplane mode. The one gap is pushing it forward, restarting the phone and playing offline. Then the game runs ahead and stands still afterwards until real time catches up; Start over keeps the clock, so only deleting the app undoes it (a limit is a choice for Flynn, not designed here).

### 5.2 Notifications

- The game's own card asks once: "Get a note when energy is full or a build finishes?" with "Yes" and "Not now". "Yes" shows the system prompt. "Not now" means no asking again in Phase 4; a settings switch comes later.
- When the app goes to the background, it schedules "Energy is full." for the moment energy will reach 100 (when energy is on and below 100) and the building's "is finished." note (for example "Cottage is finished.") for each timed build. When the app opens, it removes them all.
- Fire times are game-time gaps added to the phone's clock, so a stood-still game clock can make a note early; that only happens after the restart gap in 5.1.
- No badge and no sound beyond the system default.
- The card covers the screen like the Shop: news that comes while it is up waits and is told when it closes, and after "Yes" it waits until the system prompt is answered. The banner that opened the card is not shown again when it closes, since it may be stale by then. (Added in the 4B review.)

## 6. Saves

- Version 6 adds the energy points and the moment energy was last counted. Neither is present before energy turns on.
- A version 5 save reads with energy off. When the town has a finished cottage, the first catch-up after reading turns energy on, full, with the "Energy is on" sentence, so the player hears about it once.
- Energy points outside 0 to 100 are held in range, as coins are: the cap is a number to tune, so a strange amount should not send the save away.
- Energy on with no finished cottage cannot be read, like the other impossible shapes since 3A.

## 7. Code layout

- Core:
  - `Energy.swift`: the energy value, its refill (the same shape as `Earnings.settle`), spending and refilling to full.
  - Turning energy on at the first finished cottage and the level refill sit with the other milestones in `GameState+Milestones.swift`; the tap cost is in `tap` in `GameState.swift`. (The draft named a separate `GameState+Energy.swift`; the plan kept the rules beside the code they change.)
  - `GameState.tap` gains `now:`. `TapResult` gains `.outOfEnergy(nextIn:)`.
- App:
  - `GameModel` shows the energy count, banners and VoiceOver text.
  - `GameClock.swift`: the game clock. The parts it uses sit behind small protocols, so tests use fakes: `WebTimeReader.swift` (the web time reader), `BootClock.swift` (the time since restart and the restart id) and `KeyValueStore.swift` (the settings store).
  - `Notifications.swift`: scheduling and the system prompt, behind a protocol for tests; `App/Views/NotesAskCard.swift`: the ask card.
  - `PrivacyInfo.xcprivacy` gains the system boot time API with reason 35F9.1 and, since the clock and the card's answer are kept in UserDefaults, the UserDefaults API with reason CA92.1; its comment changes. (The draft named only 35F9.1.)

## 8. Tests

- Core: energy turns on at the first finished cottage, including one finished during catch-up; a tap uses 1; refused and basket taps use none; refill timing, leftover seconds and the cap; a clock set back adds nothing; the level refill; reading version 5 and version 6 saves and the impossible shapes.
- App: the energy count's text and VoiceOver; the out-of-energy banner; the game clock with fake sources (online, offline, a restart, game time ahead of real time, a time zone change); notification scheduling and the ask-once rule with a fake notification center.

## 9. Done when

- Core and app suites pass, and the core tests pass on GitHub Actions.
- On the iPhone 17e simulator, from a fresh install: the first cottage needs no energy; the energy count appears when it finishes; energy runs out with the banner and refills; a level refills it; the ask card shows once.
- On TestFlight, Flynn pushes the phone's clock forward and energy does not jump while online. This can only be checked on a real phone.
- The App Store compliance scan shows 0 critical, and the privacy manifest matches the network request. The App Privacy answers in App Store Connect and the privacy page go live only with Flynn's yes.

## 10. Decided for later, not designed here

- Generator rests, once tester numbers show whether energy alone is enough.
- Gems, rewarded ads and energy above 100 from purchases (Phase 5).
- A settings screen with a notification switch.
- Saves kept on a server.
