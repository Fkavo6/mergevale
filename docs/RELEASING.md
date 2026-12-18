# Releasing Mergevale (iOS, TestFlight)

Drafted 2026-12-12, adapted from TileStride's `docs/RELEASING.md` (repo `Fkavo6/wendway`), which uploads to the same Apple team.

Status: 0.3.0 (1) UPLOADED 2026-12-13 from the archive of commit `4c7e764` (phase 3B, merged into `main` as PR #2). Processing finished: TestFlight shows build 1 of version 0.3.0 as "Ready to Submit", expiring in 90 days (checked 2026-12-13). No tester groups yet. 0.4.0 (1) UPLOADED 2026-12-13 from the archive of commit `5823df6` (phase 4B, PR #4), for internal testers only (Flynn, 2026-12-13). Adding testers needs his yes (given 2026-12-13 for himself; not done yet because App Store Connect was signed out in Chrome). The earlier 0.1.0 (1) archive from `phase-2a-town` and 0.2.0 (1) archive from `phase-2b` were never uploaded (see the run log). 0.5.0 (1) (phase 5A, feel and sound) UPLOADED 2026-12-18 from the archive of commit `38abffb` on `main` (phase 5A merged as PR #5), for internal testers only, with Flynn's yes (his standing rule, 2026-12-14). Processing in App Store Connect not checked yet, and no testers were added (Flynn adds himself in TestFlight once the build shows). 0.6.0 (1) (phase 5B, orders and story) UPLOADED 2026-12-18 from the archive of commit `e3a308c` on `main` (phase 5B merged as PR #6, merge `670b19a`; no app code changed after it), for internal testers only, with Flynn's yes (his standing rule, 2026-12-14, recorded in the 5B-TF step file). It was archived without the draft art (letter stand-ins), because Flynn has not approved the art yet. Processing in App Store Connect not checked yet, and no testers were added.

Rule for Claude: do not run any upload or submit step without Flynn's explicit yes in chat for that step. Registering the App ID, creating the App Store Connect record, adding testers and submitting for Beta App Review each need their own yes.

Identifiers: bundle ID `com.dunewaterstudio.mergevale`. Team `7HGA3RHYGL` (Dune Water Studio LLC). `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` are in `project.yml`. Run every command from the repo root.

## 0. One-time setup (Flynn's yes for each)

1. Register the explicit App ID in the Apple Developer portal: Certificates, Identifiers and Profiles, Identifiers, blue plus, App IDs, App. Description Mergevale, Bundle ID explicit `com.dunewaterstudio.mergevale`, no capabilities. TileStride found that `-allowProvisioningUpdates` does not register the App ID; without it the bundle ID is missing from App Store Connect's New App form. Done 2026-12-12.
2. Create the app record in App Store Connect: Apps, blue plus, New App. Platform iOS, name Mergevale (if taken, ask Flynn for the fallback), primary language English (U.S.), bundle ID Mergevale - com.dunewaterstudio.mergevale, SKU `mergevale` (the SKU cannot be changed later), User Access Full Access. For anyone automating the form: in TileStride's run the Primary Language and Bundle ID menus did not take a scripted value and had to be chosen with the keyboard. Done 2026-12-13 by Flynn, after another Chrome extension's pop-up blocked the browser tools. Checked afterwards in App Information: SKU `mergevale`, primary language English (U.S.), bundle ID com.dunewaterstudio.mergevale, Apple ID 6846626723.
3. `build/` and `Mergevale.xcodeproj` are in `.gitignore`. Stage files by explicit path, never `git add -A`.

## 1. Preflight (all must pass)

1. Core tests: `cd Packages/MergevaleCore && swift test`.
2. App tests: `xcodegen generate`, then `xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,name=iPhone 17e' test`.
3. Release compile check, no signing: `xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -configuration Release -destination 'generic/platform=iOS' -derivedDataPath .build/dd-release build CODE_SIGNING_ALLOWED=NO`. Then `plutil -p .build/dd-release/Build/Products/Release-iphoneos/Mergevale.app/Info.plist` must show the bundle ID, the version and build, `CFBundleIconName` AppIcon, `MinimumOSVersion` 17.0, `ITSAppUsesNonExemptEncryption` false, and the bundle must hold `PrivacyInfo.xcprivacy`.
4. The app icon has no alpha channel: `sips -g hasAlpha App/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png` says `no`.
5. The App Store compliance scan: `bash ~/.claude/hooks/app-store-compliance-guard.sh "$PWD"` reports 0 critical.

## 2. Bump the build number

`CURRENT_PROJECT_VERSION` in `project.yml` must be higher on every upload. Change it in `project.yml`, never in the generated project, then run `xcodegen generate`.

## 3. Archive

The story art is drafts until Flynn approves it, and drafts never leave the Mac (phase 5B plan, D13). Until then, take them out of the project before archiving, and put them back after the upload:

```
mv build/art/DraftArt.xcassets build/art/DraftArt-aside.xcassets; xcodegen generate -q   # before
mv build/art/DraftArt-aside.xcassets build/art/DraftArt.xcassets; xcodegen generate -q   # after
```

The app then shows a colored circle with the first letter for each villager. Check the archive: `xcrun assetutil --info build/Mergevale.xcarchive/Products/Applications/Mergevale.app/Assets.car | grep -c villager-` prints 0. With any other number, do not upload: put the drafts aside and archive again.

```
xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -configuration Release -destination 'generic/platform=iOS' -archivePath build/Mergevale.xcarchive -allowProvisioningUpdates archive
```

`-allowProvisioningUpdates` lets Xcode make the signing profile, so Xcode must be signed in to the team (Xcode, Settings, Accounts). Fallback: in Xcode, scheme Mergevale, destination Any iOS Device (arm64), Product, Archive.

## 4. Upload (Flynn's yes first)

1. `build/ExportOptions.plist`:
   ```xml
   <?xml version="1.0" encoding="UTF-8"?>
   <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
   <plist version="1.0">
   <dict>
       <key>method</key>
       <string>app-store-connect</string>
       <key>destination</key>
       <string>upload</string>
       <key>teamID</key>
       <string>7HGA3RHYGL</string>
       <key>signingStyle</key>
       <string>automatic</string>
   </dict>
   </plist>
   ```
2. `xcodebuild -exportArchive -archivePath build/Mergevale.xcarchive -exportPath build/export -exportOptionsPlist build/ExportOptions.plist -allowProvisioningUpdates`
3. `ITSAppUsesNonExemptEncryption` is false in `project.yml`, so App Store Connect should not ask the export compliance question.
4. Processing took a few minutes for TileStride; the build then shows in TestFlight, iOS Builds.

## 5. Testers

Contact email for the app (Flynn, 2026-12-13): contact@dunewaterstudio.com. Use it for the TestFlight feedback email, the Beta App Review contact, the privacy policy page and the App Store support contact.

App Privacy in App Store Connect stays "Data Not Collected" (the clock request sends no player data); confirm it there only with Flynn's yes. The privacy policy is live at https://www.dunewaterstudio.com/mergevale/privacy/ (published 2026-12-13 with Flynn's yes, site commit `40f2563`); the support page is https://www.dunewaterstudio.com/mergevale/. Changes to either need his yes, and the policy must change before any version with purchases.

