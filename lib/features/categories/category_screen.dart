import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/age_plan.dart';
import '../../core/art_index.dart';
import '../../core/content/models.dart';
import '../../core/providers.dart';
import '../menu/meadow.dart';
import '../menu/meadow_parts.dart';
import '../menu/pip.dart';

/// The spoken question, which has its own recording.
const _question = 'What do you want to learn?';

/// Opens after the intro (and after the age question on first launch): what
/// there is to learn at the player's age (letters, words, numbers,
/// sentences), on the same curved carousel as the home screen. Swipe to
/// look; tap the middle card to start, which opens the home screen on that
/// level. The home screen's back button comes back here to choose another.
class CategoryScreen extends ConsumerStatefulWidget {
  const CategoryScreen({super.key});

  @override
  ConsumerState<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends ConsumerState<CategoryScreen> {
  /// The card in the middle. Null: the first, the age's main level.
  int? _idx;
  PipMood _mood = PipMood.idle;
  int _moodId = 0;
  String? _say;
  Timer? _moodTimer, _sayTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _pip(PipMood.wave, const Duration(milliseconds: 1900));
      _speak(_question, const Duration(milliseconds: 3200), voice: _question);
    });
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

  /// Pip's bubble shows [text] for [length]; [voice] is said aloud.
  void _speak(String text, Duration length, {String? voice}) {
    _sayTimer?.cancel();
    setState(() => _say = text);
    _sayTimer = Timer(length, () {
      if (mounted) setState(() => _say = null);
    });
    if (voice != null) ref.read(audioServiceProvider).speak(voice);
  }

  /// Brings card [i] to the middle and says what it is.
  void _go(List<int> levels, int i) {
    if (levels.isEmpty) return;
    final j = ((i % levels.length) + levels.length) % levels.length;
    if (j == _idx) return;
    _sfx('carousel_tick');
    setState(() => _idx = j);
    final name = levelName(levels[j]);
    _speak('$name!', const Duration(milliseconds: 1600), voice: name);
  }

  /// Starts [level]: the home screen opens on it. Back comes here again.
  void _open(int level) {
    _sfx('card_tap');
    context.push('/menu?level=$level');
  }

  /// Grown-ups is for parents. Its button is the parental gate: it opens
  /// only after being held for two seconds.
  void _openGrownups() {
    _sfx('button');
    context.push('/grownups');
  }

  /// A tap on Grown-ups is not enough: Pip's bubble says to hold.
  void _grownupsHint() {
    _sfx('button');
    _speak(grownupsHint, const Duration(milliseconds: 2600));
  }

  @override
  Widget build(BuildContext context) {
    // A new age brings its own levels: start again on its first.
    ref.listen(playerAgeProvider, (previous, age) {
      if (previous != age) setState(() => _idx = null);
    });
    final catalog = ref.watch(catalogProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFA9E0EE),
      body: switch (catalog) {
        AsyncData(:final value) => _screen(value),
        AsyncError(:final error) => Center(
          child: Text('Could not load the words.\n$error'),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _screen(Catalog catalog) {
    final age = ref.watch(playerAgeProvider);
    final young = ref.watch(easyModeProvider);
    final levels = availableLevels(catalog, age);
    final idx = levels.isEmpty ? 0 : (_idx ?? 0).clamp(0, levels.length - 1);
    final still = MediaQuery.of(context).disableAnimations;
    final art = ref.watch(artIndexProvider).value ?? ArtIndex.empty;
    final patterns = ref.watch(patternsProvider).value ?? const [];

    return LayoutBuilder(
      builder: (context, box) {
        final m = MeadowMetrics.of(box.biggest);
        final pad = MediaQuery.paddingOf(context);
        return Stack(
          fit: StackFit.expand,
          children: [
            MeadowBackdrop(m: m, still: still),

            // The question, at the top.
            Positioned(
              left: 0,
              right: 0,
              top: m.phone ? 12 * m.s : 52 * m.s,
              child: Center(child: _Question(m: m)),
            ),

            // One card per level. Swipe to move; tap the middle card to
            // start it, a side card to bring it to the middle.
            Positioned(
              left: 0,
              right: 0,
              top: m['cardT'] - 20 * m.s,
              height: m['cardH'] + 60 * m.s,
              child: MeadowCarousel(
                key: ValueKey(age),
                dragKey: const Key('category_carousel'),
                m: m,
                count: levels.length,
                index: idx,
                still: still,
                onSettled: (i) => _go(levels, i),
                builder: (i, centre) => _card(
                  m,
                  levels[i],
                  Meadow.cardColours[i % Meadow.cardColours.length],
                  catalog: catalog,
                  art: art,
                  patterns: patterns,
                  young: young,
                  age: age,
                ),
                onTap: (i, centre) =>
                    centre ? _open(levels[i]) : _go(levels, i),
              ),
            ),

            // Grown-ups, top left.
            Positioned(
              left: pad.left + 14 * m.s,
              top: 12 * m.s,
              child: MeadowHoldButton(
                key: const Key('grownups_start'),
                size: m['gu'],
                label: 'Grown-ups',
                onHeld: _openGrownups,
                onTap: _grownupsHint,
                child: const Icon(
                  Icons.people_outline_rounded,
                  color: Meadow.ink,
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
                  onTap: () {
                    _pip(PipMood.giggle, const Duration(milliseconds: 1300));
                    _speak(
                      _question,
                      const Duration(milliseconds: 2600),
                      voice: _question,
                    );
                  },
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

  /// A level's card: what it looks like inside, its name, and a hint of
  /// what is in it.
  Widget _card(
    MeadowMetrics m,
    int level,
    (Color, Color) colours, {
    required Catalog catalog,
    required ArtIndex art,
    required List<ui.Image> patterns,
    required bool young,
    required int age,
  }) {
    final (tint, accent) = colours;
    final faces = art.faces;
    final name = levelName(level);

    String? picture;
    Widget? figure;
    var picturePadding = 0.06;
    final String chip;
    switch (level) {
      case lettersLevel:
        figure = GlyphCharacters(text: 'Abc', patterns: patterns, faces: faces);
        chip = 'A to Z';
      case numbersLevel:
        figure = GlyphCharacters(
          text: '123',
          colour: 3,
          patterns: patterns,
          faces: faces,
        );
        chip = '1 to ${lastNumberForAge(age)}';
      case sentencesLevel:
        final w = _firstWord(
          catalog,
          art,
          wordsForAge(catalog, age).contains,
          'scene',
        );
        picture = w == null ? null : art.word(w.id, 'scene');
        picturePadding = 0.02;
        chip = 'Fill the gap';
      default:
        final w = _firstWord(
          catalog,
          art,
          young ? (w) => w.young : wordsForAge(catalog, age).contains,
          'card',
        );
        picture = w == null ? null : art.word(w.id, 'card');
        chip = wordsChipForAge(age);
    }

    TextStyle style(double size) => TextStyle(
      fontFamily: 'Andika',
      fontWeight: FontWeight.w700,
      fontSize: size,
      height: 1.05,
      letterSpacing: size * 0.02,
      color: Meadow.ink,
    );
    return MeadowCardShell(
      m: m,
      label: name,
      tint: tint,
      picture: picture,
      figure: figure,
      picturePadding: picturePadding,
      chip: chip,
      title: FittedBox(
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: name.substring(0, 1),
                style: TextStyle(color: accent),
              ),
              TextSpan(text: name.substring(1)),
            ],
          ),
          key: Key('category_$level'),
          style: style(m['word'] * 0.72),
        ),
      ),
    );
  }

  /// The first word with [file] art that [test] picks, to show on a card.
  static WordEntry? _firstWord(
    Catalog catalog,
    ArtIndex art,
    bool Function(WordEntry) test,
    String file,
  ) {
    for (final w in catalog.words) {
      if (!w.abstract && test(w) && art.word(w.id, file) != null) return w;
    }
    return null;
  }
}

/// "What do you want to learn?" on a soft white sign.
class _Question extends StatelessWidget {
  const _Question({required this.m});

  final MeadowMetrics m;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: 22 * m.s,
      vertical: (m.phone ? 6 : 10) * m.s,
    ),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(999),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1F1F2A44),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: Text(
      _question,
      style: TextStyle(
        fontFamily: 'Fredoka',
        fontVariations: const [FontVariation('wght', 700)],
        fontSize: m['ui'] * (m.phone ? 1.45 : 1.6),
        height: 1.1,
        color: Meadow.ink,
      ),
    ),
  );
}
