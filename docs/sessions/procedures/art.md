# Procedure: art step

Session model: Sonnet.

1. Read the ai-bridge routing skill and the art notes the step names (spec section 9, `docs/design/`).
2. Style: gouache (Flynn picked style B on 2026-12-13). Keep every prompt that produced a picked image in `Art/prompts/` so the look can be repeated.
3. Quick drafts and variations: `generate_image` with `engine: "gemini"`. Finished pieces and anything with text: `engine: "openai"`. Check that each saved file belongs to its own job.
4. Look at every image before showing it. Show options on one HTML page with phone mockups, sent with SendUserFile.
5. The repo is public: AI drafts are never committed. Keep them in `build/art/`. Only art Flynn approves for shipping goes into `App/Resources`, and the shipping set is made on an account the LLC holds (spec section 9.3).
6. Ask for Flynn's picks at the end of the step report. Then `/end-step`.
