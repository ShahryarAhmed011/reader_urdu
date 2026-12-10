/// Every sound key a catalog `sounds` entry may use, with the text the
/// device's own voice says for it when there is no recording (see
/// [phonemeClips]). Recordings are in `assets/phonemes/<key>.wav`, made by
/// tool/make_phonemes.py.
///
/// In a word's `sounds` list, a sound spelled with several letters puts its
/// key on the first letter and "=" on the rest: "fish" is f, i, sh, =.
/// A silent letter is an empty string: "cake" is k, ay, k, "".
const phonemeSpeech = <String, String>{
  // Single letters, their usual sound.
  'a': 'ah', 'b': 'buh', 'c': 'kuh', 'd': 'duh', 'e': 'eh', 'f': 'fuh',
  'g': 'guh', 'h': 'huh', 'i': 'ih', 'j': 'juh', 'k': 'kuh', 'l': 'luh',
  'm': 'muh', 'n': 'nuh', 'o': 'aw', 'p': 'puh', 'q': 'kwuh', 'r': 'ruh',
  's': 'suh', 't': 'tuh', 'u': 'uh', 'v': 'vuh', 'w': 'wuh', 'x': 'ks',
  'y': 'yuh', 'z': 'zuh',
  // Consonant sounds. "the" keeps the voiced th of "mother".
  'sh': 'shuh', 'ch': 'chuh', 'th': 'thuh', 'th_v': 'the', 'ng': 'ing',
  // Vowel sounds. Apple's voice says "ay" as "eye", and "uh" for the vowel of
  // book: "eh" and "oo" come out right.
  'ay': 'eh', 'ee': 'ee', 'igh': 'eye', 'oa': 'oh', 'oo': 'ooh',
  'oo_short': 'oo', 'ue': 'you', 'ar': 'are', 'or': 'or', 'er': 'er',
  'ow': 'ow', 'aw': 'aw', 'uh': 'uh', 'ah': 'ah',
};

/// Sound keys that have a recorded clip in `assets/phonemes/<key>.wav`.
/// Only ch, ue, or and ng (none used by the current words) fall back to the
/// device's voice.
const phonemeClips = <String>{
  'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j', 'k', 'l', 'm', //
  'n', 'o', 'p', 'q', 'r', 's', 't', 'u', 'v', 'w', 'x', 'y', 'z',
  'sh', 'th', 'th_v', 'ee', 'er', 'igh', 'aw', 'ar', 'oo', 'oo_short', //
  'ow', 'oa', 'ay', 'uh', 'ah',
};

/// Path relative to `assets/`, as the audio player expects it.
String phonemeClipSource(String key) => 'phonemes/$key.wav';

/// How a sound key is shown to a reader, for example on a held tile with the
/// sound off: "oo" for the vowel of book, "th" for the th of "the".
String soundLabel(String key) => switch (key) {
  'oo_short' => 'oo',
  'th_v' => 'th',
  _ => key,
};
