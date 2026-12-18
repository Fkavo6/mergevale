# Character sheet prompts (ART-01, round 1)

Round 2 (ART-01b, the finished drafts on a flat grey background) is in `round2/`; read its README first.

Made 2026-12-18 through ai-bridge on Flynn's personal plans. These are drafts. The images are not in the repo (`build/art/characters/`, not committed); only the prompts are.

Each villager's prompt is `_base.txt` (the shared style and layout) followed by the line "The character: ..." from that villager's file. Each file here is the full prompt as sent, so it can be pasted as is.

| Villager | Prompt file | Gemini job | ChatGPT job |
| --- | --- | --- | --- |
| Tansy Platen | `tansy.txt` | 20261218070208-33f234 | 20261218070332-ba597b |
| Otto Brindle | `otto.txt` | 20261218070208-768a71 | 20261218070332-2c74b5 |
| Mavis Trot | `mavis.txt` | 20261218070208-48f559 | 20261218070332-6e8445 |
| Ada Kett | `ada.txt` | 20261218070208-6d2966 | 20261218070332-87d9de |
| Len Vale | `len.txt` | 20261218070208-405a06 | 20261218070332-219336 |
| Bryn Marlow | `bryn.txt` | 20261218070208-98dfe7 | 20261218070332-f8eb6e |

Settings: `generate_image`, one image per call, default image models and effort. Gemini used aspect "3:2 landscape"; ChatGPT used "1536x1024". Source of the looks: `docs/story/chapter-1-cast-poster.md` section 3.

What the first round showed (for the next prompt, ART-01b):

- Both engines keep the same person across the portrait and the three heads. The expression set is calm, happy, worried (neither engine drew "surprised" without looking worried).
- Neither used outlines. Gemini is cleaner and softer (closer to watercolor); ChatGPT has the brush texture and edges the gouache style asks for.
- To fix by words in the prompt: Tansy's hair should lean forward (Gemini drew an upright bun); Len has no beard in the cast file (ChatGPT drew one); Bryn's basket is held high and indigo should stay blue (ChatGPT drifted to violet); Mavis's hair is swept sideways, not loose.
- The sheet's paper color differs by engine (Gemini near white cream, ChatGPT peach cream). The shipping set needs a transparent or flat background, to be settled in ART-01b.
- `tools/art/character_preview.py` rebuilds the one-file preview page from the drafts in `build/art/characters/`.
