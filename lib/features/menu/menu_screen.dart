import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/age_plan.dart';
import '../../core/art_index.dart';
import '../../core/assets.dart';
import '../../core/content/models.dart';
import '../../core/letters.dart';
import '../../core/providers.dart';
import '../numbers/number_screen.dart' show numberProgressId;
import '../play/play_screen.dart' show sentenceProgressId;
import 'meadow.dart';
import 'meadow_parts.dart';
import 'pip.dart';

/// A card on the home screen: a word, a sentence, a number or a letter of
/// the alphabet.
class _Item {
  const _Item.word(WordEntry this.word, {this.sentence = false})
    : number = null,
      alpha = null;
  const _Item.number(int this.number)
    : word = null,
      alpha = null,
      sentence = false;
  const _Item.letter(String this.alpha)
    : word = null,
      number = null,
      sentence = false;

  /// A sentence card for [word], rather than its word card.
  final bool sentence;
  final int? number;

  /// A letter card: the small letter, a to z.
  final String? alpha;
  final WordEntry? word;

  /// The letter this card files under on the bunting, or '' for none.
  String get letter =>
      alpha ??
      (number == null && word != null ? word!.text[0].toLowerCase() : '');

  /// What Pip says when the card comes to the middle.
  String get spoken => number != null
      ? numberName(number!)
      : alpha != null
      ? alpha!.toUpperCase()
      : word != null
      ? word!.text
      : '';

  /// The recording of [spoken], when it is not simply the text: a letter's
  /// name.
  String? get clip => alpha == null ? null : letterNameClip(alpha!);
}

/// The home screen, "Word Meadow": cards on a curved carousel in a sunny
/// meadow, with Pip the reading buddy, an alphabet bunting and a level tray.
class MenuScreen extends ConsumerStatefulWidget {
  const MenuScreen({super.key, this.level});

  /// The level to open on, chosen on the category screen. Null: the first
  /// level for the player's age.
  final int? level;

