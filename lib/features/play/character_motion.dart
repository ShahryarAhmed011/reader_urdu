import 'dart:math';

import 'package:flutter/widgets.dart';

/// How one animal moves, so the parade is not eight copies of one bounce:
/// the rabbit springs, the penguin waddles, the owl flies, the snail glides.
class CharacterMotion {
  const CharacterMotion({
    this.speed = 1,
    this.hop = 0,
    this.beat = 2,
    this.rock = 0,
    this.lean = 0,
    this.squash = 0,
    this.flies = false,
    this.glides = false,
  });

  /// How fast it crosses the screen, relative to the others.
  final double speed;

  /// How high it lifts on each step, as a fraction of its size.
  final double hop;

  /// Steps per second.
  final double beat;

  /// How far it tips from side to side, in radians.
  final double rock;

  /// Constant forward lean while running, in radians.
  final double lean;

  /// How much it flattens as it lands (0 to about 0.15).
  final double squash;

  /// Flies above the others with a gentle up-and-down glide.
  final bool flies;

  /// Slides along without stepping, stretching and shrinking a little.
  final bool glides;

  static const _byName = <String, CharacterMotion>{
    // Heavy and steady: a slow rock from side to side with a little thump.
    'bear': CharacterMotion(
      speed: 0.9,
      hop: 0.04,
      beat: 2.2,
      rock: 0.08,
      squash: 0.06,
    ),
    // Big stomping steps that squash on every landing.
    'elephant': CharacterMotion(
      speed: 0.85,
      hop: 0.05,
      beat: 1.7,
      rock: 0.04,
      squash: 0.12,
    ),
    // Quick and low, leaning into the run.
    'fox': CharacterMotion(
      speed: 1.35,
      hop: 0.06,
      beat: 3.6,
      rock: 0.03,
      lean: 0.14,
      squash: 0.04,
    ),
    // Flies above the parade.
    'owl': CharacterMotion(speed: 1.1, beat: 3, rock: 0.07, flies: true),
    // A waddle: hardly any lift, lots of side-to-side tipping.
    'penguin': CharacterMotion(
      speed: 0.95,
      hop: 0.02,
      beat: 3,
      rock: 0.2,
      squash: 0.03,
    ),
    // Big springy hops.
    'rabbit': CharacterMotion(
      speed: 1.2,
      hop: 0.24,
      beat: 1.6,
      rock: 0.04,
      lean: 0.05,
      squash: 0.14,
    ),
    // Glides, stretching as it goes.
    'snail': CharacterMotion(speed: 0.75, beat: 1.4, glides: true),
    // A slow plod with a small rock.
    'turtle': CharacterMotion(
      speed: 0.8,
      hop: 0.03,
      beat: 1.6,
      rock: 0.07,
      squash: 0.05,
    ),
  };

  static CharacterMotion of(String name) =>
      _byName[name] ?? const CharacterMotion(hop: 0.06, beat: 2.5);

  /// Whether the second running frame shows at [seconds]: one swap per step.
  bool stride(double seconds) => ((seconds * beat * 2) % 2) < 1;

  /// The pose offset, tilt and squash at [seconds], for a character drawn
  /// at [size]. [running] adds the forward lean.
  CharacterPoseAt at(double seconds, double size, {bool running = true}) {
    if (glides) {
      final s = sin(seconds * beat * 2 * pi);
      return CharacterPoseAt(
        offset: Offset.zero,
        angle: 0,
        scaleX: 1 + s * 0.06,
        scaleY: 1 - s * 0.04,
      );
    }
    if (flies) {
      return CharacterPoseAt(
        offset: Offset(0, -size * 0.3 + sin(seconds * 2.4 * pi) * size * 0.08),
        angle: sin(seconds * 1.7 * pi) * rock,
        scaleX: 1,
        scaleY: 1,
      );
    }
    final step = (seconds * beat) % 1;
    final lift = sin(step * pi);
    final landing = step < 0.16 ? sin(step / 0.16 * pi) * squash : 0.0;
    return CharacterPoseAt(
      offset: Offset(0, -lift * hop * size),
      angle: sin(seconds * beat * pi) * rock + (running ? lean : 0),
      scaleX: 1 + landing - lift * squash * 0.3,
      scaleY: 1 - landing + lift * squash * 0.4,
    );
  }
}

class CharacterPoseAt {
  const CharacterPoseAt({
    required this.offset,
    required this.angle,
    required this.scaleX,
    required this.scaleY,
  });

  final Offset offset;
  final double angle;
  final double scaleX;
  final double scaleY;

  /// Applies this pose to [child], squashing from its feet.
  Widget apply(Widget child) => Transform.translate(
    offset: offset,
    child: Transform.rotate(
      angle: angle,
      alignment: Alignment.bottomCenter,
      child: Transform(
        alignment: Alignment.bottomCenter,
        transform: Matrix4.diagonal3Values(scaleX, scaleY, 1),
        child: child,
      ),
    ),
  );
}
