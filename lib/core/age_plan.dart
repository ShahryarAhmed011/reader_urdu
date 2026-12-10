/// What each age gets: which levels the home screen shows, in which order
/// (the first is where the home screen opens), and how forgiving play is.
library;

import 'content/models.dart';

const youngestAge = 2;
const oldestAge = 6;

/// The age used before a grown-up has chosen one.
const defaultAge = 5;

/// Home screen levels.
const wordsLevel = 1;
const numbersLevel = 0;
const sentencesLevel = -1;
const lettersLevel = -2;

/// The highest number card for [age]: 5 at age 2, 10 at age 3, 30 at age 4,
/// 100 at ages 5 and 6.
int lastNumberForAge(int age) => switch (age) {
  <= 2 => 5,
  3 => 10,
  4 => 30,
  _ => 100,
};

/// Easy play, for ages 3 and under: picture words only, the
/// capital letter only, pieces snap in from far away, and a word round ends
/// after the word.
bool easyForAge(int age) => age <= 3;

/// The levels for [age], in the order the home screen shows them. Letters
/// are for ages 4 and under: from 5 a child is expected to know them. What
/// is inside Words, Sentences and Numbers grows with age (see [wordsForAge],
/// [sentenceSizeForAge] and [lastNumberForAge]).
List<int> levelsForAge(int age) => switch (age) {
  <= 2 => const [lettersLevel, wordsLevel, numbersLevel],
  3 => const [wordsLevel, lettersLevel, numbersLevel],
  4 => const [wordsLevel, lettersLevel, numbersLevel, sentencesLevel],
  _ => const [wordsLevel, sentencesLevel, numbersLevel],
};

/// The levels for [age] that have something in them: a word level shows only
/// when the catalog has words for it.
List<int> availableLevels(Catalog catalog, int age) {
  final wordLevels = catalog.packs.map((p) => p.level).toSet();
  return [
    for (final l in levelsForAge(age))
      if (l <= 0 || wordLevels.contains(l)) l,
  ];
}

/// How many letters [age]'s words have, shortest and longest: 3 to 4 at
/// age 4, 4 to 5 at age 5, 5 and more at age 6. Ages 3 and under have their
/// own set of picture words instead (the catalog's `young` words).
(int, int) wordLettersForAge(int age) => switch (age) {
  <= 4 => (1, 4),
  5 => (4, 5),
  _ => (5, 99),
};

/// The words for [age], shortest first. Their sentences are the Sentences
/// level's cards.
List<WordEntry> wordsForAge(Catalog catalog, int age) {
  final (shortest, longest) = wordLettersForAge(age);
  final words = [
    for (final w in catalog.words)
      if (w.text.length >= shortest && w.text.length <= longest) w,
  ];
  // Shortest first, and in the catalog's order within a length.
  final order = {for (final (i, w) in words.indexed) w.id: i};
  return words..sort((a, b) {
    final byLength = a.text.length.compareTo(b.text.length);
    return byLength != 0 ? byLength : order[a.id]!.compareTo(order[b.id]!);
  });
}

/// How long [age]'s sentences are: short (three to five words) at 4, the
/// regular ones at 5, long (nine to twelve words) at 6.
SentenceSize sentenceSizeForAge(int age) => switch (age) {
  <= 4 => SentenceSize.short,
  5 => SentenceSize.regular,
  _ => SentenceSize.long,
};

/// Whether [age]'s sentences come with a spare word that fits no gap, so
/// the child has to choose. Not at 4: the short sentences show exactly the
/// words they need.
bool spareWordForAge(int age) => age >= 5;

/// What the Words card says about [age]'s words.
String wordsChipForAge(int age) => switch (age) {
  <= 3 => 'Pictures',
  4 => 'Short words',
  5 => 'Longer words',
  _ => 'Long words',
};

/// The name shown on cards and said when a level is picked.
String levelName(int level) => switch (level) {
  wordsLevel => 'Words',
  lettersLevel => 'Letters',
  numbersLevel => 'Numbers',
  sentencesLevel => 'Sentences',
  _ => 'Words',
};

/// "5 years old", "1 year old".
String ageLabel(int age) => age == 1 ? '1 year old' : '$age years old';

/// What [age] gets, for grown-ups.
String ageSummary(int age) => switch (age) {
  <= 2 =>
    'letters first, then picture words and numbers 1 to 5; pieces snap in easily',
  3 => 'picture words, letters and numbers 1 to 10; pieces snap in easily',
  4 => 'short words and short sentences, letters, and numbers 1 to 30',
  5 => 'longer words (4 to 5 letters), their sentences, and numbers 1 to 100',
  _ => 'long words (5 letters and more), long sentences, and numbers 1 to 100',
};
