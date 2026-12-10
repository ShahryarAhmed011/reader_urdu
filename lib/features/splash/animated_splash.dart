import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/assets.dart';
import '../../core/palette.dart';
import '../../core/providers.dart';
import '../play/effects.dart';
import '../play/character_motion.dart';
import '../play/puzzle_board.dart' show Glyph;
import 'splash_screen.dart' show leaveSplash;

/// Intro on the paper background: the letters of "Reader" bounce in one by
/// one in their patterned colours, the parade animals run in from both sides
/// and line up underneath, and then everything keeps moving: the word ripples
/// and the animals hop and cheer. Tap anywhere to skip.
class AnimatedSplash extends ConsumerStatefulWidget {
  const AnimatedSplash({super.key});

  static const duration = Duration(milliseconds: 5000);

  @override
  ConsumerState<AnimatedSplash> createState() => _AnimatedSplashState();
}

class _AnimatedSplashState extends ConsumerState<AnimatedSplash>
    with SingleTickerProviderStateMixin {
  static const _title = 'Reader';

  late final AnimationController _c;
  bool _left = false;

  @override
  void initState() {
    super.initState();
    // Preload content while the intro plays.
    ref.read(catalogProvider.future).ignore();
    ref.read(patternsProvider.future).ignore();
    ref.read(artIndexProvider.future).ignore();
    _c = AnimationController(vsync: this, duration: AnimatedSplash.duration)
      ..forward().whenComplete(_leave);
    // A soft whoosh as the first letters arrive.
    Future<void>.delayed(const Duration(milliseconds: 250), () {
      if (mounted && !_left) ref.read(audioServiceProvider).sfx('whoosh');
    });
  }

  void _leave() {
    if (_left || !mounted) return;
    _left = true;
    leaveSplash(context, ref);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Seconds since the intro started.
  double get _t => _c.value * AnimatedSplash.duration.inMilliseconds / 1000;

  /// Progress from 0 to 1 between two moments of the intro, in seconds.
  double _between(double from, double to) {
    final t = _c.value * AnimatedSplash.duration.inMilliseconds / 1000;
    return ((t - from) / (to - from)).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final patterns = ref.watch(patternsProvider).value ?? const [];
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _leave,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const PaperBackground(),
            LayoutBuilder(
              builder: (context, box) => AnimatedBuilder(
                animation: _c,
                builder: (context, _) => Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    ..._letters(box.biggest, patterns),
                    ..._parade(box.biggest),
                    // Fade to white paper just before the menu opens.
                    IgnorePointer(
                      child: Opacity(
                        opacity: _between(4.7, 5.0),
                        child: const SizedBox.expand(
                          child: ColoredBox(color: paperColor),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _letters(Size size, List patterns) {
    final fontSize = min(size.height * 0.36, size.width / 4.6);
    final style = TextStyle(
      fontFamily: appFont,
      fontSize: fontSize,
      height: 1.0,
      fontVariations: fontWeightAxis(700),
    );
    final widths = <double>[];
    for (final ch in _title.split('')) {
      final tp = TextPainter(
        text: TextSpan(text: ch, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      widths.add(tp.width);
      tp.dispose();
    }
    final gap = fontSize * 0.04;
    final total = widths.reduce((a, b) => a + b) + gap * (widths.length - 1);
    final baseY = size.height * 0.36 - fontSize / 2;
    var x = (size.width - total) / 2;

    final out = <Widget>[];
    for (var i = 0; i < _title.length; i++) {
      // Each letter drops in turn, lands with a squash, and settles tilted.
      final start = 0.25 + i * 0.15;
      final fall = Curves.easeIn.transform(_between(start, start + 0.32));
      final land = _between(start + 0.32, start + 0.7);
      final squash = land == 0 || land == 1 ? 0.0 : sin(land * pi) * (1 - land);
      final straighten = Curves.easeInOut.transform(_between(1.6, 1.95));
      final tilt = (i.isEven ? -0.16 : 0.13) * (1 - straighten) * fall;

      // Once all letters are in, the word keeps rippling: a hop travels
      // along it, and each letter rocks a little.
      final alive = _between(1.8, 2.3);
      final ripple = sin(_t * 2 * pi * 0.75 - i * 0.55);
      final hop = max(0.0, ripple) * fontSize * 0.1 * alive;
      final rock = sin(_t * 2.6 + i * 1.1) * 0.05 * alive;
      final stretch = max(0.0, ripple) * 0.06 * alive;

      final color = pieceColor(i);
      out.add(
        Positioned(
          left: x,
          top: baseY - (1 - fall) * (size.height * 0.75) - hop,
          width: widths[i],
          height: fontSize * 1.1,
          child: Opacity(
            opacity: fall > 0 ? 1 : 0,
            child: Transform.rotate(
              angle: tilt + rock,
              child: Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.diagonal3Values(
                  1 + squash * 0.35 - stretch * 0.5,
                  1 - squash * 0.3 + stretch,
                  1,
                ),
                child: Glyph(
                  _title[i],
                  style,
                  color: color,
                  strokeColor: darken(color),
                  strokeWidth: fontSize * 0.06,
                  pattern: patterns.isEmpty
                      ? null
                      : patterns[i % patterns.length],
                  patternTile: fontSize * 0.4,
                ),
              ),
            ),
          ),
        ),
      );
      x += widths[i] + gap;
    }
    return out;
  }

  /// Half the animals run in from the left and half from the right, line up
  /// under the word, then keep hopping and cheering until the menu opens.
  List<Widget> _parade(Size size) {
    final n = characterNames.length;
    final charSize = min(size.height * 0.3, size.width / (n + 1));
    final spacing = charSize * 0.92;
    final rowLeft = (size.width - spacing * (n - 1) - charSize) / 2;
    final rowTop = size.height * 0.64;
    final out = <Widget>[];
    for (var i = 0; i < n; i++) {
      final fromLeft = i < n / 2;
      // The ones nearest the middle arrive last, so the row fills inwards.
      final order = fromLeft ? i : n - 1 - i;
      final start = 1.1 + order * 0.1;
      final arrive = Curves.easeOutCubic.transform(
        _between(start, start + 1.0),
      );
      if (arrive == 0) continue;

      final targetX = rowLeft + i * spacing;
      final startX = fromLeft
          ? -charSize * (1.2 + (n / 2 - order))
          : size.width + charSize * (0.2 + (n / 2 - order));
      final x = startX + (targetX - startX) * arrive;
      final running = arrive < 1;

      // Each animal moves in its own way, running in and then in place,
      // cheering at the top of each step.
      final motion = CharacterMotion.of(characterNames[i]);
      final local = _t + i * 0.2;
      final step = (local * motion.beat) % 1;
      final pose = running
          ? CharacterPose.run
          : step > 0.25 && step < 0.75
          ? CharacterPose.cheer
          : CharacterPose.still;

      Widget animal = Character(
        characterNames[i],
        size: charSize,
        pose: pose,
        stride: motion.stride(local),
      );
      // The run poses face right; mirror the ones running in from the right.
      if (running && !fromLeft) {
        animal = Transform.flip(flipX: true, child: animal);
      }
      animal = motion.at(local, charSize, running: running).apply(animal);
      out.add(Positioned(left: x, top: rowTop, child: animal));
    }
    return out;
  }
}
