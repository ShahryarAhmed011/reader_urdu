import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/art_index.dart';
import '../../core/providers.dart';
import 'effects.dart';
import 'puzzle_board.dart';
import 'puzzle_engine.dart';
import 'rewards.dart';

/// Debug only (`--dart-define=START_ROUTE=/debug/faces`): every letter and
/// digit with its face, to check the anchors by eye.
class FaceGallery extends ConsumerStatefulWidget {
  const FaceGallery({super.key});

  @override
  ConsumerState<FaceGallery> createState() => _FaceGalleryState();
}

class _FaceGalleryState extends ConsumerState<FaceGallery> {
  final _rows = [
    for (final row in const [
      'abcdefghi',
      'jklmnopqr',
      'stuvwxyz',
      '0123456789',
    ])
      PuzzleEngine.word(row),
  ];

  @override
  Widget build(BuildContext context) {
    final art = ref.watch(artIndexProvider).value ?? ArtIndex.empty;
    final patterns = ref.watch(patternsProvider).value ?? const [];
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const PaperBackground(),
          SafeArea(
            child: Column(
              children: [
                for (final engine in _rows)
                  Expanded(
                    child: PuzzleBoard(
                      engine: engine,
                      mode: PuzzleMode.word,
                      patterns: patterns,
                      faces: art.faces,
                      showAllFaces: true,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Debug only (`START_ROUTE=/debug/reward/ball?show=scene` or `show=picture`):
/// a word's reward art as it appears in a round.
class RewardPreview extends ConsumerWidget {
  const RewardPreview({
    super.key,
    required this.wordId,
    required this.showScene,
  });

  final String wordId;
  final bool showScene;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final art = ref.watch(artIndexProvider).value ?? ArtIndex.empty;
    final catalog = ref.watch(catalogProvider).value;
    final word = catalog?.wordById(wordId);
    final scene = art.word(wordId, 'scene');
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const PaperBackground(),
          if (showScene && scene != null && word != null)
            SceneOverlay(scene: scene, sentence: word.sentence.text)
          else if (!showScene && art.word(wordId, 'picture') != null)
            PictureMorph(
              active: true,
              picture: art.word(wordId, 'picture'),
              child: const SizedBox.expand(),
            ),
        ],
      ),
    );
  }
}