  @override
  ConsumerState<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends ConsumerState<MenuScreen> {
  /// Pip greets once each time the app opens.
  static bool _greeted = false;

  /// The level picked on the tray. Null: the first level for the player's
  /// age.
  int? _level;

  /// Index of the card in the middle. Null: not chosen yet, so start on the
  /// first card not yet done.
  int? _idx;
  PipMood _mood = PipMood.idle;
  int _moodId = 0;
  String? _say;
  Timer? _moodTimer, _sayTimer;

  @override
  void initState() {
    super.initState();
    final chosen = widget.level;
    if (chosen != null) {
      // Arrived from the category screen, which has just said the name.
      _level = chosen;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _pip(PipMood.wave, const Duration(milliseconds: 1600));
        _speak('${levelName(chosen)}!', const Duration(milliseconds: 1800));
      });
    } else if (!_greeted) {
      _greeted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _pip(PipMood.wave, const Duration(milliseconds: 1900));
        _speak('Hi! Let’s read a word!', const Duration(milliseconds: 3800));
      });
    }
  }

  @override
  void dispose() {
    _moodTimer?.cancel();
    _sayTimer?.cancel();
    super.dispose();
  }

  void _sfx(String name) => ref.read(audioServiceProvider).sfx(name);

  /// Pip does [mood] for [length], then goes back to idle.
  void _pip(PipMood mood, Duration length) {
    _moodTimer?.cancel();
    setState(() {
      _mood = mood;
      _moodId++;
    });
    _moodTimer = Timer(length, () {
      if (mounted) setState(() => _mood = PipMood.idle);
    });
  }

  /// Pip's bubble shows [text] for [length]. [voice] is said aloud, from the
  /// recording [clip] when given.
  void _speak(String text, Duration length, {String? voice, String? clip}) {
    _sayTimer?.cancel();
    setState(() => _say = text);
    _sayTimer = Timer(length, () {
      if (mounted) setState(() => _say = null);
    });
    if (voice != null && voice.isNotEmpty) {
      ref.read(audioServiceProvider).speak(voice, clip: clip);
    }
  }

  List<_Item> _itemsFor(Catalog catalog, int level) {
    final young = ref.watch(easyModeProvider);
    if (level == lettersLevel) {
      // Every age gets A to Z; the round itself changes with age.
      return [for (final l in alphabet.split('')) _Item.letter(l)];
    }
    if (level == numbersLevel) {
      // Age 2 has 1 to 5, age 3 to 10, age 4 to 30, ages 5 and 6 to 100.
      final last = min(
        lastNumberForAge(ref.watch(playerAgeProvider)),
        lastNumber,
      );
      return [for (var n = 1; n <= last; n++) _Item.number(n)];
    }
    if (young) {
      // Ages 3 and under: one set of short picture words, from every level,
      // simplest first (see [Catalog.young]).
      return [for (final w in catalog.youngWords) _Item.word(w)];
    }
    // Ages 4 and up: the words for the age, shortest first. The Sentences
    // level is the same words' sentences.
    final words = wordsForAge(catalog, ref.watch(playerAgeProvider));
    final sentences = level == sentencesLevel;
    return [for (final w in words) _Item.word(w, sentence: sentences)];
  }

  /// The levels for the player's age, in the order the age plan gives them.
  /// A word level shows only when the catalog has words for it.
  List<int> _levels(Catalog catalog) =>
      availableLevels(catalog, ref.watch(playerAgeProvider));

  /// The level on show: the one picked, or the age's first.
  int _levelOf(List<int> levels) =>
      _level != null && levels.contains(_level) ? _level! : levels.first;

  bool _done(_Item it) {
    final completed = ref.read(completedWordsProvider);
    if (it.alpha != null) {
      return completed.contains(letterProgressId(it.alpha!));
    }
    if (it.number != null) {
      return completed.contains(numberProgressId(it.number!));
    }
    if (it.word == null) return false;
    return it.sentence
        ? completed.contains(sentenceProgressId(it.word!.id))
        : completed.contains(it.word!.id);
  }

  void _setLevel(int level) {
    _sfx('dial_click');
    setState(() {
      _level = level;
      _idx = null;
    });
    final name = levelName(level);
    _pip(PipMood.wave, const Duration(milliseconds: 1800));
    _speak('$name!', const Duration(milliseconds: 1600), voice: name);
  }

  /// Brings card [i] to the middle and says its word.
  void _go(List<_Item> items, int i) {
    if (items.isEmpty) return;
    final j = ((i % items.length) + items.length) % items.length;
    if (j == _idx) return;
    _sfx('carousel_tick');
    setState(() => _idx = j);
    final item = items[j];
    _speak(
      '${item.spoken}!',
      const Duration(milliseconds: 1600),
      voice: item.spoken,
      clip: item.clip,
    );
  }

  void _open(_Item item) {
    _sfx('card_tap');
    if (item.alpha != null) {
      context.push('/letter/${item.alpha}');
    } else if (item.number != null) {
      context.push('/number/${item.number}');
    } else if (item.sentence) {
      context.push('/play/${item.word!.id}?mode=sentence');
    } else {
      context.push('/play/${item.word!.id}');
    }
  }

  void _flag(List<_Item> items, String letter) {
    final i = items.indexWhere((it) => it.letter == letter);
    if (i >= 0) {
      _go(items, i);
    } else {
      _pip(PipMood.shh, const Duration(milliseconds: 2000));
      _speak(
        '“$letter” words are coming soon!',
        const Duration(milliseconds: 2000),
      );
    }
  }

  /// The level parrot (a parrot on a round button that changes the level
  /// when tapped) is hidden for now: a second Pip stands in the bottom right
  /// corner instead, and what to learn is changed on the "What do you want
  /// to learn?" screen, through the back button. Set this to true to bring
  /// the parrot back.
  static const _showLevelParrot = false;

  /// A tap on either Pip: both giggle.
  void _tickle() {
    _pip(PipMood.giggle, const Duration(milliseconds: 1300));
    _speak('Hee hee! That tickles!', const Duration(milliseconds: 1800));
  }

  /// Back to the choice of what to learn.
  void _back() {
    _sfx('button');
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/categories');
    }
  }

  @override
  Widget build(BuildContext context) {
    // A new age brings its own levels: start again on its first.
    ref.listen(playerAgeProvider, (previous, age) {
      if (previous != age) {
        setState(() {
          _level = null;
          _idx = null;
        });
      }
    });
    ref.watch(completedWordsProvider);
    final catalog = ref.watch(catalogProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFA9E0EE),
      body: switch (catalog) {
        AsyncData(:final value) => _home(value),
        AsyncError(:final error) => Center(
          child: Text('Could not load the words.\n$error'),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _home(Catalog catalog) {
    final levels = _levels(catalog);
    final level = _levelOf(levels);
    final items = _itemsFor(catalog, level);
    // Until a card is chosen, start on the first one not yet played.
    final firstNew = items.indexWhere((it) => !_done(it));
    final idx = items.isEmpty
        ? 0
        : (_idx ?? (firstNew < 0 ? 0 : firstNew)).clamp(0, items.length - 1);
    final still = MediaQuery.of(context).disableAnimations;
    // Letter cards draw their letter like a puzzle piece, face and all.
    final patterns = ref.watch(patternsProvider).value ?? const [];
    final faces = (ref.watch(artIndexProvider).value ?? ArtIndex.empty).faces;

    return LayoutBuilder(
      builder: (context, box) {
        final screen = box.biggest;
        final m = MeadowMetrics.of(screen);
        final pad = MediaQuery.paddingOf(context);

        // Bunting: which letters have words, which are all read.
        final open = {
          for (final it in items)
            if (it.letter.isNotEmpty) it.letter,
        };
        final done = {
          for (final l in open)
            if (items.where((it) => it.letter == l).every(_done)) l,
        };
        final current = items.isEmpty ? '' : items[idx].letter;

        return Stack(
          fit: StackFit.expand,
          children: [
            MeadowBackdrop(m: m, still: still),

            // The card carousel. Swipe to move; tap the middle card to play
            // it, a side card to bring it to the middle.
            Positioned(
              left: 0,
              right: 0,
              top: m['cardT'] - 20 * m.s,
              height: m['cardH'] + 60 * m.s,
              child: MeadowCarousel(
                key: ValueKey(level),
                m: m,
                // It stops at the last card rather than coming round to the
                // first again.
                endless: false,
                count: items.length,
                index: idx,
                still: still,
                onSettled: (i) => _go(items, i),
                builder: (i, centre) => _MeadowCard(
                  m: m,
                  item: items[i],
                  colours: Meadow.cardColours[i % Meadow.cardColours.length],
                  levelName: levelName(level),
                  done: _done(items[i]),
                  picture: _pictureFor(items[i]),
                  sentence: items[i].sentence
                      ? items[i].word!.sentenceFor(
                          ref.watch(sentenceSizeProvider),
                        )
                      : null,
                  figure: _figureFor(items[i], i, patterns, faces),
                ),
                onTap: (i, centre) => centre ? _open(items[i]) : _go(items, i),
              ),
            ),
            // The alphabet bunting.
            Positioned(
              left: pad.left + m['buntL'],
              right: pad.right + m['buntR'],
              top: m['buntT'],
              child: MeadowClock(
                still: still,
                builder: (context, t) => Bunting(
                  m: m,
                  open: open,
                  done: done,
                  current: current,
                  seconds: t,
                  onFlag: (l) => _flag(items, l),
                ),
              ),
            ),

            // Back to what to learn, top left.
            Positioned(
              left: pad.left + 14 * m.s,
              top: 12 * m.s,
              child: MeadowRoundButton(
                key: const Key('home_back'),
                size: m['gu'],
                label: 'Back',
                translucent: true,
                onTap: _back,
                child: const Icon(Icons.arrow_back_rounded, color: Meadow.ink),
              ),
            ),

            // Bottom right: a second Pip for now, facing the first. The
            // level parrot takes this corner when [_showLevelParrot] is on.
            if (_showLevelParrot)
              Positioned(
                right: pad.right + m['trayR'],
                bottom: m['trayB'],
                child: MeadowClock(
                  still: still,
                  builder: (context, t) => _LevelParrot(
                    m: m,
                    levels: levels,
                    level: level,
                    onLevel: _setLevel,
                    seconds: t,
                  ),
                ),
              )
            else
              Positioned(
                right: pad.right + m['pipL'],
                bottom: m['pipB'],
                child: Semantics(
                  button: true,
                  label: 'Pip, your reading buddy',
                  child: GestureDetector(
                    key: const Key('pip_right'),
                    onTap: _tickle,
                    // Mirrored, so the two Pips wave towards each other.
                    child: Transform.flip(
                      flipX: true,
                      child: Pip(
                        width: m['pip'],
                        mood: _mood,
                        moodId: _moodId,
                        still: still,
                      ),
                    ),
                  ),
                ),
              ),

            // Pip and the speech bubble, bottom left.
            Positioned(
              left: pad.left + m['pipL'],
              bottom: m['pipB'],
              child: Semantics(
                button: true,
                label: 'Pip, your reading buddy',
                child: GestureDetector(
                  key: const Key('pip'),
                  onTap: _tickle,
                  child: Pip(
                    width: m['pip'],
                    mood: _mood,
                    moodId: _moodId,
                    still: still,
                  ),
                ),
              ),
            ),
            if (_say != null)
              Positioned(
                left: pad.left + m['bubL'],
                bottom: m['bubB'],
                child: PipBubble(
                  text: _say!,
                  fontSize: m['bubF'],
                  maxWidth: m['bubW'],
                  padding: EdgeInsets.symmetric(
                    horizontal: m['bubPH'],
                    vertical: m['bubPV'],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// A letter card, and a number card with no art of its own, show the
  /// letter or number itself as characters.
  Widget? _figureFor(
    _Item it,
    int i,
    List<ui.Image> patterns,
    Map<String, String>? faces,
  ) {
    final text = it.alpha != null
        ? it.alpha!.toUpperCase()
        : it.number != null && _pictureFor(it) == null
        ? '${it.number}'
        : null;
    if (text == null) return null;
    return GlyphCharacters(
      text: text,
      colour: i,
      patterns: patterns,
      faces: faces,
    );
  }

  String? _pictureFor(_Item it) {
    final art = ref.watch(artIndexProvider).value ?? ArtIndex.empty;
    // A letter card shows the letter itself, as a character.
    if (it.alpha != null) return null;
    // A number with no card art (11 and up) shows the number itself.
    if (it.number != null) return art.number(it.number!, 'card');
    if (it.word == null) return uiSvg('icon_lock');
    return it.sentence
        ? art.word(it.word!.id, 'scene')
        : art.word(it.word!.id, 'card');
  }
}

/// One card: a picture on a tinted circle, the word with its first letter in
/// colour, a level chip, and a sticker once it has been played.
class _MeadowCard extends StatelessWidget {
  const _MeadowCard({
    required this.m,
    required this.item,
    required this.colours,
    required this.levelName,
    required this.done,
    required this.picture,
    this.sentence,
    this.figure,
  });

  final MeadowMetrics m;
  final _Item item;

  /// A sentence card's sentence, at the size for the player's age.
  final SentenceSpec? sentence;
  final (Color, Color) colours;
  final String levelName;
  final bool done;
  final String? picture;

  /// Drawn in the circle instead of a [picture]: a letter character.
  final Widget? figure;

  @override
  Widget build(BuildContext context) {
    final (tint, accent) = colours;
    final word = item.word;
    final label = item.sentence
        ? 'Sentence: ${sentence!.text}'
        : item.alpha != null
        ? 'Letter ${item.spoken}'
        : item.spoken;
    return MeadowCardShell(
      m: m,
      label: label,
      tint: tint,
      title: _text(accent),
      chip: item.sentence ? 'Sentence' : levelName,
      picture: picture,
      figure: figure,
      picturePadding: item.sentence ? 0.02 : 0.06,
      done: done,
      // Only a finished card has a sticker.
      doneKey: !done
          ? null
          : Key(
              item.alpha != null
                  ? 'star_letter_${item.alpha}'
                  : item.number != null
                  ? 'star_number_${item.number}'
                  : item.sentence
                  ? 'star_sentence_${word!.id}'
                  : 'star_${word!.id}',
            ),
    );
  }

  Widget _text(Color accent) {
    final word = item.word;
    TextStyle style(double size) => TextStyle(
      fontFamily: 'Andika',
      fontWeight: FontWeight.w700,
      fontSize: size,
      height: 1.05,
      letterSpacing: size * 0.02,
      color: Meadow.ink,
    );
    if (item.sentence) {
      return FittedBox(
        child: SizedBox(
          width: m['cardW'] * 0.9,
          child: Text(
            _gapped(sentence!),
            key: Key('sentence_card_${word!.id}'),
            textAlign: TextAlign.center,
            maxLines: 3,
            style: style(m['word'] * 0.32),
          ),
        ),
      );
    }
    // A letter card reads "Bb": the capital in colour, then the small letter.
    final text = item.alpha != null
        ? '${item.alpha!.toUpperCase()}${item.alpha}'
        : item.number != null
        ? '${item.number}'
        : word!.text;
    return FittedBox(
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: text.substring(0, 1),
              style: TextStyle(color: accent),
            ),
            TextSpan(text: text.substring(1)),
          ],
        ),
        key: Key(
          item.alpha != null
              ? 'card_letter_${item.alpha}'
              : item.number != null
              ? 'card_number_${item.number}'
              : 'card_${word!.id}',
        ),
        style: style(m['word']),
      ),
    );
  }

  /// The sentence with each blank shown as a gap.
  static String _gapped(SentenceSpec sentence) {
    var text = sentence.text;
    for (final b in sentence.blanks) {
      text = text.replaceFirst(
        RegExp('\\b${RegExp.escape(b)}\\b', caseSensitive: false),
        '_' * b.length,
      );
    }
    return text;
  }
}

/// The level parrot, for the bottom right corner (hidden for now): a parrot
/// standing on a round button that shows the level on show as one big sign
/// on its colour. A tap goes to the next level: the parrot hops, flaps and
/// turns to face the other way, and the sign pops over. While waiting it
/// sways a little, and now and then it flutters its wing, inviting a tap.
class _LevelParrot extends StatefulWidget {
  const _LevelParrot({
    required this.m,
    required this.levels,
    required this.level,
    required this.onLevel,
    required this.seconds,
  });

  final MeadowMetrics m;
  final List<int> levels;
  final int level;
  final ValueChanged<int> onLevel;

  /// The home screen's animation clock, in seconds (always 0 with reduced
  /// motion).
  final double seconds;

  /// How often the parrot flutters, in seconds. Half a cycle after the wave
  /// along the bunting, so the two take turns.
  static const inviteEvery = 9.0;

  /// The parrot's art box, and the shoulder its wing turns about.
  static const _art = Size(240, 300);
  static const _shoulder = Offset(100, 146);

  static const _colours = {
    wordsLevel: Color(0xFF5FD0B0),
    numbersLevel: Color(0xFFC2ADF3),
    sentencesLevel: Color(0xFFFFC94A),
    lettersLevel: Color(0xFFFF9EB5),
  };

  @override
  State<_LevelParrot> createState() => _LevelParrotState();
}

class _LevelParrotState extends State<_LevelParrot>
    with SingleTickerProviderStateMixin {
  MeadowMetrics get m => widget.m;

  /// One hop: up, round to face the other way, and down again.
  late final AnimationController _hop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 640),
    value: 1,
  );

  /// The parrot starts facing the cards, and turns round with every level.
  bool _facesLeft = true;
  bool _pressed = false;

  @override
  void dispose() {
    _hop.dispose();
    super.dispose();
  }

  /// On to the next level, round and round, with a hop and a turn.
  void _next() {
    setState(() => _facesLeft = !_facesLeft);
    if (MediaQuery.of(context).disableAnimations) {
      _hop.value = 1;
    } else {
      _hop.forward(from: 0);
    }
    final levels = widget.levels;
    final i = levels.indexOf(widget.level);
    widget.onLevel(levels[(i + 1) % levels.length]);
  }

  @override
  Widget build(BuildContext context) {
    final level = widget.level;
    final colour = _LevelParrot._colours[level] ?? Meadow.green;
    // The button, and the parrot standing on it.
    final d = m['lvl'] * (m.phone ? 1.25 : 1.2);
    final bird = Size(
      d * (m.phone ? 0.92 : 1.05),
      d * (m.phone ? 0.92 : 1.05) * 300 / 240,
    );
    final overlap = d * 0.07;

    return Semantics(
      button: true,
      label:
          'Level: ${level == lettersLevel ? 'Letters A to Z' : levelName(level)}. '
          'Tap for the next level',
      child: GestureDetector(
        key: const Key('level_watch'),
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: _next,
        child: SizedBox(
          width: max(d, bird.width),
          height: d + bird.height - overlap,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              // The button: the level on show, its sign on its colour.
              AnimatedScale(
                scale: _pressed ? 0.92 : 1,
                duration: Duration(milliseconds: _pressed ? 90 : 240),
                curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
                child: Container(
                  width: d,
                  height: d,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Color(0x1A1F2A44), offset: Offset(0, 5)),
                      BoxShadow(
                        color: Color(0x291F2A44),
                        blurRadius: 24,
                        offset: Offset(0, 12),
                      ),
                    ],
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOut,
                    width: d * 0.8,
                    height: d * 0.8,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colour,
                      shape: BoxShape.circle,
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      switchInCurve: Curves.easeOutBack,
                      transitionBuilder: (child, animation) => ScaleTransition(
                        scale: animation,
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                      child: SizedBox(
                        key: Key('level_on_$level'),
                        width: d * 0.48,
                        height: d * 0.48,
                        child: FittedBox(child: _sign(level)),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                width: bird.width,
                height: bird.height,
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _hop,
                    builder: (context, _) => _parrot(bird),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The parrot now: where it is in its hop and turn, how far its wing is
  /// up, and its small idle sway.
  Widget _parrot(Size bird) {
    final h = _hop.value;
    final t = widget.seconds;
    // Up and down again, with a small squash on landing.
    var lift = sin(pi * h) * bird.height * 0.24;
    final landing = ((h - 0.84) / 0.16).clamp(0.0, 1.0);
    final squash = h < 1 ? 1 - 0.08 * sin(pi * landing) : 1.0;
    // Round to face the other way, in the air.
    final round = Curves.easeInOut.transform(h);
    final from = _facesLeft ? 0.0 : pi, to = _facesLeft ? pi : 0.0;
    final turn = from + (to - from) * round;
    // Three flaps on the way.
    var wing = h < 1 ? sin(pi * h * 3).abs() * 0.75 : 0.0;
    var sway = 0.0;
    if (t > 0 && h == 1) {
      // Waiting: a slow sway, and now and then a flutter and a little hop.
      sway = sin(t * 1.3) * 0.03;
      final p =
          (t + _LevelParrot.inviteEvery / 2) % _LevelParrot.inviteEvery / 0.8;
      if (p < 1) {
        wing = sin(pi * p * 2).abs() * 0.55;
        lift = sin(pi * p) * bird.height * 0.06;
      }
    }

    const art = _LevelParrot._art;
    const shoulder = _LevelParrot._shoulder;
    Widget layer(String name) =>
        SvgPicture.asset('${Meadow.folder}/parrot_$name.svg', fit: BoxFit.fill);
    return Transform(
      alignment: Alignment.bottomCenter,
      transform: Matrix4.translationValues(0, -lift, 0)
        ..rotateZ(sway)
        ..scaleByDouble(1, squash, 1, 1),
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateY(turn),
        child: Stack(
          fit: StackFit.expand,
          children: [
            layer('body'),
            Transform.rotate(
              angle: wing,
              alignment: Alignment(
                shoulder.dx / art.width * 2 - 1,
                shoulder.dy / art.height * 2 - 1,
              ),
              child: layer('wing'),
            ),
          ],
        ),
      ),
    );
  }

  /// A level's sign: a book for words, a speech bubble for sentences, 123
  /// and ABC.
  static Widget _sign(int level) => switch (level) {
    numbersLevel => const Text('123', style: _font),
    lettersLevel => const Text('ABC', style: _font),
    sentencesLevel => const Icon(
      Icons.chat_bubble_rounded,
      size: 24,
      color: Meadow.ink,
    ),
    _ => const Icon(Icons.menu_book_rounded, size: 24, color: Meadow.ink),
  };

  static const _font = TextStyle(
    fontFamily: 'Fredoka',
    fontVariations: [FontVariation('wght', 700)],
    fontSize: 20,
    height: 1,
    color: Meadow.ink,
  );
}
