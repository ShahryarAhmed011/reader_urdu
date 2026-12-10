import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/art_index.dart';
import '../../core/assets.dart';
import '../../core/audio/audio_service.dart';
import '../../core/content/models.dart';
import '../../core/letters.dart';
import '../../core/providers.dart';
import '../play/art_button.dart';
import '../play/effects.dart';
import '../play/guidance.dart';
import '../play/puzzle_board.dart';
import '../play/puzzle_engine.dart';
import '../play/rewards.dart';

/// Runs one letter round, the same way as a word: the letter is said, knocked
/// loose, and put back in its outline, saying its sound while held. Ages 2 to
/// 3 place the capital ("B"); ages 4 to 5 place the capital and the small
/// letter ("Bb"). Then "B says /b/", and the picture of its word: "B is for
/// ball".
class LetterScreen extends ConsumerStatefulWidget {
  const LetterScreen({super.key, required this.letter});

  /// Small letter, a to z.
  final String letter;

  @override
  ConsumerState<LetterScreen> createState() => _LetterScreenState();
}

class _LetterScreenState extends ConsumerState<LetterScreen> {
  static const _topInset = 80.0;

  late final AudioService _audio;
  PuzzleEngine? _engine;
  WordEntry? _word;

  /// Show the helping hand as soon as the pieces scatter.
  bool _demo = false;
  bool _stampede = false;
  bool _reward = false;

  /// The pieces turn into the picture of the letter's word.
  bool _morph = false;
  int _run = 0;
  int _hold = 0;
  int? _heldPiece;