Testers (Flynn, 2026-12-13): internal TestFlight only for now. Adding people to a group still needs his yes. The app's web pages (privacy policy, support) go on dunewaterstudio.com, from the `Fkavo6/dunewaterstudio-site` repo, which goes live on every push to `main`.

From Apple's App Store Connect help, read 2026-12-12 (pages "Provide test information", "Invite external testers", "Add internal testers"):

- Internal testers must be App Store Connect users on the team with access to the app, up to 100 per group. The pages mention no review for internal builds.
- External testers are added by email, CSV or a public link (up to 10,000 per app). "The first build you submit requires a full review", so the first external build waits for Beta App Review. The Beta App Description is required.
- UNVERIFIED: whether external testing needs a privacy policy URL. The pages read do not say. If it does, the policy has to be published first, at `https://www.dunewaterstudio.com/mergevale/privacy/`; Mergevale collects no data, so the policy is short.

## 6. What testers try

- Merge up to a top tier piece and send it to the town.
- Build a cottage, fill it, collect its coins, buy and lay road.
- Close the app and come back later: coins have waited in the bubble (10 an hour, up to 30). The Phase 2 check ("place 5 pieces and come back to collect without being told to") is run with testers on the 0.2.0 build (phase 2B).

On the 0.2.0 build (phase 2B), also try:

