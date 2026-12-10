import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/art_index.dart';
import '../../core/assets.dart';
import '../../core/audio/audio_service.dart';
import '../../core/palette.dart';
import '../../core/providers.dart';
import '../play/art_button.dart';
import '../play/effects.dart';
import '../play/guidance.dart';
import '../play/puzzle_board.dart';
import '../play/puzzle_engine.dart';
import '../play/rewards.dart';

/// Progress id for a number, stored alongside completed words.
String numberProgressId(int n) => 'number_$n';

/// Runs one number round: place the number on its outline, then count that
/// many objects into place while the app counts aloud.
class NumberScreen extends ConsumerStatefulWidget {
  const NumberScreen({
    super.key,
    required this.number,
    this.startAtCount = false,
  });

  final int number;

  /// Development: skip straight to the counting stage.
  final bool startAtCount;

  @override
  ConsumerState<NumberScreen> createState() => _NumberScreenState();
}

class _NumberScreenState extends ConsumerState<NumberScreen> {
  static const _topInset = 80.0;

  late final AudioService _audio;
  PuzzleEngine? _engine;
  bool _countStage = false;

  /// Show the helping hand as soon as this stage's pieces scatter.
  bool _demo = false;
  bool _stampede = false;
  bool _reward = false;
  int _run = 0;
  int _hold = 0;
  int? _heldPiece;

