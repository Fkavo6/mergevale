# 5B-TF: TestFlight upload of 0.6.0 for internal testing

Type: general
Phase: 5B
Session model: sonnet
Branch: main
Depends on: 5B-RL
Gate: before: "Upload 0.6.0 (1) (phase 5B, orders and story) to TestFlight for internal testing? (a) yes, archive `main` after 5B-RL merges and upload it, with the letter stand-ins unless the art is approved by then (recommended: sound, haptics and VoiceOver can only be checked on a real phone); (b) wait until the art is approved."
Task file: none

## Goal

0.6.0 (1), archived from `main` after the 5B merge, is uploaded to App Store Connect for internal TestFlight testing, and the upload is in the run log of `docs/RELEASING.md`.

## Read

- docs/RELEASING.md (sections 1 to 4, and the 2026-12-18 run log entries)

## Do

1. On `main` with a clean tree, run the preflight (section 1) and check `project.yml` reads `MARKETING_VERSION` 0.6.0 and `CURRENT_PROJECT_VERSION` 1.
2. Move the draft art aside (section 3), unless STATE says Flynn approved it. Move the 0.5.0 archive to `build/Mergevale-0.5.0.xcarchive`, then archive.
3. Run the `villager-` check of section 3 on the archive. It must print 0 without approved art. With any other number, do not upload.
4. Upload (section 4) with `build/ExportOptions.plist`. Keep the log in `build/upload-0.6.0-1.log`. Put the draft art back and run `xcodegen generate -q`.
5. Add a run log entry to `docs/RELEASING.md` (date, commit, result) and update its Status paragraph.

## Done when

- The upload log shows `Upload succeeded` and `** EXPORT SUCCEEDED **`, the run log entry is committed, and `build/art/DraftArt.xcassets` is back in place.

## Notes

- Written by 5B-16 on 2026-12-18. The check in step 3 was tried both ways there on a Debug build: 48 with the drafts in, 0 without.
- Flynn's answer (2026-12-18): the recommended option, (a) upload 0.6.0 (1) for internal testing after 5B-RL merges, with the stand-ins unless the art is approved by then (standing rule).