  String get _l => widget.letter.toLowerCase();
  bool get _valid => _l.length == 1 && alphabet.contains(_l);
  String get _upper => _l.toUpperCase();

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    if (!_valid) return;
    ref
        .read(catalogProvider.future)
        .then((catalog) => _word = letterWord(catalog, _l))
        .catchError((_) => null)
        .whenComplete(() {
          if (mounted) _start();
        });
  }

  @override
  void dispose() {
    _run++;
    _hold++;
    _audio.stop();
    super.dispose();
  }

  ArtIndex get _art => ref.read(artIndexProvider).value ?? ArtIndex.empty;

  bool get _young => ref.read(easyModeProvider);

  bool _alive(int run) => mounted && run == _run;

  Future<void> _pause(int ms) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  /// Says the letter's name ("bee"), never less than [minMs].
  Future<void> _sayName({int minMs = 0}) => Future.wait([
    _audio
        .speak(_upper, clip: letterNameClip(_l))
        .timeout(const Duration(seconds: 8), onTimeout: () {}),
    _pause(minMs),
  ]);

  Future<void> _start() async {
    final run = ++_run;
    setState(() {
      _demo = _young || firstTimeThisSession('letter');
      _engine = PuzzleEngine.word(
        _young ? _upper : '$_upper$_l',
        snapFactor: ref.read(snapFactorProvider),
      );
    });
    await _sayName(minMs: 1200);
    if (!_alive(run)) return;
    setState(() => _stampede = true);
    _audio.sfx('stampede');
    await Future<void>.delayed(StampedeOverlay.scatterAt);
    if (!_alive(run)) return;
    _audio.sfx('whoosh');
    _engine!.scatter();
    await Future<void>.delayed(
      StampedeOverlay.duration - StampedeOverlay.scatterAt,
    );
    if (!_alive(run)) return;
    setState(() => _stampede = false);
  }

  /// The letter's sound now playing, until it has finished: a letter
  /// snapped in straight after being picked up does not start it again on
  /// top of itself, and the reward waits for it rather than cutting it off.
  Future<void>? _sound;
  bool _soundDone = true;

  Future<void> _playSound() {
    final now = _sound;
    if (now != null && !_soundDone) return now;
    final future = _audio.letterSound(_l);
    _sound = future;
    _soundDone = false;
    future.whenComplete(() {
      if (identical(_sound, future)) _soundDone = true;
    }).ignore();
    return future;
  }

  /// A held letter says its name again and again ("B, B, B") for as long
  /// as it is dragged. The name itself is the pick-up cue: no click plays
  /// over it.
  Future<void> _onPickUp(PuzzlePiece piece) async {
    // The parade's sounds, if still going, would cover the letter.
    _audio.stopSfx('stampede');
    _audio.stopSfx('whoosh');
    final hold = ++_hold;
    _heldPiece = piece.id;
    while (mounted && hold == _hold) {
      await _audio
          .speak(_upper, clip: letterNameClip(_l))
          .timeout(const Duration(seconds: 2), onTimeout: () {});
      if (!mounted || hold != _hold) return;
      await _pause(150);
    }
  }

  void _onDrop(PuzzlePiece piece, bool snapped) {
    if (_heldPiece == piece.id) {
      // Letting go ends the repeats; the sound already started is heard out.
      _hold++;
      _heldPiece = null;
    }
    // Quiet clicks: the letter's sound is what matters.
    if (!snapped) {
      _audio.sfx('drop', volume: 0.3);
      return;
    }
    _audio.sfx('snap', volume: 0.3);
    HapticFeedback.lightImpact();
    if (_engine!.isSolved) {
      _rewardLetter();
    } else {
      _playSound();
    }
  }

  Future<void> _rewardLetter() async {
    final run = _run;
    ref
        .read(completedWordsProvider.notifier)
        .markComplete(letterProgressId(_l));
    // The last letter's own sound heard out, then "B says /b/" on its own,
    // then the celebration.
    final now = _sound;
    if (now != null && !_soundDone) {
      await now.timeout(const Duration(seconds: 1), onTimeout: () {});
    }
    await _pause(300);
    if (!_alive(run)) return;
    await _sayName();
    if (!_alive(run)) return;
    await _pause(250);
    if (!_alive(run)) return;
    await _audio
        .letterSound(_l)
        .timeout(const Duration(seconds: 3), onTimeout: () {});
    if (!_alive(run)) return;
    await _pause(400);
    if (!_alive(run)) return;
    // The sparkles (and, without a picture, the cheering friends) start with
    // their sound.
    final word = _word;
    final picture = word == null ? null : _art.word(word.id, 'picture');
    final hasPicture = word != null && picture != null;
    setState(() {
      _reward = true;
      // With a picture, the letters turning into it is the celebration.
      _morph = hasPicture;
    });
    _audio.sfx('sparkle');
    _audio.sfx('word_complete');

    if (hasPicture) {
      // "B is for ball" while the ball is fully shown: after most of the
      // chime, and over before the picture shrinks away.
      await _pause(950);
      if (!_alive(run)) return;
      await Future.wait([
        _audio
            .speak(letterWordLine(_l, word))
            .timeout(const Duration(seconds: 8), onTimeout: () {}),
        _pause(PictureMorph.duration.inMilliseconds - 850),
      ]);
    } else {
      // Time for the cheer to finish.
      await _pause(2200);
    }
    if (!_alive(run)) return;
    _exit();
  }

  void _home() {
    _audio.sfx('button');
    _exit();
  }

  void _exit() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/menu');
    }
  }

  @override
  Widget build(BuildContext context) {
    final engine = _engine;
    final patterns = ref.watch(patternsProvider).value ?? const [];
    final art = ref.watch(artIndexProvider).value ?? ArtIndex.empty;
    final word = _word;
    final picture = word == null ? null : art.word(word.id, 'picture');
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const PaperBackground(),
          if (!_valid)
            const Center(child: Text('This letter is not available.'))
          else if (engine != null)
            SafeArea(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PictureMorph(
                    active: _morph,
                    picture: picture,
                    child: PuzzleBoard(
                      key: ObjectKey(engine),
                      engine: engine,
                      mode: PuzzleMode.word,
                      topInset: _topInset,
                      patterns: patterns,
                      faces: art.faces,
                      demoFirst: _demo,
                      // With the sound off, show what would be said.
                      captionFor: ref.watch(soundEnabledProvider)
                          ? null
                          : (p) => _upper,
                      hintAfter: hintAfter(young: _young),
                      onHint: () =>
                          _audio.speak(_young ? promptLetter : promptLetters),
                      onPickUp: _onPickUp,
                      onDrop: _onDrop,
                    ),
                  ),
                  if (_reward && !_morph)
                    CheerOverlay(
                      names: [
                        for (var i = 0; i < 3; i++)
                          characterNames[(_l.codeUnitAt(0) + i * 3) % 8],
                      ],
                    ),
                  if (_reward) const SparkleBurst(),
                  if (_stampede) const StampedeOverlay(),
                ],
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Align(
                alignment: Alignment.topRight,
                child: HomeButton(key: const Key('home'), onTap: _home),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
