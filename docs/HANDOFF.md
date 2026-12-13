# Mergevale handoff

Written 2026-12-11 at the end of the claude.ai session that planned and started Mergevale. A new Claude Code session should read this first, then `README.md`, the spec and the Phase 1 plan in `docs/superpowers/`.

## What Mergevale is

A free iPhone merge game by Dune Water Studio. Tap generators for pieces, merge two of a kind into the next tier; the top tier of each chain is placed in a town, which is built only from merged pieces. Energy, generator cooldowns, producer timers and build timers set session length; the store sells skips. Full plan with sources: the Claude Doc "Mergevale game plan" (claude.ai).

## Decisions made by Flynn (2026-12-10)

- Merge game where merged pieces build a **town** (not a farm or a base).
- Merge **2 into 1**.
- Reuse **TileStride's iOS setup** (repo `Fkavo6/wendway`): SwiftUI, iOS 17+, iPhone, portrait, XcodeGen, pure Swift core package, same Apple team.
- Name **Mergevale**. mergevale.com showed as free on 2026-12-10; not bought as of this note. Name risk: Merge Valley (a town merge game on the App Store, and a UK trademark filing in class 9) and Merge Ville sound close. A USPTO search and a lawyer's view were not done.
- Not wanted: slide-out puzzle games.

## Current state (updated 2026-12-13)

- The default branch is `main`. Phase 1, 2A and 2B are merged through PR #1; 3A and 3B through PR #2; 4A (energy) through PR #3 (merge `3354c53`).
- Phase 4B (the game clock and notes) is on `phase-4b`, pushed, in PR #4 (checks pass, not merged). Core 273 tests and app 279 tests pass on the Mac; the core tests also run on GitHub Actions (`core-tests`). Each phase's plan in `docs/superpowers/plans/` ends with a Status section.
- The Mergevale page and privacy policy are live (site commit `40f2563` in `Fkavo6/dunewaterstudio-site`): https://www.dunewaterstudio.com/mergevale/ and https://www.dunewaterstudio.com/mergevale/privacy/. The game clock reads the Date header of the first one.
- Build 0.4.0 (1) (phase 4B, archive of `5823df6`) is uploaded to TestFlight (2026-12-13). No tester group yet: App Store Connect was signed out in Chrome, so Flynn adds himself as an internal tester, or signs in and asks. 0.3.0 (1) is also there.
- Flynn's direction after 4B (2026-12-13): more polish, an idle layer and a storyline, with Mergevale's own features (references: Travel Town, Goblin Miner, Bitcoin Miner, Sunshine Island, The Grand Mafia). The old plan's phase 5 (store and Gems) is proposed to move later; the re-scoped phase 5 waits on his answers.

## Next steps

1. Flynn's answers on the phase 5 direction and the clock choice (keep time frozen after a restart with no internet, or keep the phone clock fallback). Then the phase 5 spec, plan and build.
2. Internal tester group with Flynn in it for 0.4.0 (1). On a real phone, run the clock-forward test, and read the "Restart id readable" line in Console (subsystem com.dunewaterstudio.mergevale, category clock).
3. With Flynn's yes: the privacy policy's retry sentence ("up to 10 times" is not exact; a round can repeat), and an update before any version with purchases.

## How Flynn works

- One step per turn when he has to act: where it runs, the exact command, expected output, "reply with the output".
- At a hiccup: 2 to 4 options, recommended first.
- Ask before pushing, merging, deleting or spending. Commits end with the Co-Authored-By trailer.
- No em dashes or en dashes in docs or comments. Design: "a little less generic", free fonts; ask whether Dewpoint's font taste applies here.
