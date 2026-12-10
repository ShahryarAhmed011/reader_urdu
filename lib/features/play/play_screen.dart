import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/age_plan.dart';
import '../../core/art_index.dart';
import '../../core/assets.dart';
import '../../core/audio/audio_service.dart';
import '../../core/content/models.dart';
import '../../core/letters.dart';
import '../../core/palette.dart';
import '../../core/phonemes.dart';
import '../../core/providers.dart';
import 'art_button.dart';
import 'effects.dart';
import 'guidance.dart';
import 'hanging.dart';
import 'puzzle_board.dart';
import 'rewards.dart';
import 'svg_motion.dart';
import 'puzzle_engine.dart';

/// Progress id for a completed sentence, stored alongside completed words.
String sentenceProgressId(String wordId) => 'sentence_$wordId';

/// Runs one round: spell the word, then complete its sentence.
class PlayScreen extends ConsumerStatefulWidget {
  const PlayScreen({
    super.key,
    required this.wordId,
    this.sentenceOnly = false,
  });

  final String wordId;

  /// Opened from the sentence cards (ages 4 to 5): go straight to completing
  /// the sentence, without spelling the word first.
  final bool sentenceOnly;

  @override
  ConsumerState<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends ConsumerState<PlayScreen> {
  static const _topInset = 80.0;

  /// The top strip kept clear in the sentence stage when the word built
  /// just before sits there with its character.
  static const _badgeInset = 128.0;

  WordEntry? _word;
  Catalog? _catalog;
  PuzzleEngine? _engine;
  bool _sentenceStage = false;

  /// Show the helping hand as soon as this stage's pieces scatter.
  bool _demo = false;
  bool _stampede = false;
  bool _reward = false;
  bool _missing = false;

  /// The sentence stage came straight after building the word: the word
  /// moves up to the top and stays there, and the sentence slides in.
  bool _afterWord = false;

  /// Bumped for each cheer of the finished word (its letters hop in a
  /// wave); 0 before it is finished.
  int _cheer = 0;

  /// The word drawn as the thing it spells (`words/<id>/word.svg`) and
  /// that drawing's viewBox, when the art has been delivered.
  String? _wordArt;
  Rect? _wordArtBox;

  /// The word art has taken the letters' place (from the burst on, and
  /// into the sentence stage, where it rides up to the top).
  bool _artOn = false;

  /// The frame time the word art appeared: its copy in the badge at the top
  /// carries on from there instead of starting again.
  Duration? _artSince;

  /// How the word art dances, from what moves in it (see [_ArtDance]).
  String _artDance = 'jelly';

  /// No word art yet: the letters squash together and turn into the word's
  /// picture, which bounces about, then turn back.
  bool _morph = false;

  /// Where the word was on screen, and each of its letters, for the
  /// sentence stage to carry it up.
  Rect? _lastWordRect;
  List<(String, Rect, int)> _lastLetters = const [];

  /// Runs [step] after [ms], unless the round has moved on.
  void _later(int run, int ms, VoidCallback step) =>
      Future<void>.delayed(Duration(milliseconds: ms), () {
        if (_alive(run)) step();
      });

  /// The praise lines said lately, across rounds, so the same few do not
  /// come round again too soon.
  static final List<String> _recentPraise = [];

  /// A praise line for the child's age, not one of the last few said.
  String _praise() {
    final lines = praiseForAge(ref.read(playerAgeProvider));
    final fresh = lines.where((l) => !_recentPraise.contains(l)).toList();
    final line = (fresh.isEmpty
        ? lines
        : fresh)[Random().nextInt((fresh.isEmpty ? lines : fresh).length)];
    _recentPraise.add(line);
    if (_recentPraise.length > 5) _recentPraise.removeAt(0);
    return line;
  }

  /// Bumped whenever the round moves on or the screen closes, so pending
  /// steps from an earlier stage stop.
  int _run = 0;

  late final AudioService _audio;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    CelebrationSprites.load();
    ref.read(catalogProvider.future).then((catalog) {
      if (!mounted) return;
      final word = catalog.wordById(widget.wordId);
      if (word == null) {
        setState(() => _missing = true);
        return;
      }
      _word = word;
      _catalog = catalog;
      widget.sentenceOnly ? _startSentence() : _startWord();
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

  bool _alive(int run) => mounted && run == _run;

  Future<void> _pause(int ms) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  /// Speaks and waits for the speech to finish, but never less than [minMs].
  Future<void> _say(String text, {int minMs = 0}) => Future.wait([
    _audio.speak(text).timeout(const Duration(seconds: 8), onTimeout: () {}),
    _pause(minMs),
  ]);

  Future<void> _startWord() async {
    final run = ++_run;
    final young = ref.read(easyModeProvider);
    final wordArt = _art.word(_word!.id, 'word');
    if (wordArt != null) {
      SvgMotionArt.viewBox(wordArt).then((box) {
        if (mounted) setState(() => _wordArtBox = box);
      });
      SvgMotionArt.danceOf(wordArt).then((dance) {
        if (mounted) _artDance = dance;
      });
    }
    setState(() {
      _cheer = 0;
      _artOn = false;
      _artSince = null;
      _morph = false;
      _wordArt = wordArt;
      _wordArtBox = null;
      _demo = young || firstTimeThisSession('word');
      _sentenceStage = false;
      _engine = PuzzleEngine.word(
        _word!.text,
        snapFactor: ref.read(snapFactorProvider),
      );
    });
    await _say(_word!.text, minMs: 1200);
    if (!_alive(run)) return;
    await _stampedeAndScatter(run);
  }

  /// The word's sentence at the size for the player's age.
  SentenceSpec get _sentence =>
      _word!.sentenceFor(ref.read(sentenceSizeProvider));

  Future<void> _startSentence() async {
    final run = ++_run;
    final s = _sentence;
    final young = ref.read(easyModeProvider);
    setState(() {
      _demo = young || firstTimeThisSession('sentence');
      _afterWord = _sentenceStage == false && _engine != null;
      _sentenceStage = true;
      _engine = PuzzleEngine.sentence(
        s.text,
        s.blanks,
        // The word just built is knocked loose with the others, anywhere on
        // the screen: it is not kept waiting at the top, under the word
        // shown there.
        decoys: [
          if (spareWordForAge(ref.read(playerAgeProvider))) ?_decoyWord(),
        ],
        snapFactor: ref.read(snapFactorProvider),
      );
    });
    await _say(s.text, minMs: 1800);
    if (!_alive(run)) return;
    await _stampedeAndScatter(run);
  }

  /// A spare word for the sentence: a word from another sentence, about as
  /// long as this sentence's blanks, that does not appear in this one.
  String? _decoyWord() {
    final catalog = _catalog;
    if (catalog == null) return null;
    final s = _sentence;
    final used = s.text
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z\s]'), '')
        .split(RegExp(r'\s+'))
        .toSet();
    final length =
        s.blanks.map((b) => b.length).reduce((a, b) => a + b) / s.blanks.length;
    final choices = {
      for (final w in catalog.words)
        for (final b in w.sentence.blanks)
          if (!used.contains(b.toLowerCase()) &&
              (b.length - length).abs() <= 1.5)
            b.toLowerCase(),
    }.toList()..sort();
    if (choices.isEmpty) return null;
    // The same spare word every time for a given sentence.
    final pick =
        _word!.id.codeUnits.fold(0, (a, c) => a * 31 + c) % choices.length;
    return choices[pick];
  }

  /// Tapping an empty slot plays what belongs there; a silent letter's
  /// outline is quiet, and quiets anything still playing.
  void _onSlotTap(int index) {
    if (_sentenceStage) {
      _audio.speak(_engine!.tokens[index].text);
      return;
    }
    final sound = _word!.soundFor(index);
    if (sound.isEmpty) {
      _audio.stop();
    } else {
      _play(sound);
    }
  }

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

  /// Bumped on every pick-up and drop, so an earlier repeat loop stops.
  int _hold = 0;
  int? _heldPiece;

  /// What is being said now (a letter's sound in the word stage, a word in
  /// the sentence stage), until it has finished: a piece snapped in straight
  /// after being picked up does not start it again on top of itself, and a
  /// reward waits for it rather than cutting it off.
  _Sounding? _sounding;

  /// Starts saying [what], unless it is already being said.
  Future<void> _play(String what) {
    final now = _sounding;
    if (now != null && !now.done && now.what == what) return now.future;
    final future = _sentenceStage
        ? _audio.speak(what)
        : _audio.letterSound(what);
    final sounding = _Sounding(what, future);
    _sounding = sounding;
    future.whenComplete(() => sounding.done = true).ignore();
    return future;
  }

  /// The silence between a dragged letter's pips.
  static const _pipGapMs = 150;

  /// Waits (a second at most) for what is being said to finish.
  Future<void> _letFinish() async {
    final now = _sounding;
    if (now == null || now.done) return;
    await now.future.timeout(const Duration(seconds: 1), onTimeout: () {});
  }

  /// While a piece is held, its sound repeats. A letter's sound comes as
  /// short pips, about three a second ("f-f-f-f"), for as long as it is
  /// dragged; a word (the sentence stage) is said whole, again and again
  /// ("dog, dog, dog"). The sound itself is the pick-up cue: no click plays
  /// over it.
  Future<void> _onPickUp(PuzzlePiece piece) async {
    // The parade's sounds, if still going, would cover the letter.
    _audio.stopSfx('stampede');
    _audio.stopSfx('whoosh');
    // Of twin letters (the a's of "animal"), the one picked up belongs in
    // the first free outline with its letter, so it says that one's sound.
    if (!_sentenceStage) _engine!.rehome(piece);
    final sound = _sentenceStage ? piece.text : _word!.soundFor(piece.home);
    if (sound.isEmpty) {
      // A silent letter: its 🤫 bubble shows, a soft click, nothing else.
      _audio.stop();
      _audio.sfx('pickup', volume: 0.25);
      return;
    }
    final hold = ++_hold;
    _heldPiece = piece.id;
    final rng = Random(piece.id * 7919 + hold);
    while (mounted && hold == _hold) {
      if (_sentenceStage) {
        await _play(
          sound,
        ).timeout(const Duration(seconds: 4), onTimeout: () {});
        if (!mounted || hold != _hold) return;
        await _pause(_pipGapMs);
      } else {
        // Variety, as a voice playing with the sound would: runs of two to
        // four quick ones climbing or falling ("b-b-b!"), then a breath.
        final run = 2 + rng.nextInt(3);
        final up = rng.nextBool();
        for (var i = 0; i < run; i++) {
          final step = up ? i : run - 1 - i;
          await _audio
              .letterSound(
                sound,
                short: true,
                variant: _pitchOrder[step % _pitchOrder.length],
              )
              .timeout(const Duration(seconds: 2), onTimeout: () {});
          if (!mounted || hold != _hold) return;
          await _pause(60 + rng.nextInt(60));
          if (!mounted || hold != _hold) return;
        }
        await _pause(_pipGapMs + 100 + rng.nextInt(150));
      }
    }
  }

  /// The drag pip's variants from low to high (see tool/make_phonemes.py:
  /// 2 is two semitones down, 0 the pip itself, 1 three up, 3 six up).
  static const _pitchOrder = [2, 0, 1, 3];

  void _onDrop(PuzzlePiece piece, bool snapped) {
    if (_heldPiece == piece.id) {
      // Letting go ends the repeats, but the sound already started is
      // heard to the end: a quick swipe still says its letter.
      _hold++;
      _heldPiece = null;
    }
    // Quiet clicks: the letters and words are what matter.
    if (!snapped) {
      _audio.sfx('drop', volume: 0.3);
      return;
    }
    _audio.sfx('snap', volume: 0.3);
    HapticFeedback.lightImpact();
    if (_engine!.isSolved) {
      _sentenceStage ? _rewardSentence() : _rewardWord();
      return;
    }
    if (piece.decoy) return;
    if (_sentenceStage) {
      // Said once more as it lands, unless it is still being said.
      _play(piece.text);
      return;
    }
    // A letter says its name as it lands ("bee"), unless it is silent
    // here (the e of "cake").
    if (_word!.soundFor(piece.slot!).isEmpty) return;
    final letter = piece.text.toLowerCase();
    final future = _audio.speak(
      letter.toUpperCase(),
      clip: letterNameClip(letter),
    );
    final sounding = _Sounding('name:$letter', future);
    _sounding = sounding;
    future.whenComplete(() => sounding.done = true).ignore();
  }

  /// Plays each sound of the word in turn, lighting the letters that make
  /// it: "b - aw - ll", with the s and h of "fish" lit together. Each sound
  /// starts just after the one before ends, so they run together into the
  /// word; a silent letter glows briefly and quietly.
  Future<void> _soundOut(int run) async {
    final engine = _engine!;
    final word = _word!;
    // The last letter's own sound first, then a breath.
    await _letFinish();
    await _pause(250);
    var i = 0;
    while (i < engine.tokens.length) {
      if (!_alive(run)) return;
      final (start, end) = word.soundGroup(i);
      engine.glow([
        for (var j = start; j < end; j++) ?engine.tokens[j].pieceId,
      ]);
      final sound = word.soundFor(start);
      if (sound.isEmpty) {
        await _pause(150);
      } else {
        final length = _audio.letterSoundLength(sound);
        final said = _audio
            .letterSound(sound)
            .timeout(const Duration(seconds: 2), onTimeout: () {});
        if (length != null) {
          // The next sound just after this one ends: never before it has
          // finished, even if it was slow to start.
          await Future.wait([
            said,
            _pause(length.inMilliseconds.clamp(0, 2000) + 130),
          ]);
        } else {
          // The device's own voice: wait until it has finished.
          await said;
          await _pause(100);
        }
      }
      i = end;
    }
    if (!_alive(run)) return;
    engine.glow(null);
  }

  Future<void> _rewardWord() async {
    final run = _run;
    // Sound it out, then, after a breath, the whole word on its own, then
    // the celebration.
    await _soundOut(run);
    if (!_alive(run)) return;
    await _pause(300);
    if (!_alive(run)) return;
    await _audio
        .speak(_word!.text)
        .timeout(const Duration(seconds: 8), onTimeout: () {});
    if (!_alive(run)) return;
    // A yellow puff swells over the word and bursts into stars. Under it
    // the word turns into its drawing (the thing it spells, moving), or,
    // without one, the letters hop in a wave. The bear jumps for joy.
    // Praise ("Great job!"), the word once more; then the word goes up to
    // the top for the sentence.
    final art = _wordArt != null && _wordArtBox != null;
    // The word's own drawing is its picture. Without one, a picture to
    // turn into, or (for words like "around") the sentence's scene.
    final hasPicture = art || _art.word(_word!.id, 'picture') != null;
    final showsScene =
        !art && _word!.abstract && _art.word(_word!.id, 'scene') != null;
    final morph = !art && hasPicture && !_word!.abstract;
    setState(() {
      _reward = true;
      _morph = morph;
    });
    _audio.sfx('sparkle');
    _later(run, StarBurst.burstAt.inMilliseconds, () {
      setState(() {
        if (art) {
          _artOn = true;
          // The time of the frame that first draws it (this runs just
          // before that frame builds).
          SchedulerBinding.instance.scheduleFrameCallback((_) {
            _artSince = SchedulerBinding.instance.currentSystemFrameTimeStamp;
          });
        } else if (!morph) {
          _cheer = 1;
        }
      });
      _audio.sfx('word_complete', volume: 1);
    });
    if (!art && !morph) _later(run, 1700, () => setState(() => _cheer = 2));
    final showMs = showsScene
        ? 4200
        : hasPicture
        ? 3500
        : 1600;
    // The whole celebration lasts [showMs], however long the speech takes.
    final shown = _pause(showMs);
    await _pause(900);
    if (!_alive(run)) return;
    await _say(_praise());
    if (!_alive(run)) return;
    if (hasPicture || showsScene) {
      await _pause(150);
      if (!_alive(run)) return;
      await _say(_word!.text);
    }
    await shown;
    if (!_alive(run)) return;
    // Ages 2 to 3 stop after the word; ages 4 to 5 go on to the sentence.
    if (ref.read(easyModeProvider)) {
      ref.read(completedWordsProvider.notifier).markComplete(_word!.id);
      _exit();
      return;
    }
    setState(() {
      _reward = false;
      _morph = false;
    });
    _startSentence();
  }

  Future<void> _rewardSentence() async {
    final run = _run;
    final progress = ref.read(completedWordsProvider.notifier);
    progress.markComplete(_word!.id);
    progress.markComplete(sentenceProgressId(_word!.id));
    // The last word heard out, then the whole sentence on its own, then the
    // scene and the celebration.
    await _letFinish();
    await _pause(250);
    if (!_alive(run)) return;
    await _audio
        .speak(_sentence.text)
        .timeout(const Duration(seconds: 8), onTimeout: () {});
    if (!_alive(run)) return;
    setState(() => _reward = true);
    _audio.sfx('sparkle');
    _audio.sfx('sentence_complete', volume: 1);
    final hasScene = _art.word(_word!.id, 'scene') != null;
    final shown = _pause(hasScene ? 4200 : 2800);
    await _pause(900);
    if (!_alive(run)) return;
    await _say(_praise());
    await shown;
    if (!_alive(run)) return;
    _exit();
  }

  /// Three characters for a word, chosen by the word so it is always the same.
  List<String> _cheerers() {
    if (_sentenceStage) return characterNames;
    final start = _word!.text.codeUnits.fold(0, (a, b) => a + b);
    return [
      for (var i = 0; i < 3; i++)
        characterNames[(start + i * 3) % characterNames.length],
    ];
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
    // Abstract words get the sentence scene instead of a picture.
    final picture = _word == null || _word!.abstract
        ? null
        : art.word(_word!.id, 'picture');
    final scene = _word == null ? null : art.word(_word!.id, 'scene');
    final hasWordArt = _wordArt != null && _wordArtBox != null;
    // Where the word's letters are: the burst starts there and the
    // character lands there.
    Rect? wordRect;
    if (engine != null && !_sentenceStage) {
      for (final t in engine.tokens) {
        if (t.slot.isEmpty) continue;
        wordRect = wordRect?.expandToInclude(t.slot) ?? t.slot;
      }
      _lastWordRect = wordRect;
      _lastLetters = [
        for (final p in engine.pieces)
          (p.text, engine.tokens[p.home].slot, p.id),
      ];
    }
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const PaperBackground(),
          if (_missing)
            const Center(child: Text('This word is not available.'))
          else if (engine != null)
            SafeArea(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PictureMorph(
                    active: _morph && _reward && !_sentenceStage,
                    picture: _sentenceStage ? null : picture,
                    child: _SlideIn(
                      key: ObjectKey(engine),
                      from: _sentenceStage && _afterWord,
                      child: PuzzleBoard(
                        key: ObjectKey(engine),
                        engine: engine,
                        mode: _sentenceStage
                            ? PuzzleMode.sentence
                            : PuzzleMode.word,
                        topInset: _sentenceStage && _afterWord
                            ? _badgeInset
                            : _topInset,
                        patterns: patterns,
                        faces: art.faces,
                        demoFirst: _demo,
                        // A sound spelled with two letters (the s and h of
                        // "fish") lights up when one of them is held: the
                        // held letter's own outline, and its partner's.
                        partnersOf: _sentenceStage
                            ? null
                            : (p) {
                                final (start, end) = _word!.soundGroup(p.home);
                                if (end - start < 2) return const {};
                                return {for (var j = start; j < end; j++) j};
                              },
                        onSlotTap: _onSlotTap,
                        captionFor: (p) {
                          final soundOff = !ref.watch(soundEnabledProvider);
                          if (_sentenceStage) return soundOff ? p.text : null;
                          final sound = _word!.soundFor(p.home);
                          // A silent letter says so, rather than seeming broken.
                          if (sound.isEmpty) return '🤫';
                          // With the sound off, show what would be said.
                          return soundOff ? soundLabel(sound) : null;
                        },
                        hintAfter: hintAfter(young: ref.read(easyModeProvider)),
                        onHint: () => _audio.speak(
                          _sentenceStage ? promptSentence : promptLetters,
                        ),
                        onPickUp: _onPickUp,
                        onDrop: _onDrop,
                        cheer: _sentenceStage ? 0 : _cheer,
                        hideWord: _artOn && !_sentenceStage,
                      ),
                    ),
                  ),
                  // The word as the thing it spells, in the letters' place.
                  if (_artOn && !_sentenceStage && wordRect != null)
                    Positioned.fromRect(
                      rect: wordArtRect(wordRect, _wordArtBox!),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 1.14, end: 1),
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.elasticOut,
                        builder: (context, k, child) =>
                            Transform.scale(scale: k, child: child),
                        child: _ArtDance(
                          style: _artDance,
                          child: SvgMotionArt(
                            _wordArt!,
                            key: const Key('word_art'),
                            motions: ArtMotions.word,
                            since: _artSince,
                          ),
                        ),
                      ),
                    ),
                  // The word just built, carried up to the top by its
                  // character while the sentence slides in.
                  if (_sentenceStage && _afterWord && _lastWordRect != null)
                    _WordBadge(
                      letters: _lastLetters,
                      from: _lastWordRect!,
                      character: _cheerers().first,
                      patterns: patterns,
                      art: _artOn ? _wordArt : null,
                      artBox: _wordArtBox,
                      artSince: _artSince,
                    ),
                  // A word with its own drawing celebrates with that alone.
                  if (_reward &&
                      scene != null &&
                      (_sentenceStage || (_word!.abstract && !hasWordArt)))
                    SceneOverlay(scene: scene, sentence: _sentence.text)
                  else if (_reward &&
                      (_sentenceStage || (picture == null && !hasWordArt)))
                    CheerOverlay(names: _cheerers()),
                  if (_reward)
                    StarBurst(
                      // What tests and the demo tour wait for.
                      // (The picture has that key when the word turns into
                      // its picture instead.)
                      key: _sentenceStage || _morph
                          ? null
                          : const Key('reward_picture'),
                      origin: _sentenceStage ? null : wordRect?.center,
                      puff: wordRect == null ? null : wordRect.height * 0.5,
                    ),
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

/// A sound being said, and whether it has finished.
class _Sounding {
  _Sounding(this.what, this.future);

  final String what;
  final Future<void> future;
  bool done = false;
}

/// The sentence board sliding in from the left, when it follows the word:
/// it waits while the word goes up to the top, then slides in.
class _SlideIn extends StatefulWidget {
  const _SlideIn({super.key, required this.from, required this.child});

  final bool from;
  final Widget child;

  @override
  State<_SlideIn> createState() => _SlideInState();
}

class _SlideInState extends State<_SlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
    value: widget.from ? 0 : 1,
  );
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    if (widget.from) {
      _wait = Timer(const Duration(milliseconds: 650), () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _wait?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) => FractionalTranslation(
      translation: Offset(-1 + Curves.easeOutCubic.transform(_c.value), 0),
      child: child,
    ),
    child: widget.child,
  );
}

/// The word that was just built, in its letters' own colours: carried from
/// where it was up to the top of the screen, where it hangs from two chains
/// and swings slowly while the sentence is filled.
class _WordBadge extends StatelessWidget {
  const _WordBadge({
    required this.letters,
    required this.from,
    required this.character,
    required this.patterns,
    this.art,
    this.artBox,
    this.artSince,
  });

