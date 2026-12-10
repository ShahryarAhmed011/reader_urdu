# Letter sounds

The 26 clips `a.wav` to `z.wav` are from Open Letter Sounds by Purple Computer
(https://github.com/tavinathanson/nemophones), US English, voice "marin".
They are released under CC0 1.0 (see LICENSE): free for any use, no credit required.

The voice is synthetic (generated with an audio model, then checked and picked by a person).
`sounds.json` lists each clip's IPA and example words.

Sounds spelled with more than one letter (sh, ch, th, ee, ay, igh and so on) are not in this
set. The app speaks those with the device's text-to-speech until clips are added here as
`<key>.wav`, using the keys in `lib/core/phonemes.dart`, and listed in `phonemeClips`.
