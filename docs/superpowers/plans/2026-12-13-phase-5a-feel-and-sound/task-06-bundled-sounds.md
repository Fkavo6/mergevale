### Task 6: Bundled sounds

**Files:**
- Create: `App/Feel/SoundName.swift`
- Create: `App/Resources/Sounds/` with 14 sound files: `generator-tap.caf`, `merge-2.caf`, `merge-3.caf`, `merge-4.caf`, `merge-5.caf`, `merge-6.caf`, `refused.caf`, `send-to-town.caf`, `coins.caf`, `building-finished.caf`, `new-level.caf`, `button.caf`, `sheet-open.caf`, `sheet-close.caf`
- Create: in the same folder, the four renamed license files from D16 (`Kenney-InterfaceSounds-License.txt`, `Kenney-UIAudio-License.txt`, `Kenney-ImpactSounds-License.txt`, `Kenney-MusicJingles-License.txt`) and `SOURCES.md`
- Modify: `project.yml:26-29` (the App source `excludes` list)
- Modify: `App/Resources/PrivacyInfo.xcprivacy:7-8` (the last two lines of the comment at lines 3-8; nothing else)
- Test: `AppTests/BundledSoundsTests.swift`

- [ ] **Step 1: Write the failing tests**

Create `AppTests/BundledSoundsTests.swift`:

```swift
import AVFoundation
import XCTest
@testable import Mergevale

/// The sound effects really are inside the app (phase 5 spec section 4.3), with the Kenney license texts beside them.
/// These run in the app (hosted tests), so `Bundle.main` is the app. A name that fails here would be a silent tap.
@MainActor
final class BundledSoundsTests: XCTestCase {
    /// The bundled file for `sound`, failing the test when it is missing.
    private func bundledURL(_ sound: SoundName, file: StaticString = #filePath, line: UInt = #line) throws -> URL {
        try XCTUnwrap(
            Bundle.main.url(forResource: sound.rawValue, withExtension: SoundName.fileExtension),
            "Missing sound: \(sound.rawValue).\(SoundName.fileExtension)",
            file: file,
            line: line
        )
    }

    func testEverySoundIsBundled() {
        for sound in SoundName.allCases {
            XCTAssertNotNil(
                Bundle.main.url(forResource: sound.rawValue, withExtension: "caf"),
                "Missing sound: \(sound.rawValue).caf"
            )
        }
    }

    func testEverySoundOpensAndIsShort() throws {
        for sound in SoundName.allCases {
            let player = try AVAudioPlayer(contentsOf: bundledURL(sound))
            XCTAssertGreaterThan(player.duration, 0.05, "\(sound.rawValue) is too short to hear")
            XCTAssertLessThan(player.duration, 2, "\(sound.rawValue) is longer than a sound effect should be")
        }
    }

    /// Raising the pitch by n semitones with `asetrate` also shortens the file by 2^(n/12), so each merge file's length
    /// against merge-2 shows its pitch step (decision D14: +0, +2, +4, +5, +7 semitones).
    func testEachMergeSoundIsPitchedUpByItsStep() throws {
        let base = try AVAudioPlayer(contentsOf: bundledURL(.merge2)).duration
        let steps: [(sound: SoundName, semitones: Double)] = [(.merge3, 2), (.merge4, 4), (.merge5, 5), (.merge6, 7)]
        for step in steps {
            let duration = try AVAudioPlayer(contentsOf: bundledURL(step.sound)).duration
            XCTAssertEqual(duration / base, pow(2, -step.semitones / 12), accuracy: 0.02, step.sound.rawValue)
        }
    }

    func testEachMergeTierHasItsOwnSound() {
        XCTAssertEqual(SoundName.merge(tier: 2), .merge2)
        XCTAssertEqual(SoundName.merge(tier: 3), .merge3)
        XCTAssertEqual(SoundName.merge(tier: 4), .merge4)
        XCTAssertEqual(SoundName.merge(tier: 5), .merge5)
        XCTAssertEqual(SoundName.merge(tier: 6), .merge6)
    }

    func testMergeTiersOutsideTwoToSixUseTheNearestSound() {
        XCTAssertEqual(SoundName.merge(tier: 1), .merge2)
        XCTAssertEqual(SoundName.merge(tier: 0), .merge2)
        XCTAssertEqual(SoundName.merge(tier: 7), .merge6)
        XCTAssertEqual(SoundName.merge(tier: 40), .merge6)
    }

    func testTheFileNamesMatchTheSoundList() {
        XCTAssertEqual(SoundName.allCases.map(\.rawValue), [
            "generator-tap", "merge-2", "merge-3", "merge-4", "merge-5", "merge-6", "refused", "send-to-town", "coins",
            "building-finished", "new-level", "button", "sheet-open", "sheet-close",
        ])
    }

    func testTheFourKenneyLicensesAreBundled() {
        let names = [
            "Kenney-InterfaceSounds-License",
            "Kenney-ImpactSounds-License",
            "Kenney-MusicJingles-License",
            "Kenney-UIAudio-License",
        ]
        for name in names {
            XCTAssertNotNil(Bundle.main.url(forResource: name, withExtension: "txt"), "Missing license: \(name).txt")
        }
    }
}
```

