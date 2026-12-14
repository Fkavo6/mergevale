# NM-01b: Trademark and domain check for Printwick (2026-12-14)

Result: done, with a gap. The search report is written and shows no blocker, but no official trademark register was reached. The live register search moves to the new step NM-01c (needs Flynn).

Changed:
- `docs/sessions/steps/NM-01b-trademark-and-domain-check.md` (new; no step file existed, written from the ROADMAP line).
- `docs/story/name-check-printwick.md` (new): trademarks, domains, stores and web, handles, not checked, meaning for NM-02.
- `docs/story/name-shortlist-2026-12-13.md`: Status line points to the check; the trademark line now says a third dead filing exists and that NM-01b could not open the Justia pages.
- `docs/sessions/steps/NM-01c-live-trademark-register-search.md` (new) and ROADMAP: NM-01c added; NM-02 now also needs NM-01c.
- Work commit b5432cc. No code changed; test counts stay at the 5A-00 baseline.

Verified:
- Domains, this session: official registry RDAP servers (from IANA's list) plus `whois` and `dig`. printwick.com is registered 2015-11-19 to 2027-11-19 and redirects to www.printwic.com ("PrintWic - Designs Worth Printing", © 2019). Not registered on 2026-12-14: printwick.net, .app, .games, .co, playprintwick.com, printwickgame.com.
- Trademarks (Haiku agent): Trademarkia shows 3 results, all dead "PRINTWICK PAPERS" marks owned by one person (class 16 paper goods twice, class 9 decorative magnets once). Close forms: none.
- Stores, web, handles (Haiku agent): no Printwick title in the App Store (US 41, UK 39 results), Steam (0), itch.io (28 loose matches) or Google Play. X, YouTube and GitHub return 404 for "printwick".
- Done when: the new file has the four sections and a Not checked list; dash check on all touched files found none.

Not verified:
- The live USPTO register: this session's direct query to its search service was denied by the auto mode safety check ("Unauthorized Access"). It was not retried another way. UK IPO (403), EUIPO and TMview (no connection) and WIPO (bot check) were not reached either.
- Instagram and TikTok handles (pages load for any name without a login).
- Domain prices or reserved status. Justia record pages (403). Only PrintWic's home page title and links were read.

Problems and plan fixes:
- The research procedure routes drafting through ai-bridge `ask`; this report is a fact table from search results, so this session wrote it directly.
- This Opus session ran a sonnet step (higher model, allowed).
- The store agent reported "no company found"; PrintWic was missed because it is spelled without the k. The report lists it as the closest live use.

Follow-ups:
- NM-01c (research, sonnet, needs Flynn): live USPTO and TMview search in a browser page, plus a domain decision. Question in the step's Gate line and in STATE.
- L-01 stays open.
