import '../../features/play/puzzle_engine.dart' show tokenizeSentence;
import '../phonemes.dart';

class Pack {
  const Pack({required this.id, required this.title, required this.level});

  final String id;
  final String title;
  final int level;

  factory Pack.fromJson(Map<String, dynamic> j) => Pack(
    id: j['id'] as String,
    title: j['title'] as String,
    level: j['level'] as int,
  );
}

class SentenceSpec {
  const SentenceSpec({required this.text, required this.blanks});

  final String text;
  final List<String> blanks;

  factory SentenceSpec.fromJson(Map<String, dynamic> j) => SentenceSpec(
    text: j['text'] as String,
    blanks: (j['blanks'] as List).cast<String>(),
  );
}

/// How long a sentence the player gets (see `age_plan.dart`): [short] at
/// age 4, [regular] at 5, [long] at 6.
enum SentenceSize { short, regular, long }

class WordEntry {
  const WordEntry({
    required this.id,
    required this.text,
    required this.pack,
    required this.sentence,
    this.sentenceShort,
    this.sentenceLong,
    this.sounds,
    this.young = false,
    this.abstract = false,
  });

  final String id;
  final String text;
  final String pack;
  final SentenceSpec sentence;

  /// The same sentence cut down to its heart (three to five words), for
  /// short words. It shows the same scene.
  final SentenceSpec? sentenceShort;

  /// The same sentence carried on (nine to twelve words), for long words.
  /// It shows the same scene.
  final SentenceSpec? sentenceLong;

  /// The sentence of [size], or the regular one where that size is not
  /// written.
  SentenceSpec sentenceFor(SentenceSize size) => switch (size) {
    SentenceSize.short => sentenceShort ?? sentence,
    SentenceSize.regular => sentence,
    SentenceSize.long => sentenceLong ?? sentence,
  };

  /// A short word suitable for ages 2 to 3, one the catalog lists under
  /// `young` (see [Catalog.young]): a thing with a clear picture (dog,
  /// sun), or a doing or describing word whose word art acts it out (the
  /// letters of jump jump, the o's of look are eyes), since the youngest
  /// have no sentence to show it in use.
  final bool young;

  /// A word with no clear picture ("because", "again"): its reward is the
  /// sentence scene, which shows it in use, rather than a picture.
  final bool abstract;

  /// Optional sound key per letter (see `phonemes.dart`). "=" means the
  /// letter shares the sound of the letter before it (the "h" in "fish").
  /// An empty key means the letter is silent (the "e" in "cake").
  final List<String>? sounds;

  /// The sound a held letter makes. Empty for a silent letter.
  String soundFor(int letterIndex) {
    if (sounds == null) return text[letterIndex];
    var i = letterIndex;
    while (i > 0 && sounds![i] == '=') {
      i--;
    }
    return sounds![i] == '=' ? '' : sounds![i];
  }

  /// The letters that make one sound together with the letter at
  /// [letterIndex], as a range of indexes [start, end): the s and h of
  /// "fish", the two l's of "ball", or just the one letter.
  (int, int) soundGroup(int letterIndex) {
    if (sounds == null) return (letterIndex, letterIndex + 1);
    var start = letterIndex;
    while (start > 0 && sounds![start] == '=') {
      start--;
    }
    var end = start + 1;
    while (end < sounds!.length && sounds![end] == '=') {
      end++;
    }
    return (start, end);
  }

  factory WordEntry.fromJson(Map<String, dynamic> j, {bool young = false}) =>
      WordEntry(
        id: j['id'] as String,
        text: j['text'] as String,
        pack: j['pack'] as String,
        sentence: SentenceSpec.fromJson(j['sentence'] as Map<String, dynamic>),
        sentenceShort: j['sentenceShort'] == null
            ? null
            : SentenceSpec.fromJson(j['sentenceShort'] as Map<String, dynamic>),
        sentenceLong: j['sentenceLong'] == null
            ? null
            : SentenceSpec.fromJson(j['sentenceLong'] as Map<String, dynamic>),
        sounds: (j['sounds'] as List?)?.cast<String>(),
        young: young,
        abstract: j['abstract'] as bool? ?? false,
      );
}