- [ ] **Step 2: Run the tests and see them fail to build**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/BundledSoundsTests 2>&1 | tail -30
```

Expected: `Cannot find type 'SoundName' in scope`, `Testing cancelled because the build failed.`, `** TEST FAILED **`.

- [ ] **Step 3: Write SoundName**

Create `App/Feel/SoundName.swift`. It needs no imports.

```swift
/// Every sound effect the game plays (phase 5 spec section 4.3). The raw value is the file name in
/// `App/Resources/Sounds`, bundled at the app's top level; `SOURCES.md` there says which Kenney file each one came from.
enum SoundName: String, CaseIterable, Sendable {
    /// A generator or basket hands out a piece.
    case generatorTap = "generator-tap"
    /// A merge into tier 2, the lowest pitch. Each higher tier is a few semitones higher (decision D14).
    case merge2 = "merge-2"
    /// A merge into tier 3, 2 semitones above merge-2.
    case merge3 = "merge-3"
    /// A merge into tier 4, 4 semitones above merge-2.
    case merge4 = "merge-4"
    /// A merge into tier 5, 5 semitones above merge-2.
    case merge5 = "merge-5"
    /// A merge into tier 6, 7 semitones above merge-2.
    case merge6 = "merge-6"
    /// A generator tap the game refused (board full, out of energy, or the clock is checking the time).
    case refused
    /// A top piece leaves the board for the town.
    case sendToTown = "send-to-town"
    /// Coins collected from a cottage or the Town Hall's gift.
    case coins
    /// A building is finished.
    case buildingFinished = "building-finished"
    /// The new town level card opens.
    case newLevel = "new-level"
    /// A button press.
    case button
    /// A sheet opens.
    case sheetOpen = "sheet-open"
    /// A sheet closes.
    case sheetClose = "sheet-close"

    /// The file type of every sound: Core Audio files (IMA4, mono, 44.1 kHz), which iOS plays without decoding Ogg.
    static let fileExtension = "caf"

    /// The merge sound for a new piece of `tier`, rising with the tier (phase 5 spec section 4.3). Tiers below 2 use
    /// merge-2 and tiers above 6 use merge-6, so a longer chain later still plays a sound.
    static func merge(tier: Int) -> SoundName {
        switch min(max(tier, 2), 6) {
        case 2: return .merge2
        case 3: return .merge3
        case 4: return .merge4
        case 5: return .merge5
        default: return .merge6
        }
    }
}
```

- [ ] **Step 4: Run the tests and see the bundle checks fail**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/BundledSoundsTests 2>&1 | tail -30
```

Expected: the build succeeds and 4 of the 7 tests fail. Under "Failing tests:" the tail lists:
- `BundledSoundsTests.testEachMergeSoundIsPitchedUpByItsStep()` once
- `BundledSoundsTests.testEverySoundIsBundled()` 14 times, one per missing sound, such as "Missing sound: generator-tap.caf"
- `BundledSoundsTests.testEverySoundOpensAndIsShort()` once
- `BundledSoundsTests.testTheFourKenneyLicensesAreBundled()` 4 times

Then it prints `** TEST FAILED **`. The three SoundName tests pass: testEachMergeTierHasItsOwnSound, testMergeTiersOutsideTwoToSixUseTheNearestSound and testTheFileNamesMatchTheSoundList.

- [ ] **Step 5: Download the four Kenney packs**

