import 'content/models.dart';

/// The letters level: A to Z, each letter a character the child puts back
/// in its outline. Ages 2 to 3 place the capital; ages 4 to 5 place the
/// capital and the small letter.
const alphabet = 'abcdefghijklmnopqrstuvwxyz';

/// Progress id for a letter, stored alongside completed words.
String letterProgressId(String letter) => 'letter_$letter';

/// The studio voice clip of the letter's name ("bee"), so it is never
/// mistaken for a word such as "a" or "I".
String letterNameClip(String letter) => 'letter_$letter';

/// The word that goes with [letter] ("B is for ball"): one that starts with
/// the sound the letter has just been heard to make (c and k make the same
/// sound), a picture word for the youngest when there is one, otherwise any
/// word that can be pictured. Null when there is no such word: "eat" would
/// not do for E, which has just said /e/.
///
/// tool/voice_list.py picks the same word to record the line.
WordEntry? letterWord(Catalog catalog, String letter) {
  bool startsRight(WordEntry w) {
    final first = w.soundFor(0);
    return first == letter ||
        ({first, letter}.length == 2 &&
            {first, letter}.containsAll({'c', 'k'}));
  }

  final starting = catalog.words.where(
    (w) => w.text.startsWith(letter) && startsRight(w),
  );
  for (final w in starting) {
    if (w.young) return w;
  }
  for (final w in starting) {
    if (!w.abstract) return w;
  }
  return null;
}

/// What is said with the picture: "B is for ball."
String letterWordLine(String letter, WordEntry word) =>
    '${letter.toUpperCase()} is for ${word.text}.';
