# ART-01b: Finish the character art Flynn picked

Type: art
Phase: 5B
Session model: sonnet
Branch: the branch in STATE (no images committed)
Depends on: ART-01
Gate: none

## Goal

Finished gouache portrait sheets for the six villagers from the picked engine and the fixes listed in `Art/prompts/characters/README.md`, shown to Flynn on one HTML page with phone mockups, with the final prompts saved in `Art/prompts/characters/`.

## Read

- Art/prompts/characters/README.md (what round 1 showed, the fixes)
- docs/story/chapter-1-cast-poster.md section 3 (the looks)

## Do

1. Redo each villager with the picked engine (ChatGPT unless Flynn picked otherwise) and the word fixes from the README: Tansy's hair leans forward; Len has no beard; Bryn's basket is held high and her indigo stays blue; Mavis's hair is swept sideways. Keep the ones that already match as they are.
2. Ask for a plain, flat background that cuts out cleanly (the round 1 sheets have a paper tint that differs by engine). Check the cutout at the dialogue size (about 190 by 200 points).
3. Rebuild the preview page with `tools/art/character_preview.py` (edit its notes for the new drafts). Drafts stay in `build/art/characters/`; prompts that produced a kept image go in `Art/prompts/characters/`.
4. Only art Flynn approves for shipping goes into `App/Resources`, and that set is redrawn on the LLC account later (step ART-LLC). Do not copy any drafts there.

## Done when

- Six finished sheets exist in `build/art/characters/` and the preview page is built; the report asks Flynn to approve or name changes.

## Notes

- Flynn's answer (2026-12-18): the recommended option, the ChatGPT drafts (B) for all six villagers (standing rule). Why: ChatGPT is the engine the terms allow for shipping art (spec section 9.3: Gemini drafts only), its drafts have the brush texture the gouache style asks for, and Tansy's leaning hair is closest in B. Gemini's Ada and Len match the cast file more closely, so use them as the model for the words in those two prompts. Flynn can still change any pick (A for a villager) before this step runs.