  /// The word's drawing, carried up instead of its letters when the word
  /// turned into it, still playing from where it was ([artSince]).
  final String? art;
  final Rect? artBox;
  final Duration? artSince;

  /// Each letter, where it was, and its piece id (which sets its colour).
  final List<(String, Rect, int)> letters;
  final Rect from;
  final String character;
  final List<ui.Image> patterns;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(
      builder: (context, box) {
        // At the top, inside the strip the sentence's pieces keep clear
        // of (see _badgeInset), with room above for the character's head.
        const height = 68.0;
        final width = from.width * height / from.height;
        final to = Rect.fromLTWH(
          (box.maxWidth - width) / 2,
          height * 0.5,
          width,
          height,
        );
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutCubic,
          builder: (context, t, _) {
            final rect = Rect.lerp(from, to, t)!;
            final sign = _sign(rect);
            // On its way up it just flies; once there it hangs from its
            // chains and swings slowly.
            return Stack(
              key: const Key('word_badge'),
              clipBehavior: Clip.none,
              children: [
                if (t < 1)
                  Positioned.fromRect(rect: rect, child: sign)
                else
                  Positioned.fill(
                    child: HangingSign(
                      rect: to,
                      still: MediaQuery.of(context).disableAnimations,
                      child: sign,
                    ),
                  ),
              ],
            );
          },
        );
      },
    ),
  );

  /// The word drawn at [rect] (its drawing, or its letters), laid out
  /// inside a box the size of [rect].
  Widget _sign(Rect rect) {
    final k = rect.height / from.height;
    final fontSize = rect.height;
    final style = TextStyle(
      fontFamily: appFont,
      fontSize: fontSize,
      height: 1.0,
      fontVariations: fontWeightAxis(700),
    );
    final art = this.art, artBox = this.artBox;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (art != null && artBox != null)
          Positioned.fromRect(
            rect: wordArtRect(rect, artBox).shift(-rect.topLeft),
            child: SvgMotionArt(art, motions: ArtMotions.word, since: artSince),
          )
        else
          for (final (text, slot, id) in letters)
            Positioned.fromRect(
              rect: Rect.fromLTWH(
                (slot.left - from.left) * k,
                (slot.top - from.top) * k,
                slot.width * k,
                slot.height * k,
              ),
              child: Glyph(
                text,
                style,
                color: pieceColor(id),
                strokeColor: darken(pieceColor(id)),
                strokeWidth: fontSize * 0.07,
                pattern: patterns.isEmpty
                    ? null
                    : patterns[id % patterns.length],
                patternTile: fontSize * 0.42,
              ),
            ),
      ],
    );
  }
}

