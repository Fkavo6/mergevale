# Procedure: research or writing step (story, names, checks)

Session model: Sonnet.

1. Read only the inputs the step lists.
2. Drafting goes to GPT through ai-bridge `ask` (`engine: "openai"`, default model), with a brief that stands alone. This session edits and checks the result.
3. Before any name, look or premise reaches Flynn, check it on the web and in the stores. Use Haiku agents for the searches, one per batch of names, each returning the queries it ran and every hit:
   - App Store: `https://itunes.apple.com/search?term=<name>&entity=software&country=us` (and `country=gb`)
   - Steam: `https://store.steampowered.com/api/storesearch/?term=<name>&cc=us`
   - itch.io search, Google Play (by web search), and a general web search for games, books, films and trademarks.
4. Report what was searched, what was found and what was not checked. Never call a name or premise "original".
5. Drafts that are not checked yet stay out of the repo (keep them in `build/`, which git ignores). Checked documents go in `docs/story/`.
6. Questions for Flynn go at the end of the step report. Then `/end-step`.
