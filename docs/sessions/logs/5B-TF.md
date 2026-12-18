# 5B-TF: TestFlight upload of the 5B build (2026-12-18)

Result: done. 0.6.0 (1), archived from `main` at commit `e3a308c` without the draft art, uploaded to App Store Connect (`Upload succeeded`, `** EXPORT SUCCEEDED **`). Processing in TestFlight not checked.

Changed:
- `docs/RELEASING.md`: Status paragraph and a run log entry for 0.6.0 (1) (commit 81cb8fe).
- Outside the repo (git-ignored `build/`): the 0.5.0 archive moved to `build/Mergevale-0.5.0.xcarchive`, new `build/Mergevale.xcarchive` (0.6.0 (1)), logs `build/archive-0.6.0-1.log`, `build/upload-0.6.0-1.log`, `build/5b-tf-core-tests.log`, `build/5b-tf-release-compile.log`, `build/5b-tf-compliance.log`.
- This log, ROADMAP and STATE.

Verified:
- `project.yml` reads `MARKETING_VERSION` 0.6.0 and `CURRENT_PROJECT_VERSION` 1; the tree was clean on `main` at `e3a308c`.
- Core `swift test`: 330 tests, 0 failures. App tests not rerun: `git diff --stat dfbc300 HEAD -- App AppTests Packages project.yml` is empty, so the 552-test run from 5B-16 still holds.
- Release compile check (no signing): BUILD SUCCEEDED; bundle ID `com.dunewaterstudio.mergevale`, 0.6.0 (1), `CFBundleIconName` AppIcon, `MinimumOSVersion` 17.0, `ITSAppUsesNonExemptEncryption` false, `PrivacyInfo.xcprivacy` and `Assets.car` present. App icon `hasAlpha: no`.
- Compliance scan: same code findings as the 5A and 5B-16 runs (2 high, 3 medium); the CRITICAL lines are dated legal deadlines that apply to every app.
- Archive: `** ARCHIVE SUCCEEDED **`, 0.6.0 (1), team 7HGA3RHYGL. The `villager-` check on its `Assets.car` printed 0 (drafts left out, as the step requires without approved art).
- Upload: `Progress 100%: Upload succeeded.` and `** EXPORT SUCCEEDED **` in `build/upload-0.6.0-1.log`.
- After the upload: `build/art/DraftArt.xcassets` is back in place, `xcodegen generate -q` was run, and `git status` is clean.

Not verified:
- That App Store Connect finished processing the build and lists it in TestFlight (unattended session, no signed in App Store Connect page). No testers were added.
- Nothing about the build on a real phone (sounds, haptics, VoiceOver, scenes in motion, iOS 17); those checks are in `docs/RELEASING.md` section 6.

Problems and plan fixes:
- None. The step's gate had its answer recorded already (standing rule, 2026-12-18).

Follow-ups:
- Flynn: when builds 0.5.0 (1) and 0.6.0 (1) show in TestFlight, add himself as an internal tester and run the phone checks (section 6, "On the 0.5.0 build" and "On the 0.6.0 build"). Not a step.
- A later build with the story art needs his approval of the drafts first (STATE, Waiting on Flynn).
- Next step by the ROADMAP order rule: ART-02 (no step file yet; the next session writes it from the template).
