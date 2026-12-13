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
- Branch `phase-4a` holds phase 4A (energy), not pushed yet. Core 273 tests and app 222 tests pass on the Mac; the core tests also run on GitHub Actions (`core-tests`). Each phase's plan in `docs/superpowers/plans/` ends with a Status section.
- Build 0.3.0 (1) (phase 3B) is uploaded to TestFlight and processed ("Ready to Submit"); no tester groups yet. Steps and the run log are in `docs/RELEASING.md`.

## Next steps

1. Phase 4B (the game clock and notifications), from the phase 4 spec, on branch `phase-4b`. The clock reads the Date line of `https://www.dunewaterstudio.com/mergevale/`, which already answers. The privacy page goes on the same site (repo `Fkavo6/dunewaterstudio-site`, live on every push to `main`) only after Flynn approves its text.
2. One tester build after 4B, following `docs/RELEASING.md`: internal testers only for now (Flynn, 2026-12-13); adding people and each upload still need his yes.

## How Flynn works

- One step per turn when he has to act: where it runs, the exact command, expected output, "reply with the output".
- At a hiccup: 2 to 4 options, recommended first.
- Ask before pushing, merging, deleting or spending. Commits end with the Co-Authored-By trailer.
- No em dashes or en dashes in docs or comments. Design: "a little less generic", free fonts; ask whether Dewpoint's font taste applies here.
