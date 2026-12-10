/// Finds delivered artwork (faces, per-word and per-number art, character
/// poses) wherever it sits under `assets/`. Art is looked up by its path from
/// the kind folder, for example `words/ball/card.svg`, so each designer
/// delivery can live in its own folder. Later folders win over earlier ones.
class ArtIndex {
  ArtIndex(Iterable<String> assetPaths) {
    for (final path in assetPaths.toList()..sort()) {
      for (final kind in _kinds) {
        final i = path.lastIndexOf('/$kind/');
        if (i >= 0) _byKey[path.substring(i + 1)] = path;
      }
    }
  }

  static final empty = ArtIndex(const []);

  static const _kinds = ['faces', 'words', 'numbers', 'characters'];
  static const faceNames = [
    'eyes_open', 'eyes_half', 'eyes_closed', 'eyes_left', 'eyes_right', //
    'mouth_closed', 'mouth_small', 'mouth_big',
  ];

  final Map<String, String> _byKey = {};

  String? find(String key) => _byKey[key];

  /// [file] is `card`, `picture` or `scene`.
  String? word(String wordId, String file) => find('words/$wordId/$file.svg');

  /// The word has the three pictures every word needs: its home screen
  /// card, its reward picture and its sentence's scene.
  bool hasWordArt(String wordId) =>
      word(wordId, 'card') != null &&
      word(wordId, 'picture') != null &&
      word(wordId, 'scene') != null;

  /// [file] is `item`, `card` or `picture`.
  String? number(int n, String file) => find('numbers/$n/$file.svg');

  /// Face part name to asset path, or null unless every part was delivered.
  late final Map<String, String>? faces = () {
    final parts = {for (final n in faceNames) n: find('faces/$n.svg')};
    if (parts.values.any((p) => p == null)) return null;
    return parts.cast<String, String>();
  }();
}
