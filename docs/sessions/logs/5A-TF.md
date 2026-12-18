# 5A-TF: TestFlight upload of 0.5.0 for internal testing (2026-12-18)

Result: done. 0.5.0 (1), archived from `main` at 38abffb, was uploaded to App Store Connect. The upload log shows `Upload succeeded` and `** EXPORT SUCCEEDED **`. Whether the build has finished processing in TestFlight was not checked.

Changed:
- `docs/RELEASING.md` (73421e8): Status paragraph says 0.5.0 (1) is uploaded; new run log entry for 2026-12-18.
- Outside the repo: the upload to App Store Connect (internal TestFlight only, no testers added). Flynn's yes was recorded in the step file (2026-12-14, 1a, standing rule).
- In `build/` (not committed): `Mergevale.xcarchive` (0.5.0 (1)), the old archive moved to `Mergevale-0.4.0.xcarchive`, `archive-0.5.0-1.log`, `upload-0.5.0-1.log`, `export/`.

Verified:
- Gate: answer 1a recorded under Notes; branch `main`, clean tree, newest commit 38abffb included STATE; 5A-RL ticked.
- `project.yml`: `MARKETING_VERSION` 0.5.0, `CURRENT_PROJECT_VERSION` 1.
- Core `swift test`: 282 tests, 0 failures.
- `git diff --stat d034fd5 HEAD -- App AppTests Packages project.yml` was empty, so the app tests were not rerun; the last full app run is 469, 0 failures (5A-17).
- Release compile check (no signing): BUILD SUCCEEDED; plist shows `com.dunewaterstudio.mergevale`, 0.5.0, build 1, `CFBundleIconName` AppIcon, `MinimumOSVersion` 17.0, `ITSAppUsesNonExemptEncryption` false; `PrivacyInfo.xcprivacy` and `Assets.car` in the app.
- App icon `hasAlpha: no`. Compliance scan: no critical, same highs and mediums as the 5A run (the privacy policy reference and On-Demand Resources highs, both known; three mediums).
- Archive: `** ARCHIVE SUCCEEDED **`, 0.5.0 (1), team 7HGA3RHYGL. Export and upload: `Upload succeeded`, `** EXPORT SUCCEEDED **`.

Not verified:
- Processing and the TestFlight listing (App Store Connect is not reachable from an unattended session).
- Everything the phone checks cover (sound by ear, silent switch, haptics, press shrink, Shop buy, VoiceOver, the notes card, iOS 17); the list is in `docs/RELEASING.md` section 6.

Problems and plan fixes:
- One Bash call was held by the auto mode check (the shell directory had moved after a `cd` into the package folder); running it again with the leading `cd` went through.
- The compliance scan's dated legal lines (EU, Australia, Indonesia) apply to all apps and were not acted on; the app has no AI features, no accounts and no network data.
- No `Claude-Session` line (the harness gave none).

Follow-ups:
- Flynn: when build 1 of 0.5.0 shows in TestFlight, add himself as an internal tester and run the phone checks (adding testers needs his yes, already given for himself on 2026-12-13).
- Next by the order rule: ST-02 (answers recorded), then NM-01c, then NM-02.
