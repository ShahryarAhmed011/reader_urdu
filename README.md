# Reader Urdu

A sight-word reading game for early readers, built with Flutter. A child picks a word card from the puppet theatre on the home screen, spells the word by dragging letters onto outlines, then completes a sentence by dragging words into blanks.

## Assets

`assets/` holds only what the app bundles, one folder per kind:

| Folder | What |
|---|---|
| `content/` | `catalog.json`: words, sentences, packs |
| `characters/` | the eight parade animals: still, `_run1`, `_run2`, `_cheer` |
| `faces/` | face parts for held letters and digits |
| `words/<word>/` | `card.svg`, `picture.svg` (reward), `scene.svg` (sentence) |
| `numbers/<n>/` | `item.svg` (counted object), `card.svg`, `picture.svg` |
| `home/` | home screen theatre: background, frame, moving parts, dial, `home.json` |
| `ui/` | buttons, card shapes, icons, paper background |
| `patterns/` | letter pattern tiles |
| `phonemes/` | letter sound clips (CC0) |
| `sfx/` | sound effects |
| `fonts/` | Fredoka (SIL Open Font License) |

`design/` holds sources and review files that are not bundled: the designer's notes and previews, the word list and voice recording list, the icon source, wav masters, and the retired wagon art.

## Run

```
flutter run                                         # landscape only
flutter run --dart-define=START_ROUTE=/play/ball    # open one word directly
flutter test
```

## Structure

```
lib/
  main.dart                     orientation lock, full screen, ProviderScope
  app.dart                      router and theme
  core/
    assets.dart                 paths into the asset pack
    providers.dart              all Riverpod providers
    content/                    catalog models, validation, bundled loader
    patterns.dart               rasterises the letter pattern tiles
    audio/audio_service.dart    AudioService: sound effects + text-to-speech voice
    progress/                   completed words and settings (shared_preferences)
  features/
    splash/  menu/  grownups/
    play/
      puzzle_engine.dart        rules only, unit tested
      puzzle_board.dart         draws an engine, handles touch
      effects.dart              stampede, cheer and sparkle overlays
      play_screen.dart          runs a round: word stage, then sentence stage
tool/render_icon.dart           renders the icon SVG to tool/app_icon_1024.png
```

## Adding words

Add an entry to `assets/content/catalog.json`. No code change is needed. `flutter test` validates the catalog: every blank appears in the sentence exactly once (ignoring case), the word itself is a blank, and `sounds` (optional) has one key per letter, with `""` for a silent letter.

## Designer artwork

Put new art in the folders above. The app finds art by its path from the kind folder: `faces/eyes_open.svg`, `words/<word>/card.svg|picture.svg|scene.svg`, `numbers/<n>/item.svg|card.svg|picture.svg`, `characters/<name>_run1.svg|_run2.svg|_cheer.svg`. Anything missing falls back to the plain version (text-only card, sparkles and cheering, placeholder counting objects).

After adding a delivery:

```
python3 tool/sync_assets.py                                  # list asset folders in pubspec.yaml
python3 tool/gen_face_anchors.py design/faces/anchors.json   # only if the faces changed
```

- Faces appear on a held letter or digit: the mouth moves with each repeat of the sound, the eyes look around and blink. Positions come from `anchors.json`, measured on Fredoka Bold (bundled in `assets/fonts/`, SIL Open Font License).
- `picture.svg` is the reward: the letters squash together, turn into the picture, and spring back.
- `scene.svg` is shown after the sentence, with the group `id="mover"` hopping.
- Debug builds: `START_ROUTE=/debug/faces` shows every character with its face; `START_ROUTE=/debug/reward/ball?show=scene` (or `show=picture`) shows a word's reward art.

## Splash

Two intros, chosen under Grown-ups > "Video intro": the video `assets/splash/reader-intro.mp4` (default) or the animated letters (`lib/features/splash/animated_splash.dart`). If the video cannot play on a device, the animated letters play instead. Both can be skipped with a tap. The intro plays every time the app opens; Grown-ups > "Play the intro every time" switched off plays it on the first launch only.

## Home screen