- Finish the first cottage: the Flour sack arrives on the board. Merge Bakery pieces (Wheat, Flour, Dough, Loaf, Pastry tray) up to a Bakery oven and send it to the town.
- Tap the oven in storage, then a tile that touches a road, to place it. It starts with 1 bread basket and bakes 1 more every 4 hours while it touches a road, up to 2. Tap its bubble to send the baskets to the board.
- Tap a bread basket on the board 4 times: it drops 4 tier 2 pieces of the chain the blueprint needs next (walls, then foundation, then roof).
- Watch the background behind the board and the town: the quarry shows while the blueprint needs a foundation or a roof, the lumberyard otherwise.
- Get the Warehouse blueprint (free after 3 finished cottages, or buy it for 120 coins sooner), fill it with 4 Timber walls, 2 Stone foundations and 1 Roof, and see storage go from 6 to 16. Storage shows one slot per kind of piece with a count.
- Open the Shop and buy a tier 3 or tier 4 piece: it lands on the board, and that piece costs more each time you buy it (a tier 3 piece goes 15, 25, 40). Prices start over the next calendar day.

On the first tester build (after phase 4B), also try:

- Fill a second cottage: the banner says it is being built, and a chip on it counts down from 15 min.
- While that cottage is being built, place the Warehouse and fill it: it shows "Waiting" and starts when the cottage is done.
- Close the app past a build's end and open it again: one banner says what finished, and a finished cottage has coins from the time it finished.
- Finish a third cottage: "Town level 2!" with the Warehouse blueprint and the Flower basket. The level line beside the Town title shows the points to level 3.
- Merge Garden pieces up to a Park bed, send it to town, and tap grass to place it: the points go up by 5 and no banner shows.
- Reach level 3 (or buy the Town Hall at level 2 for 300 coins), fill it with 4 Timber walls, 3 Stone foundations, 2 Roofs and a Park bed, and watch the meadow scene while it needs its Park bed.
- When the Town Hall finishes, two buildings can be built at once. Tap its gift bubble: 25 coins and a bread basket. The next gift comes the next calendar day.
- Open the Shop while a build is about to end and close it after: the finish banner shows when the Shop closes.
- Generator taps are free until the first cottage is finished. Its banner then says energy is on, and a bolt with 100 shows beside the coins.
- Tap generators until energy runs out: "Out of energy. 1 more in ..." shows, and a bread basket still gives pieces. Tap the bolt to see how long until it is full.
- Leave the app closed for a while: energy comes back, 1 every 2 minutes. Reaching a new town level fills it ("Energy refilled.").
- Start over is in Settings (the gear at the top right of the board, from 0.5.0); it still asks before starting over.
- Run out of energy, or put the last part into a second cottage: a card asks about notes. Yes shows the system prompt; Not now does not ask again, also after Start over.
- With notes allowed, start a build or spend some energy and leave the app: a note says "Cottage is finished." or "Energy is full." at about the right time. Open the app: leftover notes are gone.
- Clock check, in this order: open 0.4.0 once with the clock on automatic (the very first launch has no saved game time, so it takes the phone's clock as it is). Then, online, push the phone's clock a few hours forward and open the app: builds and energy do not jump. Then restart the phone with the clock still pushed forward, wait until a page loads in Safari, and open the app: they still do not jump. Set the clock back to automatic afterwards. If builds did jump, game time stays ahead until real time catches up, and only deleting the app resets it. In Console (the phone selected, subsystem com.dunewaterstudio.mergevale), the line "Restart id readable: true" or "false" shows at launch. Known gap: opening the app before the network is up after a restart (within about 4 seconds) counts as offline and lets a pushed clock in.
- Right after a restart, tap a generator at once: "Checking the time. Try again in a moment." may show for a moment, then taps work.

On the 0.5.0 build (phase 5A), also try:

- Tap a generator: the piece arcs to its cell and the generator squashes. Merge two pieces: they pull together and the new one pops with a sparkle, bigger for higher tiers. Each has its sound, and a merge to tier 5 or 6 a stronger tap.
- Tap a generator with no energy or a full board: it shakes once, with a soft warning buzz.
- Send a top tier piece to the town: it flies toward the Town tab, which shows a number until you open it.
- Collect a cottage's coins: they fly to the coin count, which rolls up. Watch a build finish on the Town tab: a dust puff.
- Reach a new town level: a card with the level and what it brought, and confetti; Continue closes it, and the energy count on the board pulses the next time you open it.
- Leave the board alone for 10 seconds: two pieces that can merge wiggle once.
- The gear opens Settings: Sound effects, Haptics, notes, Start over. Turn each switch off and check it stays off after closing the app. The phone's silent switch mutes the game, and music from another app keeps playing.
- Turn on Reduce Motion (Settings, Accessibility, Motion): pieces fade instead of flying, nothing shakes or wiggles, the level card has no confetti.

On the 0.6.0 build (phase 5B), also try:

- Start over from Settings: the arrival scene plays, then Tansy shows the first steps with a pointing hand until the first cottage is finished. Other taps work all the time.
- Order cards above the board: make the piece, tap Hand over. The piece flies to the card, coins fly to the count, and the next card slides in. Tap a card anywhere else: the villager says what it is for.
- The Goal card says what to do next. Tap it: the whole poster opens, with a tick for each line that is true.
- Scenes play when something happens in the town. Tap to go on, or Skip. Each plays once. The bell sounds when the Town Hall is finished.
- A town from an older build opens with one short welcome back scene, no tutorial, and keeps everything.
- Turn on Reduce Motion: scenes hold still, lines crossfade, a handed over piece fades out, the hand holds still.
- VoiceOver: each line is read with the speaker's name; an order card reads who, their line, what it pays and whether the piece is there.

## Run log

2026-12-18 (archive and upload of 0.6.0 (1), branch `main`, commit `e3a308c`, with Flynn's yes):
- Preflight: core 330 tests, 0 failures (run again this session); app tests not rerun because no file under `App`, `AppTests`, `Packages` or `project.yml` changed since the last full run (552, 0 failures, 5B-16, at `dfbc300`); Release compile check passed (bundle ID `com.dunewaterstudio.mergevale`, 0.6.0 (1), `CFBundleIconName` AppIcon, `MinimumOSVersion` 17.0, `ITSAppUsesNonExemptEncryption` false, `PrivacyInfo.xcprivacy` and `Assets.car` in the app); app icon `hasAlpha: no`; compliance scan shows the same code findings as the 5A and 5B-16 runs (no critical in the code scan; the 2 known highs, the 3 known mediums).
- The draft art was moved aside (`build/art/DraftArt-aside.xcassets`, then `xcodegen generate -q`) before archiving. Archive with `-allowProvisioningUpdates`: `** ARCHIVE SUCCEEDED **`, `build/Mergevale.xcarchive`, 0.6.0 (1), team 7HGA3RHYGL, signed "Apple Development: Flynn Kavanaugh". The `villager-` check of section 3 on the archive printed 0. The 0.5.0 (1) archive was moved to `build/Mergevale-0.5.0.xcarchive`. Log in `build/archive-0.6.0-1.log`.
- `xcodebuild -exportArchive ... -allowProvisioningUpdates` with `build/ExportOptions.plist` (section 4): `Upload succeeded`, `** EXPORT SUCCEEDED **`. Log in `build/upload-0.6.0-1.log`. Processing and the TestFlight listing not checked (unattended session, no signed in App Store Connect page); no testers added.
- The draft art was put back afterward (`build/art/DraftArt.xcassets`, `xcodegen generate -q`).
- Next for Flynn: when builds 0.5.0 (1) and 0.6.0 (1) show in TestFlight, add himself as an internal tester and run the phone checks under "On the 0.5.0 build" and "On the 0.6.0 build" in section 6. The 0.6.0 build shows colored circles with letters for the villagers until he approves the art drafts.

2026-12-18 (branch `phase-5b`, 0.6.0 (1), not archived):
- Core 330 tests and app 552 tests, 0 failures, on the spare iPhone 17e simulator (E4EC7AA6).
- Walkthrough on the spare iPhone 17e from a fresh install and from four seeded saves, at three text sizes, with Reduce Motion off and on (phase 5B plan, Task 16), from still pictures. Seen: the arrival, the tutorial on both tabs, a delivery with its coins, the first loaf, Otto's scene before the notes card, the bell, the closing scene, the poster, the Shop with Len, a version 6 save opening with the welcome back scene and no tutorial, the Start over question, collected coins flying to the count, and the idle wiggle once 10 s after a touch and not after a tab trip. At the largest size tried (accessibility extra large) every line of the arrival and the ending is whole.
- One more pass without the draft art: letters in circles, the daytime scene and a plain poster, nothing missing. The archive check above was tried both ways on a Debug build: 48 with the drafts in, 0 without.
- Compliance scan (rule pack v2.5.1): 0 critical, and the same 2 high and 3 medium findings as the 5A run.
- The tack on the poster stretches into an oval at large text sizes. The Town tab's "One blueprint at a time" line (older than 5B) fills its box at three lines. Both are left for 5C.
- Not checked: sounds by ear, haptics, VoiceOver itself (the labels were read from the UI test's element tree, which also lists views the code hides from VoiceOver), the scenes' slow pan and the crossfade with Reduce Motion (stills cannot show them), iOS 17, a real phone.

2026-12-18 (archive and upload of 0.5.0 (1), branch `main`, commit `38abffb`, with Flynn's yes):
- Preflight: core 282 tests, 0 failures (run again this session); app tests not rerun because no file under `App`, `AppTests`, `Packages` or `project.yml` changed since the last full run (469, 0 failures, 5A-17); Release compile check passed (bundle ID `com.dunewaterstudio.mergevale`, 0.5.0 (1), `CFBundleIconName` AppIcon, `MinimumOSVersion` 17.0, `ITSAppUsesNonExemptEncryption` false, `PrivacyInfo.xcprivacy` and `Assets.car` in the app); app icon `hasAlpha: no`; compliance scan shows the same findings as the 5A run (no critical; the 2 known highs, the 3 known mediums).
- Archive with `-allowProvisioningUpdates`: `** ARCHIVE SUCCEEDED **`, `build/Mergevale.xcarchive`, 0.5.0 (1), team 7HGA3RHYGL, signed "Apple Development: Flynn Kavanaugh". The 0.4.0 (1) archive was moved to `build/Mergevale-0.4.0.xcarchive`. Log in `build/archive-0.5.0-1.log`.
- `xcodebuild -exportArchive ... -allowProvisioningUpdates` with `build/ExportOptions.plist` (section 4): `Upload succeeded`, `** EXPORT SUCCEEDED **`. Log in `build/upload-0.5.0-1.log`. Processing and the TestFlight listing not checked (the session was unattended and had no signed in App Store Connect page); no testers added.
- Next for Flynn: when build 1 of 0.5.0 shows in TestFlight, add himself as an internal tester and run the phone checks listed under "On the 0.5.0 build" in section 6.

2026-12-14 (branch `phase-5a`, 0.5.0 (1), not archived):
- Core 282 tests and app 469 tests, 0 failures, on the spare iPhone 17e simulator (E4EC7AA6).
- The owner's backup (phase 1 board) still decodes with the 5A core, with energy off.
- Compliance scan (rule pack v2.5.1): 0 critical. 2 high: the known missing privacy policy reference in the app's sources (the policy is live on the studio site), and "On-Demand Resources", which points at a build data file in `.build/dd-release`, not at the app. 3 medium: a fixed size icon in the Settings sheet, haptics (flagged from a dSYM file), and the 2026 age rating questions in App Store Connect.
- A throwaway UI test (not committed) drove the walkthrough on the spare iPhone 17e with screen recordings, from a fresh install and from a seeded save. Seen: a new piece arcs from the generator to its cell; a tap merge pulls the two pieces together, then the new piece pops with sparkles (frame by frame, the new piece never shows before the motion starts, but for one frame, about 17 ms, both old pieces disappear before the pull begins); a drag merge pops; a refused tap moves the generator for about a third of a second and shows "Out of energy. 1 more in 59 s."; Send to town flies a copy down and to the right, and the Town tab shows 1 until it is opened; collected coins fly up to the count, which reads 20; a cottage finishing on the Town tab settles in with a dust puff and "Cottage finished!"; the level card shows Town level 2 with its three lines and confetti, ignores a tap 0.37 s after it opens, closes on Continue, and the "Town level 2!" banner follows; the energy count pulses about 0.4 s after the Board tab opens; the idle wiggle plays once about 10 s after the board shows and once more 10 s after a touch, then not again for 15 s.
- Settings: Sound effects and Haptics switches, no Music switch, Turn on notes, Start over. Sound effects turned off stays off after quitting the app. Close and a swipe down both close the sheet. Turn on notes shows the system prompt; after Don't Allow the row reads Notification settings, and Mergevale's page in the Settings app shows Notifications Off. Start over asks first (on iOS 27 the question is a popover with no Cancel button; a tap outside it cancels), and confirming closes the sheet and starts a new game.
- Reduce Motion on: new pieces fade in at their cell; merges fade in with no pull, pop or sparkle; a sent piece fades where it was and the Town tab still shows 1; coins change with no flight; the finished cottage fades in with no dust puff; the level card has no confetti; no idle wiggle came in 30 s; generator taps do not squash, a refused tap does not shake, and the energy count does not pulse when the Board opens.
- Text at xxxLarge and at the largest accessibility size: the header stays whole, the Settings sheet fits at half height (its text stops growing at xxxLarge), and the level card shows whole with Continue reachable.
- Not checked: sound by ear and haptics (they need a real phone), the press shrink on buttons, a Shop buy (not tried), VoiceOver itself (the UI test's element tree also lists views the code hides from VoiceOver, so it cannot stand in), the notes card on a first refusal (it did not open because Turn on notes in Settings had already been used, which by design keeps the card from asking), and iOS 17.

2026-12-13 (upload of 0.4.0 (1), with Flynn's yes):
- `xcodebuild -exportArchive ... -allowProvisioningUpdates` with `build/ExportOptions.plist` on the archive of `5823df6`: `Upload succeeded`, `** EXPORT SUCCEEDED **`. Log in `build/upload-0.4.0-1.log`. Processing not checked yet (App Store Connect signed out in Chrome).

2026-12-13 (archive of 0.4.0 (1), branch `phase-4b`, not uploaded):
- Archive without `-allowProvisioningUpdates`: `** ARCHIVE SUCCEEDED **`, `build/Mergevale.xcarchive` from commit `5823df6`, 0.4.0 (1), signed "Apple Development", holds `PrivacyInfo.xcprivacy` and `Assets.car`. The 0.3.0 (1) archive was moved to `build/Mergevale-0.3.0.xcarchive`. If code changes before the upload, archive again.

2026-12-13 (upload of 0.3.0 (1)):

- Flynn created the App Store Connect record (Mergevale, iOS, shows "1.0 Prepare for Submission").
- `xcodebuild -exportArchive ... -allowProvisioningUpdates` with `build/ExportOptions.plist` (section 4): `Upload succeeded`, `** EXPORT SUCCEEDED **`. Log in `build/upload-0.3.0-1.log`.
- Checked later the same day: App Information shows SKU `mergevale` and English (U.S.); TestFlight shows build 1 of 0.3.0 "Ready to Submit", expires in 90 days, no groups or testers.

2026-12-12 (branch `phase-3b`, 0.3.0 (1), not uploaded):

- Core 248 tests and app 206 tests, 0 failures, on the iPhone 17e simulator (after the final review's fixes and a save test for storage one over its size).
- A throwaway UI test (not committed) ran 9 scenarios from seeded saves on a spare iPhone 17e, all passing: level 2 on opening with its banner and the Flower basket; a Park bed placed as decor (points 6 to 11, no banner); a Park bed reaching level 3 and the Build menu offering the Town Hall; the Park bed finishing the Town Hall's parts ("Ready in 4 h", meadow scene); a Town Hall that finished while the app was closed (second builder, gift bubble, "Gift: 25 coins and a bread basket.", the basket on the board); two builds counting down at once; news held under the Shop and under the Build menu; a 3A save telling "Town level 2! The Flower basket has arrived." once and nothing on the next launch. The visual scenarios also ran at xxxLarge and the largest accessibility text size. The level line first sat under the Town title and made town tiles 42 points at xxxLarge and up; it now sits beside the title and the tiles are 44 points at all three sizes. A three line banner shows whole over the top of the board, storage with all 5 kinds stays one row, and the Build menu shows three blueprints.
- The owner's backup (phase 1 board) decodes with the 3B core as version 5 with its board unchanged, and its first catch-up finds nothing. Nothing was installed on the iPhone 17 simulator.
- Release compile check passed: 0.3.0 (1), bundle ID, `CFBundleIconName` AppIcon, `MinimumOSVersion` 17.0, `ITSAppUsesNonExemptEncryption` false, `PrivacyInfo.xcprivacy` and `Assets.car` in the 4.5 MB app. App icon `hasAlpha: no`.
- Archive without `-allowProvisioningUpdates`: `** ARCHIVE SUCCEEDED **`, `build/Mergevale.xcarchive` from commit `4c7e764` (first from `b1a87f2`, archived again after the final review's fixes), 0.3.0 (1), team 7HGA3RHYGL, signed "Apple Development" with "iOS Team Provisioning Profile: *". The 0.2.0 (1) archive was moved to `build/Mergevale-0.2.0.xcarchive`. If code changes before the upload, archive again.
- Compliance scan (rule pack v2.5.1): 0 critical, 2 high. One is the missing privacy policy (known). The other, "On-Demand Resources in use", points at a build data file in `.build/dd-release`, not at the app; the app uses no On-Demand Resources.

2026-12-12 (branch `phase-2b`, 0.2.0 (1), not uploaded):

- Core 157 tests and app 129 tests, 0 failures, on the iPhone 17e simulator.
- A throwaway UI test (not committed) played the 2B loop on the iPhone 17e from a seeded save and passed: the first cottage brings the Flour sack, the oven goes from storage next to the road, its basket goes to the board and gives 4 pieces, a Brick goes from 15 to 25 coins, the Warehouse is bought, placed and built and storage reads 16, and the scene goes quarry, lumberyard, quarry, lumberyard. Board, Town and Shop screens were checked at the large, xxxLarge and largest accessibility text sizes: town tiles stay 44 points, storage stays one row, shop buttons drop under the name at the large sizes.
- The owner's iPhone 17 simulator save (phase 1 format, backed up first) loaded with its board unchanged and the Clay pit added; the file was not rewritten.
- Archive without `-allowProvisioningUpdates`: `** ARCHIVE SUCCEEDED **`, `build/Mergevale.xcarchive` from commit `96f369c`, 0.2.0 (1), team 7HGA3RHYGL, signed "Apple Development" with "iOS Team Provisioning Profile: *", holds `PrivacyInfo.xcprivacy` and `Assets.car`. The old 0.1.0 (1) archive was moved to `build/Mergevale-0.1.0.xcarchive`. If code changes before the upload, archive again.
- Compliance scan (rule pack v2.5.1): 0 critical in the code scan. The dated legal deadlines it lists apply to all apps; this one has no AI features, no accounts, no network and collects no data.

2026-12-12 (branch `phase-2a-town`, before any archive):

- Core 84 tests and app 70 tests, 0 failures, on the iPhone 17e simulator.
- Release compile check passed. The built app (3.1 MB) shows bundle ID `com.dunewaterstudio.mergevale`, 0.1.0 (1), `CFBundleIconName` AppIcon, `MinimumOSVersion` 17.0, `ITSAppUsesNonExemptEncryption` false, and holds `PrivacyInfo.xcprivacy` and `Assets.car` with the icon.
- App icon `AppIcon.png`, 1024 by 1024, `hasAlpha: no`.
- Archive without `-allowProvisioningUpdates`, so nothing changed in the developer account: `** ARCHIVE SUCCEEDED **`, `build/Mergevale.xcarchive` from commit `d26cb59` (archived again from `29fc852` after the icon's full-quality re-export), 0.1.0 (1), team 7HGA3RHYGL, signed "Apple Development" with the wildcard profile "iOS Team Provisioning Profile: *" (like TileStride's first archive). The upload re-signs for distribution, which needs step 0 and `-allowProvisioningUpdates`. If code changes before the upload, archive again.
- Compliance scan (rule pack v2.5.1): 0 critical. Open: no privacy policy (needed for the App Store, possibly for external testers), the "No road" badge's signpost uses a fixed 10 point size inside the art (like the coin bubble's number), no haptics, and the age rating questions (answered in App Store Connect before the App Store submission).
