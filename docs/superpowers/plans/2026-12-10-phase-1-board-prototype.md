# Phase 1: Board Prototype Implementation Plan

**Goal:** A playable merge board on iPhone: 7 x 9 board, 2 generators (Tool shed, Quarry cart), 2 chains (Lumber, Stone), tap a generator to spawn, drag or tap-tap to move, merge two of a kind, swap otherwise. No energy, no town, no store.

**Why first:** the plan's riskiest question is whether merging up a chain feels good before any timer or store is added.

**Architecture:** `Packages/MergevaleCore` is pure Swift (no UI imports) and owns every rule: catalog, board, generators, moves, seeded random numbers, saving. `App/` is a thin SwiftUI layer over `GameState`. Same layout as Tilestride.

**Tech stack:** Swift tools 6.0 in Swift 5 language mode, XCTest, SwiftUI, iOS 17+, XcodeGen.

**Spec:** `docs/superpowers/specs/2026-12-10-mergevale-design.md` sections 2 and 3.

## Ground rules

- Branch `phase-1-board-prototype`. Commit messages end with the session's Co-Authored-By line.
- Core tests: `cd Packages/MergevaleCore && swift test`. The count only goes up; never weaken a test.
- No em dashes or en dashes in comments or docs.

## Tasks

| # | Outcome | Files | Check |
|---|---|---|---|
| T1 | Catalog: chains, tier names, top tier, generators with drop weights | `Catalog.swift`, `CatalogTests.swift` | Every chain has 6 tier names; drop weights add up to 100 |
| T2 | Seeded random numbers (SplitMix64, copied from Tilestride) | `SeededRNG.swift`, `SeededRNGTests.swift` | Same seed gives the same sequence; weighted pick stays in range |
| T3 | Board: cells, lookups, nearest empty cell | `Coord.swift`, `Board.swift`, `BoardTests.swift` | Nearest empty follows spec 2 tie rules; full board gives nil |
| T4 | Moves and taps: move, merge, swap, spawn | `GameState.swift`, `GameStateTests.swift` | Every bullet of spec 2 has a test |
| T5 | Saving: `GameState` round trips through JSON | `GameState.swift`, `CodingTests.swift` | Encode then decode gives an equal state |
| T6 | App: board view, tap and drag input, autosave | `App/`, `project.yml` | Owner runs it in the simulator: spawn, merge to a Timber wall, quit, relaunch, board is the same |
| T7 | CI: core tests on GitHub Actions (Linux) | `.github/workflows/core-tests.yml` | Workflow passes on the first push |

## Phase check (from the game plan)

5 outside testers merge to a top tier piece and want to keep going.

## Not verified when written

The code was written in a cloud workspace with no Swift toolchain. First compile and first test run happen on Flynn's Mac (T6) or in CI (T7).