"Word Meadow" (design in `design/home_screen_redesign/`, code in `lib/features/menu/`). Cards sit on a curved carousel in a meadow: swipe to move, tap a side card to bring it to the middle, tap the middle card to play it. The alphabet bunting shows which letters have words (tap a flag to jump), Pip the reading buddy greets and says each word, and the level tray switches sets (1, 2, numbers, sentences; ages 2 to 3 see 1 and numbers). The sun, clouds, flowers, butterfly and Pip react when tapped. Artwork is in `assets/meadow/`; words use the Andika font (`assets/fonts/`, SIL Open Font License). With "reduce motion" on in the device settings, the ambient movement stops.

## Numbers

The numbers level ("123") shows number cards, up to 30 at age 4 and 100 at ages 5 and 6 (see the age table below). A number round has two stages: drag the number onto its outline, then drag that many objects into place while the app counts aloud. The objects are placeholders (`numberItemSvg` in `lib/core/assets.dart`) until per-number art exists. `--dart-define=START_ROUTE=/number/7?stage=count` opens the counting stage directly.

The home screen has no level switch for now: what to learn is changed with the back button, on the "What do you want to learn?" screen, which is also where the Grown-ups button is. Pip stands in both bottom corners, the right one mirrored. A level parrot for the bottom right corner is built but hidden (`_showLevelParrot` in `lib/features/menu/menu_screen.dart`; art in `assets/meadow/parrot_body.svg` and `parrot_wing.svg`): a parrot on a round button showing the level's sign, which hops and turns round as a tap goes to the next level.

## What each age gets (ages 2 to 6)

Set in `lib/core/age_plan.dart`. Letters are for ages 4 and under: from 5 a child is expected to know them. Words, sentences and numbers grow with age.

| Age | Levels | Words | Sentences | Numbers |
|---|---|---|---|---|
| 2 | Letters, Words, Numbers | up to 61 picture words | none | 1 to 5 |
| 3 | Words, Letters, Numbers | up to 61 picture words | none | 1 to 10 |
| 4 | Words, Letters, Numbers, Sentences | 3 to 4 letters (31) | short: 3 to 5 words | 1 to 30 |
| 5 | Words, Sentences, Numbers | 4 to 5 letters (31) | regular: 5 to 8 words | 1 to 100 |
| 6 | Words, Sentences, Numbers | 5 letters and more (29) | long: 9 to 12 words | 1 to 100 |

- Words are sorted shortest first. The Sentences level shows the same words' sentences.
- From age 5 a sentence comes with one spare word that fits no gap. Age 4 gets only the words the sentence needs.
- A word has up to three sentences in the catalog: `sentence` (regular), `sentenceShort` (written for words of up to 4 letters) and `sentenceLong` (for words of 5 letters and more). The short one is the heart of the regular sentence and the long one carries it on, so all three fit the same `scene.svg`. Where a size is not written, the regular sentence is used.
- Numbers 11 to 100 are the digits only: the round ends after the number is put back, with no counting stage, and their cards show the number itself because there is no card art for them.
- Every word, sentence (all three sizes) and number up to 100 has a studio recording in `assets/voice_studio/`. After adding content, run `python3 tool/voice_list.py` and then `tool/make_studio_voice.py`, which makes only the recordings that are missing.
- An age of 7 saved by an older version is treated as 6.

## Easy play (ages 2 to 3)

On first launch a grown-up picks the player's age (2 to 3 turns easy play on). It can be changed later under Grown-ups > "Player's age". Pieces snap in from twice as far as normal (snap factor 1.8 instead of 0.9). Ages 2 to 3 see only the short picture words listed under `"young"` in the catalog (61; that list also sets their order) and numbers 1 to 5 (age 2) or 1 to 10 (age 3), with no sentences: a word round ends after the word. Ages 4 to 5 complete the sentence after each word, and have a fourth dial position (speech bubble) with sentence cards that go straight to the sentence.

## Help for children

When pieces scatter, a hand shows a piece sliding home and the instruction is spoken (`lib/features/play/guidance.dart`). Ages 2 to 3 see this every round; ages 4 to 5 the first round of each kind after the app opens. After 6 seconds (ages 2 to 3) or 10 seconds (4 to 5) without a touch, the hand and the instruction come back.

