# ST-01: Check the cast and chapter 1 draft, and write it up for Flynn

Type: research
Phase: story
Session model: sonnet
Branch: the branch in STATE (docs only)
Depends on: none
Gate: none

## Goal

`docs/story/chapter-1-cast-poster.md` holds the cast (six adults) and the chapter 1 beat sheet for the "Make the Poster True" premise, with every name and look checked against existing games, and Flynn has the questions that replace the old ones about player framing, a child villager and cast approval.

## Read

- build/story/chapter-1-gpt-draft-2026-12-13.md (GPT's draft, not checked)
- docs/story/premises-2026-12-13.md: only the block that starts `**1. Make the Poster True**` and ends before `**2.` (the approved premise), plus the second check section for it

## Do

1. Check the three new names from GPT's draft (Ada Kett, Len Vale, Nell Fenwick) with Haiku agents per `research.md`: games, books, films, famous people. Tansy Platen, Otto Brindle and Mavis Trot were checked on 2026-12-13 (see the premises file); re-run only a quick store search for them. Replace any name that clashes, then check the replacement.
2. Check the looks and the poster lines for anything close to Animal Crossing, Dinkum, Merge Mansion, Travel Town or Family Farm Merge (the overlap found on 2026-12-13: a heroine returning to her valley where "the windmill has stopped turning").
3. Check the draft against the game facts: the first cottage finishes instantly and brings the Flour sack and energy, the second takes 15 minutes, the Warehouse 60 minutes, the Town Hall costs 300 coins and takes 4 hours, town level 2 opens the Flower basket and the Town Hall purchase, level 3 ends chapter 1. Fix lines that contradict them.
4. Write `docs/story/chapter-1-cast-poster.md` (cast, the poster lines, the beat sheet, the bell ending, what was searched and what was not). Keep it plain and short enough to review in ten minutes.
5. Questions for Flynn (recommended first): how Tansy recruited the player (hired directly, or the player answered a poster); a child villager later (a household child with an adult handling orders, or adults only); approve the six characters (yes, or changes).

## Done when

- The document exists and lists what was searched for every name.
- The questions are in the step report.

## Notes

- Spec section 5.4 says "a builder guides" the tutorial; with this premise Tansy guides. That change goes into the spec in step SPEC-5B, not here.
- Never call the premise or names "original".
- Result (2026-12-14): done; see `docs/sessions/logs/ST-01.md`. The gardener was renamed Bryn Marlow after "Nell Fenwick" clashed.