The four zips were downloaded on 2026-12-13 and saved in `build/kenney-5a/` (interface-sounds.zip 834536 bytes, ui-audio.zip 411949, impact-sounds.zip 800850, music-jingles.zip 1239525). If `ls -l build/kenney-5a/*.zip` shows all four at those sizes, skip this step's download and go to Step 6. Otherwise download them. Downloads are untrusted data. They go into `build/kenney-5a/` in the repo: `build/` is gitignored and is not under `App/`, so nothing there is committed or bundled. Each pack is unzipped into its own new folder, and nothing from them is run.

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && mkdir -p build/kenney-5a && cd build/kenney-5a && for pack in interface-sounds ui-audio impact-sounds music-jingles; do
  curl -fsS -c jar.txt -b jar.txt -o /dev/null "https://kenney.nl/assets/$pack" &&
  hex="$(printf 'assets/%s' "$pack" | xxd -p | tr -d '\n')" &&
  url="$(curl -fsS -c jar.txt -b jar.txt "https://kenney.nl/download-link/$hex" | python3 -I -c 'import json, sys; print(json.load(sys.stdin)["url"])')" &&
  curl -fsSL -o "$pack.zip" "$url" || echo "FAILED: $pack"
done; ls -l *.zip
```

Expected: no `FAILED:` line, and four zips. The sizes seen on 2026-12-13 were 834536 bytes for interface-sounds, 411949 for ui-audio, 800850 for impact-sounds and 1239525 for music-jingles. A different size is fine if Step 6 passes.

If any `FAILED:` line or `403` shows, do not change curl's user agent or headers to get past it. Stop and ask Flynn to download the four packs in his browser from these pages:
- https://kenney.nl/assets/interface-sounds
- https://kenney.nl/assets/ui-audio
- https://kenney.nl/assets/impact-sounds
- https://kenney.nl/assets/music-jingles

He saves each zip into `/Users/flynnkavanaugh/Documents/GitHub/mergevale/build/kenney-5a/` under the names `interface-sounds.zip`, `ui-audio.zip`, `impact-sounds.zip` and `music-jingles.zip`. Then go on to Step 6.

- [ ] **Step 6: Check and unzip the packs**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/kenney-5a && for pack in interface-sounds ui-audio impact-sounds music-jingles; do
  unzip -tq "$pack.zip" && mkdir -p "$pack" && unzip -oq "$pack.zip" -d "$pack" || echo "BAD ZIP: $pack"
done; ls */License.txt "music-jingles/Audio/Pizzicato jingles/jingles_PIZZI04.ogg" interface-sounds/Audio/pluck_002.ogg ui-audio/Audio/click3.ogg impact-sounds/Audio/impactMetal_light_001.ogg
```

Expected:
- four lines of the form `No errors detected in compressed data of interface-sounds.zip.`
- no `BAD ZIP:` line
- the `ls` lists the four `License.txt` files and the four sample .ogg files with no "No such file" error

On a `BAD ZIP:` line, ask Flynn to download that pack again (fallback in Step 5).

- [ ] **Step 7: Convert the sounds and copy the licenses**

This is one command, so the shell variables carry through. It makes 14 IMA4 mono 44.1 kHz .caf files. merge-3 to merge-6 are raised 2, 4, 5 and 7 semitones (rate 2^(n/12)). The four license files are copied under their D16 names.

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && command -v ffmpeg afconvert && W=build/kenney-5a && OUT=App/Resources/Sounds && mkdir -p "$OUT" && while IFS='|' read -r name source rate; do
  if [ "$rate" = "1" ]; then
    ffmpeg -v error -y -i "$W/$source" -ac 1 -ar 44100 -c:a pcm_s16le "$W/tmp.wav"
  else
    ffmpeg -v error -y -i "$W/$source" -af "asetrate=44100*$rate,aresample=44100" -ac 1 -ar 44100 -c:a pcm_s16le "$W/tmp.wav"
  fi
  afconvert -f caff -d ima4 "$W/tmp.wav" "$OUT/$name.caf"
