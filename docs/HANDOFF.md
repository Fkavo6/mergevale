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

- The default branch is `main`. Phase 1, 2A and 2B are merged through PR #1; 3A and 3B through PR #2.
- Phase 4A (energy) is on `phase-4a`, pushed, in PR #3 (checks pass, not merged). Phase 4B (the game clock and notes) is on `phase-4b`, cut from `phase-4a`, not pushed. Core 273 tests and app 279 tests pass on the Mac; the core tests also run on GitHub Actions (`core-tests`). Each phase's plan in `docs/superpowers/plans/` ends with a Status section.
- The draft Mergevale page and privacy policy for dunewaterstudio.com are in a local clone at `~/Documents/GitHub/dunewaterstudio-site` (folders `mergevale/` and `mergevale/privacy/`, repo-local noreply git email set), not committed or pushed, waiting for Flynn's yes on the text. At publish: set the effective date to that day, and check the live pages by their own title (every path on the site answers 200 with the home page).
- Build 0.3.0 (1) (phase 3B) is uploaded to TestFlight and processed ("Ready to Submit"); no tester groups yet. Steps and the run log are in `docs/RELEASING.md`.

## Next steps

1. With Flynn's yes: push `phase-4b` and open its PR (after PR #3, or into `phase-4a`).
2. With Flynn's yes on the text: publish the privacy page and the Mergevale page on dunewaterstudio.com (repo `Fkavo6/dunewaterstudio-site`, live on every push to `main`), then check them live by their own title.
3. The internal TestFlight build 0.4.0 (1) (archived locally from `5823df6`; archive again if code changes), following `docs/RELEASING.md`: the upload and adding testers each need his yes. On a real phone, run the clock-forward test, and read the "Restart id readable" line in Console (subsystem com.dunewaterstudio.mergevale, category clock).

## How Flynn works

- One step per turn when he has to act: where it runs, the exact command, expected output, "reply with the output".
- At a hiccup: 2 to 4 options, recommended first.
- Ask before pushing, merging, deleting or spending. Commits end with the Co-Authored-By trailer.
- No em dashes or en dashes in docs or comments. Design: "a little less generic", free fonts; ask whether Dewpoint's font taste applies here.
