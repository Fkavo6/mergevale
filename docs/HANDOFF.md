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

## Current state (updated 2026-12-12)

- The default branch is `main` (renamed from `phase-1-board-prototype` on 2026-12-12). Phase 1 (the board), 2A (the town) and 2B (the bakery, shop and Warehouse) are merged there through PR #1.
- Branch `phase-3b` holds phase 3A (builder timers) and 3B (the Garden chain, town levels and the Town Hall), opened as a pull request into `main`.
- Core 248 tests and app 206 tests pass on the Mac; the core tests also run on GitHub Actions (`core-tests`). Each phase's plan in `docs/superpowers/plans/` ends with a Status section: what changed from the plan, what was checked, what was left for later.
- Build 0.3.0 (1) is archived. TestFlight steps and the run log are in `docs/RELEASING.md`.

## Next steps

1. Phase 4: its spec goes in `docs/superpowers/specs/`, then a plan in `docs/superpowers/plans/`, on its own branch.
2. TestFlight for 5 testers, following `docs/RELEASING.md` (each account step needs Flynn's yes).

## How Flynn works

- One step per turn when he has to act: where it runs, the exact command, expected output, "reply with the output".
- At a hiccup: 2 to 4 options, recommended first.
- Ask before pushing, merging, deleting or spending. Commits end with the Co-Authored-By trailer.
- No em dashes or en dashes in docs or comments. Design: "a little less generic", free fonts; ask whether Dewpoint's font taste applies here.