class Catalog {
  const Catalog({
    required this.version,
    required this.packs,
    required this.words,
    this.young = const [],
  });

  final int version;
  final List<Pack> packs;
  final List<WordEntry> words;

  /// The ids of the picture words for ages 3 and under, in the order the
  /// child meets them: simple to complex as phonics programmes teach.
  /// Three single sounds first, then sounds spelled with two letters, then
  /// the silent e of cake and kite, then two consonants together at the
  /// start or end (tree, milk, jump), and two-beat open last. The first
  /// `freeWords` are the free ones, so a new word goes after them, not
  /// among them. This list is the one place that says which words are
  /// young ([WordEntry.young]) and in what order.
  final List<String> young;

  /// The [young] words themselves, in that order.
  List<WordEntry> get youngWords => [for (final id in young) ?wordById(id)];

  factory Catalog.fromJson(Map<String, dynamic> j) {
    final young = (j['young'] as List? ?? const []).cast<String>();
    final youngIds = young.toSet();
    return Catalog(
      version: j['version'] as int,
      packs: [
        for (final p in j['packs'] as List)
          Pack.fromJson(p as Map<String, dynamic>),
      ],
      words: [
        for (final w in j['words'] as List)
          WordEntry.fromJson(
            w as Map<String, dynamic>,
            young: youngIds.contains(w['id']),
          ),
      ],
      young: young,
    );
  }

  /// This catalog without the words [drawn] says have no art yet. A word is
  /// written into catalog.json before its art arrives; it reaches the child
  /// (cards, the young list, "B is for ...") only once it can be shown.
  Catalog drawnOnly(bool Function(String wordId) drawn) {
    final ready = [
      for (final w in words)
        if (drawn(w.id)) w,
    ];
    final ids = {for (final w in ready) w.id};
    return Catalog(
      version: version,
      packs: packs,
      words: ready,
      young: [
        for (final id in young)
          if (ids.contains(id)) id,
      ],
    );
  }

  Pack? packById(String id) {
    for (final p in packs) {
      if (p.id == id) return p;
    }
    return null;
  }

  WordEntry? wordById(String id) {
    for (final w in words) {
      if (w.id == id) return w;
    }
    return null;
  }

  /// Returns a list of content problems. Empty means the catalog is valid.
  List<String> validate() {
    final problems = <String>[];
    final youngIds = <String>{};
    for (final id in young) {
      if (!youngIds.add(id)) problems.add('$id: listed twice under young');
      if (wordById(id) == null) problems.add('$id: unknown young word');
    }
    final ids = <String>{};
    for (final w in words) {
      if (!ids.add(w.id)) problems.add('${w.id}: duplicate word id');
      if (packById(w.pack) == null) {
        problems.add('${w.id}: unknown pack "${w.pack}"');
      }
      if (w.sounds != null && w.sounds!.length != w.text.length) {
        problems.add('${w.id}: sounds must have one entry per letter');
      }
      for (final key in w.sounds ?? const <String>[]) {
        if (key.isNotEmpty && key != '=' && !phonemeSpeech.containsKey(key)) {
          problems.add('${w.id}: unknown sound "$key"');
        }
      }
      for (final (s, name) in [
        (w.sentence, 'sentence'),
        if (w.sentenceShort != null) (w.sentenceShort!, 'short sentence'),
        if (w.sentenceLong != null) (w.sentenceLong!, 'long sentence'),
      ]) {
        final tokens = tokenizeSentence(s.text, s.blanks);
        for (final blank in s.blanks) {
          final count = tokens
              .where((t) => t.text.toLowerCase() == blank.toLowerCase())
              .length;
          if (count != 1) {
            problems.add(
              '${w.id}: blank "$blank" appears $count times in the $name',
            );
          }
        }
        if (!s.blanks.contains(w.text)) {
          problems.add(
            name == 'sentence'
                ? '${w.id}: the word itself must be one of the blanks'
                : '${w.id}: the word itself must be one of the blanks '
                      'of the $name',
          );
        }
      }
    }
    return problems;
  }
}
