import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// What Pip is doing. Idle is the default; the others play once.
enum PipMood {
  idle,

  /// Waves the right arm (on arrival, after picking a level).
  wave,

  /// Wiggles with happy eyes and an open laugh (when tapped).
  giggle,

  /// Jumps with both arms up.
  cheer,

  /// Happy eyes and a small "o" mouth (something is not ready yet).
  shh,
}

/// Pip, the reading buddy on the home screen. Always breathing, swaying its
/// sprout and blinking; [mood] adds a short action. Change [moodId] to play
/// the same mood again.
class Pip extends StatefulWidget {
  const Pip({
    super.key,
    required this.width,
    this.mood = PipMood.idle,
    this.moodId = 0,
    this.still = false,
  });

  final double width;
  final PipMood mood;
  final int moodId;

  /// No ambient movement (reduced motion).
  final bool still;

  static const _folder = 'assets/meadow';

  @override
  State<Pip> createState() => _PipState();
}

class _PipState extends State<Pip> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _t = 0;
  double _moodStart = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      setState(() => _t = elapsed.inMicroseconds / 1e6);
    })..start();
  }

  @override
  void didUpdateWidget(Pip old) {
    super.didUpdateWidget(old);
    if (old.moodId != widget.moodId || old.mood != widget.mood) {
      _moodStart = _t;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  /// Piecewise-linear value through [keys] (time 0..1 to value), eased.
  static double _keyframes(double p, List<(double, double)> keys) {
    for (var i = 1; i < keys.length; i++) {
      final (t1, v1) = keys[i];
      if (p <= t1) {
        final (t0, v0) = keys[i - 1];
        final f = Curves.easeInOut.transform(
          ((p - t0) / (t1 - t0)).clamp(0, 1),
        );
        return v0 + (v1 - v0) * f;
      }
    }
    return keys.last.$2;
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.width / 200;
    final h = widget.width * 1.15;
    final t = widget.still ? 0.0 : _t;
    final m = _t - _moodStart;
    const deg = pi / 180;

    // Always: breathing, swaying sprout, blinking.
    final breath = 0.5 - 0.5 * cos(2 * pi * (t % 3.6) / 3.6);
    final sprout = sin(2 * pi * t / 4.6) * 3 * deg;
    final b = (t % 5.4) / 5.4;
    final blink = b < 0.45 || b > 0.49
        ? 1.0
        : b < 0.47
        ? 1 - (b - 0.45) / 0.02 * 0.92
        : 0.08 + (b - 0.47) / 0.02 * 0.92;

    // The current mood.
    final mood = widget.mood;
    var armR = 0.0, armL = 0.0, wig = 0.0, jump = 0.0;
    var jumpSx = 1.0, jumpSy = 1.0;
    switch (mood) {
      case PipMood.wave:
        if (m < 1.8) {
          armR =
              _keyframes(m / 1.8, const [
                (0, 0), (0.18, -140), (0.34, -108), (0.5, -145),
                (0.66, -108), (0.82, -140), (1, 0), //
              ]) *
              deg;
        }
      case PipMood.giggle:
        if (m < 1.26) {
          wig =
              _keyframes((m % 0.42) / 0.42, const [
                (0, 0), (0.25, -5), (0.75, 5), (1, 0), //
              ]) *
              deg;
        }
      case PipMood.cheer:
        final up = Curves.easeOutBack.transform((m / 0.35).clamp(0.0, 1.0));
        armR = -150 * deg * up;
        armL = 150 * deg * up;
        if (m < 2.1) {
          final p = (m % 0.7) / 0.7;
          jump = _keyframes(p, const [(0, 0), (0.45, -30), (1, 0)]);
          jumpSx = _keyframes(p, const [(0, 1.04), (0.45, 0.97), (1, 1.04)]);
          jumpSy = _keyframes(p, const [(0, 0.96), (0.45, 1.04), (1, 0.96)]);
        }
      case PipMood.idle:
      case PipMood.shh:
        break;
    }
    final happyEyes =
        mood == PipMood.giggle || mood == PipMood.cheer || mood == PipMood.shh;
    final mouth = switch (mood) {
      PipMood.giggle || PipMood.cheer => 'mouth_open',
      PipMood.shh => 'mouth_o',
      _ => 'mouth_smile',
    };

    Widget layer(String name) => SvgPicture.asset(
      '${Pip._folder}/pip_$name.svg',
      width: widget.width,
      height: h,
    );
    Widget turn(String name, double angle, double px, double py) =>
        Transform.rotate(
          angle: angle,
          origin: Offset(px * k - widget.width / 2, py * k - h / 2),
          child: layer(name),
        );

    // Feet stay on the ground: breathing and jumping scale from (100, 216).
    final feet = Offset(100 * k, 216 * k);
    final body = Stack(
      children: [
        turn('sprout', sprout, 100, 44),
        layer('body'),
        turn('arm_left', armL, 34, 132),
        turn('arm_right', armR, 166, 132),
        layer('cheeks'),
        Transform(
          origin: Offset(100 * k, 106 * k),
          transform: Matrix4.diagonal3Values(1, blink, 1),
          child: happyEyes
              ? layer('eyes_happy')
              : Stack(
                  children: [
                    layer('eye_whites'),
                    Transform.translate(
                      offset: Offset(4 * k, 1 * k),
                      child: layer('pupils'),
                    ),
                  ],
                ),
        ),
        layer(mouth),
      ],
    );

    return SizedBox(
      width: widget.width,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          layer('shadow'),
          Transform.translate(
            offset: Offset(0, jump * k),
            child: Transform(
              origin: feet,
              transform: Matrix4.identity()
                ..rotateZ(wig)
                ..scaleByDouble(
                  jumpSx * (1 - 0.01 * breath),
                  jumpSy * (1 + 0.025 * breath),
                  1,
                  1,
                ),
              child: body,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pip's speech bubble, with a tail at the bottom left. Pops in when [text]
/// changes.
class PipBubble extends StatelessWidget {
  const PipBubble({
    super.key,
    required this.text,
    required this.fontSize,
    required this.maxWidth,
    required this.padding,
  });

  final String text;
  final double fontSize;
  final double maxWidth;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(text),
    tween: Tween(begin: 0.5, end: 1),
    duration: const Duration(milliseconds: 450),
    curve: Curves.easeOutBack,
    builder: (context, v, child) => Opacity(
      opacity: ((v - 0.5) * 2).clamp(0.0, 1.0),
      child: Transform.scale(
        scale: v,
        alignment: Alignment.bottomLeft,
        child: child,
      ),
    ),
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          constraints: BoxConstraints(maxWidth: maxWidth),
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                color: Color(0x291F2A44),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Text(
            text,
            key: const Key('pip_bubble'),
            style: TextStyle(
              fontFamily: 'Fredoka',
              fontVariations: const [FontVariation('wght', 600)],
              fontSize: fontSize,
              height: 1.25,
              color: const Color(0xFF1F2A44),
            ),
          ),
        ),
        Positioned(
          left: 18,
          bottom: -9,
          child: Transform.rotate(
            angle: pi / 4,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