## Learning support by level

- Level 1 words (and ages 2 to 3): outlines show each letter's exact shape.
- Level 2 words: plain slots, all the same width, so the letters have to be placed by sound and order, not shape. Tapping an empty slot plays the sound that belongs there.
- Sentences: plain slots, plus one spare word from another sentence that fits no gap, so the child has to choose.
- A finished word is sounded out letter by letter, with each letter lighting up, before the word is said and the picture appears.
- A held piece says its sound once, again every couple of seconds while held, and once more as it lands.

## Calm, clear screens

- Home: picture tabs on the right switch the card set (ball = level 1, happy = level 2, bananas = numbers, speech bubble = sentences). The first card not yet played glows as a suggestion. No sudden movements in the scenery.
- Rounds: the home button must be held for about a second while a ring fills. Loose pieces stay still; only the held piece moves.
- A word in the catalog reaches the app only once `assets/words/<word>/` has its card.svg, picture.svg and scene.svg (`Catalog.drawnOnly`). The 56 words added on 2026-12-08 wait for art; the prompts are in `docs/new-words-art-prompts.md`.
- Words marked `"abstract": true` in the catalog (because, again, always, ...) are rewarded with the sentence scene instead of a picture.
- With the sound off (Grown-ups > Sound), a held piece shows a bubble with what the voice would say. A held silent letter (the "e" in "cake") always shows 🤫.
- Cards, tabs and buttons have screen-reader labels.

## Videos

Both are made on this Mac and saved in `videos/` (kept out of git):

```
python3 tool/record_demo.py <simulator id>   # the app tours itself, recorded with sound
python3 tool/make_store_video.py             # cuts the videos from that take
```

- `videos/reader_store.mp4`: the store video, under two minutes, with a caption for each feature. The cut is the `PARTS` list at the top of `tool/make_store_video.py`; each clip runs between steps of the tour (`mark(...)` in `integration_test/demo_test.dart`).
- `videos/reader_demo.mp4`: the whole tour, about three and a half minutes.

`make_store_video.py` needs Google Chrome and a local ffmpeg; its first lines say how to set that up in `build/`.

Google Ads videos (a 30 s and a 15 s cut, each landscape, portrait and square), cut from `docs/reader_demo.mp4` with captions, voice-over and music:

```
build/storevideo/venv/bin/python tool/make_ad_video.py            # all six, into videos/ads/
build/storevideo/venv/bin/python tool/make_ad_video.py 30s square # just one
build/storevideo/venv/bin/python tool/make_ad_video.py --stills   # frames to check, in build/ad/stills/
```

The words, the cut and the layouts are at the top of `tool/make_ad_video.py`. The voice-over needs `build/kvenv` (see `tool/make_studio_voice.py`).

## Voice recordings

`design/content/voice_files.csv` lists every recording the app can use, with its exact file name (regenerate with `python3 tool/voice_list.py`). Words, sentences, numbers and instructions go in `assets/voice/`, letter sounds in `assets/phonemes/`. Any recording present is used automatically; anything missing still uses the device voice. Run `python3 tool/sync_assets.py` after adding files.

## Letter sounds

`sounds` in the catalog gives one key per letter, from the list in `lib/core/phonemes.dart`. `"="` means the letter shares the previous letter's sound ("fish": f, i, sh, =) and `""` means it is silent ("cake": k, ay, k, ""). Words without `sounds` use each letter's usual sound. The current entries were written without a reading teacher and should be reviewed before recording.

The 26 single-letter sounds play recorded clips from `assets/phonemes/` (Open Letter Sounds, CC0, see `SOURCE.md` there). Multi-letter sounds (sh, ee, igh and so on), words and sentences still use the device's text-to-speech.

## Packs

There are no purchases: every word, sentence and number is open in every build.

## Not done yet

- Voice: words, sentences and the 17 multi-letter sounds still use device text-to-speech. Swap in recorded clips behind `AudioService`.
- The PNG exports in the asset pack (`characters/png/*.png`, `icon/png/app_icon_1024.png`) are broken placeholder images. The app uses the SVGs instead.
- Bundle id is `com.reader.readerurdu`.
