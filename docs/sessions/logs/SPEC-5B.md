# SPEC-5B: Update the phase 5 spec for the poster story (2026-12-18)

Result: done. The 5B part of the phase 5 spec describes "Make the Poster True": the poster as the Goal card, the six villagers and their orders, when each scene is due, the chapter's end, and Tansy's tutorial.

Changed (commits 4cc96f4, 82d5bfb; docs only):
- `docs/superpowers/specs/2026-12-13-phase-5-polish-and-story-design.md`: dated Status entry; new section 2.2 with the nine choices; sections 1, 2, 3, 3.1, 5.1 to 5.4, 7, 8, 9.2, 10, 11 and 12 updated. Section 8 was outside the step's list but still had a builder in the tutorial.
- `docs/story/chapter-1-cast-poster.md`: a note saying where the spec differs, and that the spec wins there.
- `docs/sessions/steps/5B-P1-write-the-5b-plan.md`: branch made from main (5A is merged), wider read list, and notes on a card row mockup and a content task.
- `docs/sessions/ROADMAP.md`: new step ART-01c (scene backgrounds, poster paper, folded second poster). No step covered that art.

Verified:
- Done when, check 1: the Status line has the 2026-12-18 entry; a search of the spec finds no traveling builders, builder guide or first draft names. What is left of "builder" is the building timer rule.
- Done when, check 2: every open choice had a recommended option, taken under the standing rule and recorded in the step file's Notes.
- Piece names and tiers, level points, blueprint prices and levels in the new tables match `Catalog.swift` and `Economy.swift`. Read in the code: finished buildings are never removed, the Shop has no unlock and sells no Bakery or Garden pieces, and the notes card opens on the first timed build.
- No em dashes, en dashes or arrows in either document.

Not verified:
- No tests run (docs only).
- Whether a Goal card and two order cards fit at today's panel height on a phone (5B-P1 checks it in a mockup).
- The bell sound: `impactBell_heavy` files are in the downloaded Kenney pack, not listened to.

Problems and plan fixes:
- The cast file ended the chapter at level 3 plus the bell. Both can happen with the oven, Warehouse or Park bed line still open, so the spec waits for all eight lines and level 3.
- The approved beats have 1 to 3 lines, the old spec said 3 to 8; the spec now follows the beats.
- Nobody in the cast orders Roofing; Otto and Len take those filler orders.
- The closing scene has no written lines yet; spec section 5.3 lists all text still to write. No new story lines were written here.

Follow-ups:
- New step ART-01c. MUS-01 now waits only on Flynn's yes (listed in STATE).
- Next by the order rule: API-01.