  int get _n => widget.number;
  bool get _valid => _n >= 1 && _n <= lastNumber;
  String get _name => numberName(_n);

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    if (_valid) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => widget.startAtCount ? _startCount() : _startDigit(),
      );
    }
  }

  @override
  void dispose() {
    _run++;
    _hold++;
    _audio.stop();
    super.dispose();
  }

  ArtIndex get _art => ref.read(artIndexProvider).value ?? ArtIndex.empty;

  bool _alive(int run) => mounted && run == _run;

  Future<void> _pause(int ms) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  Future<void> _say(String text, {int minMs = 0}) => Future.wait([
    _audio.speak(text).timeout(const Duration(seconds: 8), onTimeout: () {}),
    _pause(minMs),
  ]);

  Future<void> _startDigit() async {
    if (!mounted) return;
    final run = ++_run;
    final young = ref.read(easyModeProvider);
    setState(() {
      _demo = young || firstTimeThisSession('number');
      _countStage = false;
      _engine = PuzzleEngine.word(
        '$_n',
        snapFactor: ref.read(snapFactorProvider),
      );
    });
    await _say(_name, minMs: 1200);
    if (!_alive(run)) return;
    await _stampedeAndScatter(run);
  }

  Future<void> _startCount() async {
    if (!mounted) return;
    final run = ++_run;
    final young = ref.read(easyModeProvider);
    setState(() {
      _demo = young || firstTimeThisSession('count');
      _countStage = true;
      _engine = PuzzleEngine.items(
        _n,
        snapFactor: ref.read(snapFactorProvider),
      );
    });
    // The number was just said by the digit's reward: not again at once.
    if (_justNamed) {
      _justNamed = false;
      await _pause(1200);
    } else {
      await _say(_name, minMs: 1200);
    }
    if (!_alive(run)) return;
    await _stampedeAndScatter(run);
  }

  /// The number's name said on picking up the digit, until it has finished.
  Future<void>? _naming;
  bool _namingDone = true;

  /// The digit's reward has just said the name.
  bool _justNamed = false;

  Future<void> _stampedeAndScatter(int run) async {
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

  /// What a held digit says, again and again. A one-digit number says its
  /// own name. In a longer number each digit says its own ("one" and "zero"
  /// for 10), and the number is named once every digit is in place.
  String _saidBy(PuzzlePiece piece) => _n < 10 ? _name : digitName(piece.text);

  /// A held digit repeats its name until it is dropped; the name itself is
  /// the pick-up cue, with no click over it. A counting object says nothing
  /// until it lands, so it clicks.
  Future<void> _onPickUp(PuzzlePiece piece) async {
    // The parade's sounds, if still going, would cover the name.
    _audio.stopSfx('stampede');
    _audio.stopSfx('whoosh');
    if (_countStage) {
      _audio.sfx('pickup', volume: 0.3);
      return;
    }
    final hold = ++_hold;
    _heldPiece = piece.id;
    final said = _saidBy(piece);
    while (mounted && hold == _hold) {
      final naming = _audio.speak(said);
      _naming = naming;
      _namingDone = false;
      naming.whenComplete(() {
        if (identical(_naming, naming)) _namingDone = true;
      }).ignore();
      await naming.timeout(const Duration(seconds: 4), onTimeout: () {});
      if (!mounted || hold != _hold) return;
      // Again and again while it is dragged ("three, three, three"), like
      // a letter's sound; the name is short, so it is said whole.
      await _pause(150);
    }
  }

  void _onDrop(PuzzlePiece piece, bool snapped) {
    if (_heldPiece == piece.id) {
      // Letting go ends the repeats; the name already started is heard out.
      _hold++;
      _heldPiece = null;
    }
    // Quiet clicks: the numbers are what matter.
    if (!snapped) {
      _audio.sfx('drop', volume: 0.3);
      return;
    }
    _audio.sfx('snap', volume: 0.3);
    HapticFeedback.lightImpact();
    final engine = _engine!;
    if (engine.isSolved) {
      _countStage ? _rewardCount() : _rewardDigit();
    } else if (_countStage) {
      // Count aloud as each object lands: "one banana", "two bananas".
      setState(() {});
      _audio.speak(_counted(_placed));
    }
  }

  int get _placed => _engine?.pieces.where((p) => p.placed).length ?? 0;

  /// The number's own things are drawn (`assets/numbers/<n>/item.svg`), so
  /// the count names them.
  bool get _hasThings => _art.number(_n, 'item') != null;

  /// What is said as the [count]th thing lands: "two bananas", or just
  /// "two" while the number has no things of its own.
  String _counted(int count) =>
      (_hasThings ? countLine(_n, count) : null) ?? numberName(count);

  Future<void> _rewardDigit() async {
    final run = _run;
    // The number's name on its own first: if it is still being said from the
    // pick-up, that one is heard out instead of starting it again.
    final naming = _naming;
    final stillSaying = naming != null && !_namingDone;
    if (stillSaying) {
      await naming.timeout(const Duration(seconds: 1), onTimeout: () {});
    }
    if (_n >= 10) {
      // The digits said their own names ("one", "zero"): now the number
      // they make, twice ("ten, ten").
      for (var i = 0; i < 2 && _alive(run); i++) {
        await _say(_name);
        await _pause(200);
      }
    } else if (!stillSaying) {
      await _say(_name);
    }
    if (!_alive(run)) return;
    // Then the celebration, its sparkles and sound together.
    setState(() => _reward = true);
    _audio.sfx('sparkle');
    _audio.sfx('word_complete');
    _justNamed = true;
    // Above ten there is nothing to count out: the round ends here.
    if (_n > lastCountedNumber) {
      ref
          .read(completedWordsProvider.notifier)
          .markComplete(numberProgressId(_n));
      await _pause(2600);
      if (_alive(run)) _exit();
      return;
    }
    await _pause(1800);
    if (!_alive(run)) return;
    setState(() => _reward = false);
    _startCount();
  }

  Future<void> _rewardCount() async {
    final run = _run;
    ref
        .read(completedWordsProvider.notifier)
        .markComplete(numberProgressId(_n));
    final hasPicture = _art.number(_n, 'picture') != null;
    // The last one counted ("three bananas"), then, after a breath, all of
    // them together ("three bananas"), then the celebration: the picture and
    // sparkles with their sound.
    await _say(_counted(_n));
    if (!_alive(run)) return;
    if (_hasThings) {
      await _pause(350);
      if (!_alive(run)) return;
      await _say(_counted(_n));
      if (!_alive(run)) return;
    }
    setState(() => _reward = true);
    _audio.sfx('sparkle');
    _audio.sfx('sentence_complete');
    await _pause(
      hasPicture ? PictureMorph.duration.inMilliseconds + 100 : 2600,
    );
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
    final picture = art.number(_n, 'picture');
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const PaperBackground(),
          if (!_valid)
            const Center(child: Text('This number is not available.'))
          else if (engine != null)
            SafeArea(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PictureMorph(
                    active: _reward && _countStage,
                    picture: picture,
                    child: PuzzleBoard(
                      key: ObjectKey(engine),
                      engine: engine,
                      mode: _countStage ? PuzzleMode.items : PuzzleMode.word,
                      topInset: _topInset,
                      patterns: patterns,
                      itemAsset: art.number(_n, 'item') ?? numberItemSvg(_n),
                      faces: art.faces,
                      demoFirst: _demo,
                      // With the sound off, show what would be said.
                      captionFor: ref.watch(soundEnabledProvider) || _countStage
                          ? null
                          : _saidBy,
                      hintAfter: hintAfter(young: ref.read(easyModeProvider)),
                      onHint: () => _audio.speak(
                        _countStage ? promptCount : promptNumber,
                      ),
                      onPickUp: _onPickUp,
                      onDrop: _onDrop,
                    ),
                  ),
                  if (_reward && (!_countStage || picture == null))
                    CheerOverlay(
                      names: _countStage
                          ? characterNames
                          : [
                              for (var i = 0; i < 3; i++)
                                characterNames[(_n + i * 3) % 8],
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
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(),
                  // While counting, the number stays in view with the running count.
                  if (_valid && _countStage)
                    Text(
                      _placed == 0 ? '$_n' : '$_placed',
                      key: const Key('count_display'),
                      style: TextStyle(
                        fontSize: 60,
                        height: 1.1,
                        fontVariations: fontWeightAxis(700),
                        color: pieceColor(_n - 1),
                      ),
                    ),
                  const Spacer(),
                  HomeButton(key: const Key('home'), onTap: _home),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
