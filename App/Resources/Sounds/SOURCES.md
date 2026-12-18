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
each one was changed the same way: mixed down to mono (all but the four marked "already mono" were stereo), kept at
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
- order-delivered.caf: Interface Sounds, Audio/confirmation_002.ogg (already mono)
- building-finished.caf: Music Jingles, Audio/Pizzicato jingles/jingles_PIZZI04.ogg
- new-level.caf: Music Jingles, Audio/Pizzicato jingles/jingles_PIZZI07.ogg
- button.caf: UI Audio, Audio/click3.ogg
- sheet-open.caf: Interface Sounds, Audio/open_002.ogg (already mono)
- sheet-close.caf: Interface Sounds, Audio/close_002.ogg (already mono)
- bell.caf: Impact Sounds, Audio/impactBell_heavy_001.ogg (the longest ring of the pack's five heavy bells, 1.7 seconds)

The sounds were picked by file name and length, not by ear. A listening pass on the phone may swap some; any swap
updates this list.

## How each file was made

    ffmpeg -v error -y -i <original>.ogg -ac 1 -ar 44100 -c:a pcm_s16le tmp.wav
    afconvert -f caff -d ima4 tmp.wav <name>.caf

For merge-3 to merge-6, the ffmpeg line also has `-af "asetrate=44100*<rate>,aresample=44100"` with the rate listed
above (2 to the power of semitones / 12).

This file stays in the repo and is left out of the app (`project.yml` excludes it); the .caf and license files are
bundled.