done <<'LIST'
generator-tap|interface-sounds/Audio/drop_002.ogg|1
merge-2|interface-sounds/Audio/pluck_002.ogg|1
merge-3|interface-sounds/Audio/pluck_002.ogg|1.122462
merge-4|interface-sounds/Audio/pluck_002.ogg|1.259921
merge-5|interface-sounds/Audio/pluck_002.ogg|1.334840
merge-6|interface-sounds/Audio/pluck_002.ogg|1.498307
refused|interface-sounds/Audio/error_004.ogg|1
send-to-town|interface-sounds/Audio/maximize_006.ogg|1
coins|impact-sounds/Audio/impactMetal_light_001.ogg|1
building-finished|music-jingles/Audio/Pizzicato jingles/jingles_PIZZI04.ogg|1
new-level|music-jingles/Audio/Pizzicato jingles/jingles_PIZZI07.ogg|1
button|ui-audio/Audio/click3.ogg|1
sheet-open|interface-sounds/Audio/open_002.ogg|1
sheet-close|interface-sounds/Audio/close_002.ogg|1
LIST
cp "$W/interface-sounds/License.txt" "$OUT/Kenney-InterfaceSounds-License.txt" && cp "$W/ui-audio/License.txt" "$OUT/Kenney-UIAudio-License.txt" && cp "$W/impact-sounds/License.txt" "$OUT/Kenney-ImpactSounds-License.txt" && cp "$W/music-jingles/License.txt" "$OUT/Kenney-MusicJingles-License.txt" && ls "$OUT" | wc -l && du -ch "$OUT"/*.caf | tail -1 && afinfo "$OUT/new-level.caf" | grep -E "Data format|estimated duration"
```

Expected:
- the paths `/opt/homebrew/bin/ffmpeg` and `/usr/bin/afconvert`
- no ffmpeg or afconvert error
- `18` (14 .caf plus 4 .txt)
- `176K	total`
- for new-level, `1 ch, 44100 Hz, ima4` and an estimated duration of about 1.32 sec

- [ ] **Step 8: Write SOURCES.md**

Create `App/Resources/Sounds/SOURCES.md`. ffprobe on 2026-12-13 confirmed what it says: every original is Ogg Vorbis at 44.1 kHz; maximize_006, open_002 and close_002 are mono and the other seven are stereo. If Step 5 ran on a later day, change "2026-12-13" in the first line under "The files" to that day.

```markdown
# Where the sounds came from

Every sound effect in this folder comes from one of Kenney's free sound packs, released under Creative Commons Zero
(CC0 1.0, https://creativecommons.org/publicdomain/zero/1.0/): commercial use is allowed and no credit is needed. Each
pack's own license text is kept here, renamed so the four files do not collide at the top of the app bundle:

- Kenney-InterfaceSounds-License.txt: Interface Sounds 1.0, https://kenney.nl/assets/interface-sounds
- Kenney-UIAudio-License.txt: UI Audio (its license text calls it "UI SFX Set"), https://kenney.nl/assets/ui-audio
- Kenney-ImpactSounds-License.txt: Impact Sounds 1.0, https://kenney.nl/assets/impact-sounds
- Kenney-MusicJingles-License.txt: Music Jingles, https://kenney.nl/assets/music-jingles

The game does not use the Kenney logo and does not suggest that Kenney endorses it (phase 5 spec section 9.3).

## The files

Downloaded from kenney.nl on 2026-12-13. Every original is an Ogg Vorbis file at 44.1 kHz, which iOS does not play, so
each one was changed the same way: mixed down to mono (all but the three marked "already mono" were stereo), kept at
44.1 kHz, and saved as an IMA4 Core Audio file (.caf). The merge files were also raised in pitch with ffmpeg's asetrate
filter, which plays the sound faster and so also makes it shorter by the same factor.

- generator-tap.caf: Interface Sounds, Audio/drop_002.ogg
- merge-2.caf: Interface Sounds, Audio/pluck_002.ogg, pitch unchanged
- merge-3.caf: Interface Sounds, Audio/pluck_002.ogg, raised 2 semitones (rate times 1.122462)
- merge-4.caf: Interface Sounds, Audio/pluck_002.ogg, raised 4 semitones (rate times 1.259921)
- merge-5.caf: Interface Sounds, Audio/pluck_002.ogg, raised 5 semitones (rate times 1.334840)
- merge-6.caf: Interface Sounds, Audio/pluck_002.ogg, raised 7 semitones (rate times 1.498307)
- refused.caf: Interface Sounds, Audio/error_004.ogg
- send-to-town.caf: Interface Sounds, Audio/maximize_006.ogg (already mono)
- coins.caf: Impact Sounds, Audio/impactMetal_light_001.ogg
- building-finished.caf: Music Jingles, Audio/Pizzicato jingles/jingles_PIZZI04.ogg
- new-level.caf: Music Jingles, Audio/Pizzicato jingles/jingles_PIZZI07.ogg
- button.caf: UI Audio, Audio/click3.ogg
- sheet-open.caf: Interface Sounds, Audio/open_002.ogg (already mono)
- sheet-close.caf: Interface Sounds, Audio/close_002.ogg (already mono)

The sounds were picked by file name and length, not by ear. A listening pass on the phone may swap some; any swap
updates this list.

## How each file was made

    ffmpeg -v error -y -i <original>.ogg -ac 1 -ar 44100 -c:a pcm_s16le tmp.wav
    afconvert -f caff -d ima4 tmp.wav <name>.caf

For merge-3 to merge-6, the ffmpeg line also has `-af "asetrate=44100*<rate>,aresample=44100"` with the rate listed
above (2 to the power of semitones / 12).

This file stays in the repo and is left out of the app (`project.yml` excludes it); the .caf and license files are
bundled.
```

- [ ] **Step 9: Keep SOURCES.md out of the app, and list the switches in the privacy comment**

In `project.yml`, replace lines 26-29:

```yaml
    sources:
      - path: App
        excludes:
          - Info.plist
```

with:

```yaml
    sources:
      - path: App
        excludes:
          - Info.plist
          # Where each sound came from: kept beside the sounds in the repo, left out of the app.
          - Resources/Sounds/SOURCES.md
```

In `App/Resources/PrivacyInfo.xcprivacy`, replace lines 7-8 (only the comment changes; no new reason, since PrivacyManifestTests asserts exactly `["CA92.1"]`):

```xml
     and timers), and it keeps its last readings and the notes card's answer in the app's own settings (UserDefaults,
     reason CA92.1: read and written only by the app). -->
```

with:

```xml
     and timers), and it keeps its last readings, the notes card's answer and the Settings sheet's sound effects, music and
     haptics switches in the app's own settings (UserDefaults, reason CA92.1: read and written only by the app). -->
```

- [ ] **Step 10: Regenerate, check the bundle list, and run the tests**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && grep -c '\.caf in Resources' Mergevale.xcodeproj/project.pbxproj; grep -c 'License.txt in Resources' Mergevale.xcodeproj/project.pbxproj; grep -c 'SOURCES.md' Mergevale.xcodeproj/project.pbxproj
```

Expected: `28`, `8` and `0`. Each bundled file appears twice in the project (its build file and the Resources phase), so this means 14 sounds and 4 licenses are in the app and SOURCES.md is not.

Then run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/BundledSoundsTests -only-testing:MergevaleTests/PrivacyManifestTests 2>&1 | tail -30
```

Expected: `** TEST SUCCEEDED **`, with 10 tests run: BundledSoundsTests 7 and PrivacyManifestTests 3.

- [ ] **Step 11: Commit**

The four packs in `build/kenney-5a/` stay out of git (`build/` is ignored). `App/Info.plist` and `Mergevale.xcodeproj` are not staged.

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/SoundName.swift AppTests/BundledSoundsTests.swift project.yml App/Resources/PrivacyInfo.xcprivacy App/Resources/Sounds/SOURCES.md App/Resources/Sounds/Kenney-InterfaceSounds-License.txt App/Resources/Sounds/Kenney-UIAudio-License.txt App/Resources/Sounds/Kenney-ImpactSounds-License.txt App/Resources/Sounds/Kenney-MusicJingles-License.txt App/Resources/Sounds/generator-tap.caf App/Resources/Sounds/merge-2.caf App/Resources/Sounds/merge-3.caf App/Resources/Sounds/merge-4.caf App/Resources/Sounds/merge-5.caf App/Resources/Sounds/merge-6.caf App/Resources/Sounds/refused.caf App/Resources/Sounds/send-to-town.caf App/Resources/Sounds/coins.caf App/Resources/Sounds/building-finished.caf App/Resources/Sounds/new-level.caf App/Resources/Sounds/button.caf App/Resources/Sounds/sheet-open.caf App/Resources/Sounds/sheet-close.caf && git status --short && git commit -m "App: the Kenney CC0 sounds (14 effects, rising merge pitches) with their licenses and sources" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

Expected: `git status --short` shows exactly these 24 paths staged (`A ` for the new ones, `M ` for `project.yml` and `PrivacyInfo.xcprivacy`) and nothing else; then the commit is made.