/// Where a word's drawing goes so its letters sit on the word's letters at
/// [word]: the artist set the letters 300 units tall along the bottom of
/// the drawing, centred, with room above for what stands on them.
Rect wordArtRect(Rect word, Rect artBox) {
  final k = word.height / 300;
  final width = artBox.width * k, height = artBox.height * k;
  return Rect.fromLTWH(
    word.center.dx - width / 2,
    word.bottom - height,
    width,
    height,
  );
}

/// The word art, alive: the whole drawing moves the way its thing would,
/// on top of the parts that move in it. [style]: `bounce` (a ball), `swim`
/// (a fish), `wiggle` (a wagging dog), `pulse` (the sun), `jelly` (a cake,
/// and anything else).
class _ArtDance extends StatefulWidget {
  const _ArtDance({required this.style, required this.child});

  final String style;
  final Widget child;

  @override
  State<_ArtDance> createState() => _ArtDanceState();
}

class _ArtDanceState extends State<_ArtDance>
    with SingleTickerProviderStateMixin {
  /// Null for art that brings its own animation (style `none`).
  AnimationController? _c;

  @override
  void initState() {
    super.initState();
    if (widget.style == 'none') return;
    _c = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: switch (widget.style) {
          'bounce' => 900,
          'swim' => 1600,
          'wiggle' => 620,
          'pulse' => 1400,
          _ => 850,
        },
      ),
    )..repeat();
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c == null) return widget.child;
    return _dance(c);
  }

  Widget _dance(AnimationController c) => AnimatedBuilder(
    animation: c,
    builder: (context, child) {
      final a = c.value * 2 * pi;
      switch (widget.style) {
        case 'bounce':
          // Up, and a squash as it lands.
          final up = sin(c.value * pi);
          final land = c.value < 0.12 ? sin(c.value / 0.12 * pi) : 0.0;
          return FractionalTranslation(
            translation: Offset(0, -up * 0.07),
            child: Transform(
              alignment: Alignment.bottomCenter,
              transform: Matrix4.diagonal3Values(
                1 + land * 0.06,
                1 - land * 0.07,
                1,
              ),
              child: child,
            ),
          );
        case 'swim':
          // Along and back, tilting like a swimming fish.
          return FractionalTranslation(
            translation: Offset(sin(a) * 0.035, cos(a * 2) * 0.012),
            child: Transform.rotate(angle: cos(a) * 0.06, child: child),
          );
        case 'wiggle':
          return Transform.rotate(
            alignment: Alignment.bottomCenter,
            angle: sin(a) * 0.05,
            child: Transform.scale(
              scale: 1 + sin(a * 2).abs() * 0.02,
              child: child,
            ),
          );
        case 'pulse':
          return Transform.rotate(
            angle: sin(a) * 0.04,
            child: Transform.scale(
              scale: 1 + (sin(a) + 1) * 0.025,
              child: child,
            ),
          );
        default:
          // Wobbling like a jelly.
          return Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.diagonal3Values(
              1 + sin(a) * 0.035,
              1 - sin(a) * 0.04,
              1,
            ),
            child: child,
          );
      }
    },
    child: widget.child,
  );
}
