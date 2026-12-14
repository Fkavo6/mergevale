# NM-01c: Live trademark register search for Printwick

Type: research
Phase: story
Session model: sonnet
Branch: the branch in STATE (docs only)
Depends on: NM-01b
Gate: before: "1: Who searches the live USPTO register and TMview for PRINTWICK? (a) a Claude session in your logged-in Chrome with the Claude in Chrome extension, run interactively (recommended: about 5 minutes, you only watch); (b) you search tmsearch.uspto.gov and tmdn.org/tmview yourself and paste the result counts and any live marks. 2: Domain: (a) decide at NM-02, nothing bought now (recommended); (b) register printwick.app now (spends money: the session checks the price and asks again)." Ask it unless Flynn's answer is recorded under Notes.

## Goal

The trademark part of `docs/story/name-check-printwick.md` is complete: the live USPTO register and TMview (which covers the UK, EU and many national offices) were searched for PRINTWICK and close forms, and the result is recorded there. NM-02 (rename) can then rely on it.

## Read

- docs/story/name-check-printwick.md

## Do

1. With Flynn's answer 1a: search, in a normal browser page (no direct API calls, which were blocked in NM-01b), https://tmsearch.uspto.gov for PRINTWICK, PRINT WICK, PRINTWIK and PRINTWICKS (live and dead), and https://www.tmdn.org/tmview for PRINTWICK. With 1b: use the counts and marks Flynn pasted.
2. Record every hit (mark, owner, serial, class, status, source) in the Trademarks section and remove the USPTO and TMview lines from "Not checked". Keep the "not legal clearance" wording.
3. If a live mark covers games or software (class 9, 28 or 41) with PRINTWICK or a close form, say so plainly in the report and add a question for Flynn: keep the name or reopen NM-01.
4. Domain answer 2b only: check the price of printwick.app, show it, and wait for Flynn's yes in that session before buying. Never buy in an unattended session.
5. `/end-step`.

## Done when

- `docs/story/name-check-printwick.md` lists the USPTO and TMview results with the date searched, and its "Not checked" list no longer names them.

## Notes

- Written by the NM-01b session on 2026-12-14. NM-01b's direct query to the USPTO search service was blocked by the session's safety check and was not tried another way, so this step uses a browser page or Flynn.
- (No answer recorded yet.)
