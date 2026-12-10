import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/assets.dart';
import '../../core/palette.dart';
import '../../core/providers.dart';
import 'character_motion.dart';

/// Crumpled-paper background for the splash and puzzle screens.
class PaperBackground extends StatelessWidget {
  const PaperBackground({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: paperColor,
    child: RepaintBoundary(
      child: SvgPicture.asset(uiSvg('paper_background'), fit: BoxFit.cover),
    ),
  );
}

enum CharacterPose { still, run, cheer }

/// A parade character. Uses the delivered run and cheer poses when they
/// exist, and the still pose from the asset pack otherwise.
class Character extends ConsumerWidget {
  const Character(
    this.name, {
    super.key,
    required this.size,
    this.pose = CharacterPose.still,
    this.stride = false,
  });

  final String name;
  final double size;
  final CharacterPose pose;

  /// Which of the two running frames to show. Alternate it to run.
  final bool stride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final art = ref.watch(artIndexProvider).value;
    String? find(String suffix) => art?.find('characters/${name}_$suffix.svg');
    Widget picture(String asset) =>
        SvgPicture.asset(asset, width: size, height: size);

    final still = characterSvg(name);
    switch (pose) {
      case CharacterPose.still:
        return picture(still);
      case CharacterPose.cheer:
        return picture(find('cheer') ?? still);
      case CharacterPose.run:
        final a = find('run1'), b = find('run2');
        if (a == null || b == null) return picture(still);
        // Both frames stay loaded so swapping never flickers.
        return Stack(
          children: [
            Opacity(opacity: stride ? 0 : 1, child: picture(a)),
            Opacity(opacity: stride ? 1 : 0, child: picture(b)),
          ],
        );
    }
  }
}

/// Runs [builder] once from 0 to 1.
class _OneShot extends StatefulWidget {
  const _OneShot({required this.duration, required this.builder});

  final Duration duration;
  final Widget Function(BuildContext context, Size size, double t) builder;

  @override
  State<_OneShot> createState() => _OneShotState();
}

class _OneShotState extends State<_OneShot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.duration)..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(
      builder: (context, c) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) => widget.builder(context, c.biggest, _c.value),
      ),
    ),
  );
}

/// The parade runs across the screen and knocks the pieces away.
class StampedeOverlay extends StatelessWidget {
  const StampedeOverlay({super.key});

  static const duration = Duration(milliseconds: 1800);

  /// When, within the stampede, the pieces should scatter.
  static const scatterAt = Duration(milliseconds: 800);

  @override
  Widget build(BuildContext context) => _OneShot(
    duration: duration,
    builder: (context, size, t) {
      final charSize = size.height * 0.44;
      final seconds = t * duration.inMilliseconds / 1000;
      final n = characterNames.length;
      // Each animal crosses at its own speed and in its own way.
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          for (var i = 0; i < n; i++)
            () {
              final name = characterNames[i];
              final motion = CharacterMotion.of(name);
              // Two loose rows, each runner slightly behind the previous one.
              // Fast enough that even the slowest is off screen by the end.
              final lag = i * 0.045;
              final travel = size.width + charSize * 2;
              final along = (t * 2.0 * motion.speed - lag).clamp(0.0, 1.0);
              final x = -charSize + travel * along;
              final row = i.isEven ? 0.12 : 0.42;
              return Positioned(
                left: x,
                top: size.height * row,
                child: motion
                    .at(seconds + i * 0.13, charSize)
                    .apply(
                      Character(
                        name,
                        size: charSize,
                        pose: CharacterPose.run,
                        stride: motion.stride(seconds + i * 0.13),
                      ),
                    ),
              );
            }(),
        ],
      );
    },
  );
}

/// Characters pop up along the bottom edge to cheer, each in its own way.
class CheerOverlay extends StatelessWidget {
  const CheerOverlay({super.key, required this.names});

  final List<String> names;

  static const duration = Duration(milliseconds: 2400);

  @override
  Widget build(BuildContext context) => _OneShot(
    duration: duration,
    builder: (context, size, t) {
      final charSize = min(
        size.height * 0.4,
        size.width / (names.length + 0.5),
      );
      final seconds = t * duration.inMilliseconds / 1000;
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          for (var i = 0; i < names.length; i++)
            () {
              final motion = CharacterMotion.of(names[i]);
              final rise = Curves.elasticOut.transform(
                ((t * 4) - i * 0.12).clamp(0.0, 1.0),
              );
              final slot = size.width / (names.length + 1);
              return Positioned(
                left: slot * (i + 1) - charSize / 2,
                top: size.height - charSize * 0.92 * rise,
                child: motion
                    .at(seconds + i * 0.2, charSize, running: false)
                    .apply(
                      Character(
                        names[i],
                        size: charSize,
                        pose: CharacterPose.cheer,
                      ),
                    ),
              );
            }(),
        ],
      );
    },
  );
}

/// Sparkles bursting out from the centre.
class SparkleBurst extends StatelessWidget {
  const SparkleBurst({super.key});

  @override
  Widget build(BuildContext context) => _OneShot(
    duration: const Duration(milliseconds: 1300),
    builder: (context, size, t) =>
        CustomPaint(painter: _SparklePainter(t), size: Size.infinite),
  );
}

class _SparklePainter extends CustomPainter {
  _SparklePainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final reach = size.longestSide * 0.5;
    final eased = Curves.easeOutCubic.transform(t);
    const count = 16;
    for (var i = 0; i < count; i++) {
      final angle = i * 2 * pi / count + (i.isEven ? 0.15 : -0.1);
      final r = reach * eased * (0.55 + (i % 4) * 0.15);
      final c = centre + Offset(cos(angle), sin(angle)) * r;
      final radius =
          size.shortestSide * (0.035 + (i % 3) * 0.015) * (1 - t * 0.4);
      final paint = Paint()
        ..color = (i % 3 == 0 ? Colors.white : sparkleColor).withValues(
          alpha: (1 - t).clamp(0.0, 1.0),
        );
      canvas.drawPath(_sparkle(c, radius, t * 2 + i), paint);
    }
  }

  /// Four-point sparkle, the same shape as sparkle.svg.
  Path _sparkle(Offset c, double r, double rotation) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final rr = i.isEven ? r : r * 0.3;
      final a = rotation + i * pi / 4;
      final p = c + Offset(cos(a), sin(a)) * rr;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_SparklePainter old) => old.t != t;
}

/// The big "you did it" moment, as in the reference: a pale yellow puff
/// swells over the middle of the word, then bursts into a shower of soft
/// yellow stars that fly out across the screen, drift down, twinkle and fade.
class StarBurst extends StatelessWidget {
  const StarBurst({
    super.key,
    this.centre = const Alignment(0, 0),
    this.origin,
    this.puff,
  });

  /// Where the burst starts, unless [origin] gives the exact point.
  final Alignment centre;
  final Offset? origin;

  /// The puff's radius. Default: a fifth of the screen's short side.
  final double? puff;

  static const duration = Duration(milliseconds: 3200);

  /// When the puff bursts: what changes under it changes at this moment.
  static const burstAt = Duration(milliseconds: 380);

  @override
  Widget build(BuildContext context) => _OneShot(
    duration: duration,
    builder: (context, size, t) => CustomPaint(
      painter: _StarBurstPainter(
        t * duration.inMilliseconds / 1000,
        origin ?? centre.alongSize(size),
        puff ?? size.shortestSide * 0.2,
      ),
      size: Size.infinite,
    ),
  );
}

class _StarBurstPainter extends CustomPainter {
  _StarBurstPainter(this.seconds, this.origin, this.puff);

  final double seconds;
  final Offset origin;
  final double puff;

  static const _yellows = [
    Color(0xFFF9DF6E),
    Color(0xFFFBE795),
    Color(0xFFF6D04F),
    Color(0xFFFCEFB4),
  ];

  static final _stars = () {
    final rng = Random(11);
    return [
      for (var i = 0; i < 46; i++)
        () {
          // Mostly up and out, as if thrown up by the burst.
          final angle = -pi / 2 + (rng.nextDouble() - 0.5) * 2 * pi * 0.62;
          final big = rng.nextDouble() < 0.3;
          return (
            index: i,
            angle: i.isEven ? angle : angle + pi * (rng.nextDouble() - 0.5),
            reach: 0.15 + rng.nextDouble() * 0.6,
            size: big
                ? 0.045 + rng.nextDouble() * 0.022
                : 0.018 + rng.nextDouble() * 0.02,
            life: 1.1 + rng.nextDouble() * 1.4,
            spin: (rng.nextDouble() - 0.5) * 2.4,
            colour: _yellows[i % _yellows.length],
            twinkle: rng.nextDouble() * 2 * pi,
          );
        }(),
    ];
  }();

  /// A jagged puff: [points] spikes of uneven length, like crumpled paper.
  static Path _puff(Offset c, double r, int points, int seed, double turn) {
    final rng = Random(seed);
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final a = turn + i * pi / points + (rng.nextDouble() - 0.5) * 0.25;
      final rr = i.isEven
          ? r * (0.82 + rng.nextDouble() * 0.18)
          : r * (0.64 + rng.nextDouble() * 0.1);
      final p = c + Offset(cos(a), sin(a)) * rr;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  static Path _star(Offset c, double r, double turn) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rr = i.isEven ? r : r * 0.48;
      final a = turn - pi / 2 + i * pi / 5;
      final p = c + Offset(cos(a), sin(a)) * rr;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final burst = StarBurst.burstAt.inMilliseconds / 1000;
    final sprites = CelebrationSprites.puff;
    // The puff, as drawn by the artist: small, full, bursting apart.
    if (sprites != null && seconds < burst + 0.16) {
      final frame = seconds < 0.12
          ? 0
          : seconds < burst - 0.06
          ? 1
          : 2;
      final grow = Curves.easeOutBack.transform((seconds / 0.2).clamp(0, 1));
      final fade = seconds > burst ? 1 - (seconds - burst) / 0.16 : 1.0;
      _sprite(
        canvas,
        sprites[frame],
        origin,
        puff * 2.7 * (frame == 0 ? grow : 1),
        seconds * 0.5,
        fade,
      );
    } else if (sprites == null && seconds < burst + 0.06) {
      // Until the art has loaded: a puff drawn here.
      final grow = Curves.easeOutBack.transform((seconds / 0.24).clamp(0, 1));
      final pop = seconds > burst ? (seconds - burst) / 0.06 : 0.0;
      final r = puff * grow * (1 + pop * 0.25);
      final alpha = 1 - pop;
      final turn = seconds * 0.6;
      for (final (k, scale, colour, seed) in const [
        (0, 1.0, Color(0xFFF7D44E), 3),
        (1, 0.84, Color(0xFFFADF6E), 5),
        (2, 0.6, Color(0xFFFCEA9A), 9),
      ]) {
        canvas.drawPath(
          _puff(origin, r * scale, 17 - k * 2, seed, turn + k * 0.3),
          Paint()..color = colour.withValues(alpha: alpha),
        );
      }
    }
    // The shower.
    final stars = CelebrationSprites.stars;
    final unit = size.shortestSide;
    final since = seconds - burst;
    if (since <= 0) return;
    for (final s in _stars) {
      final local = since / s.life;
      if (local >= 1) continue;
      final out = Curves.easeOutCubic.transform((since / 0.7).clamp(0, 1));
      final travel = s.reach * size.width * 0.55 * out;
      final drop = since * since * unit * 0.09;
      final p =
          origin +
          Offset(cos(s.angle) * travel, sin(s.angle) * travel * 0.8 + drop);
      final fade = local < 0.6 ? 1.0 : 1 - (local - 0.6) / 0.4;
      final twinkle = 0.85 + 0.15 * sin(since * 9 + s.twinkle);
      final grow = Curves.easeOutBack.transform((since / 0.18).clamp(0, 1));
      if (stars != null) {
        _sprite(
          canvas,
          stars[s.index % stars.length],
          p,
          unit * s.size * grow * twinkle * 2.6,
          s.spin * since,
          0.95 * fade,
        );
        continue;
      }
      canvas.drawPath(
        _star(p, unit * s.size * grow * twinkle, s.spin * since),
        Paint()..color = s.colour.withValues(alpha: 0.92 * fade),
      );
    }
  }

  /// [image] drawn [size] wide, centred on [at], turned and faded.
  static void _sprite(
    Canvas canvas,
    ui.Image image,
    Offset at,
    double size,
    double turn,
    double alpha,
  ) {
    if (size <= 0 || alpha <= 0) return;
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(turn);
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      Rect.fromCenter(center: Offset.zero, width: size, height: size),
      Paint()
        ..color = Colors.white.withValues(alpha: alpha.clamp(0.0, 1.0))
        ..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StarBurstPainter old) => old.seconds != seconds;
}

/// While a sentence is being filled: a few characters peek in from the
/// bottom right corner, bobbing and swaying, to keep the child company.
class PeekingCharacters extends StatefulWidget {
  const PeekingCharacters({super.key, required this.names});

  final List<String> names;

  @override
  State<PeekingCharacters> createState() => _PeekingCharactersState();
}

class _PeekingCharactersState extends State<PeekingCharacters>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest.shortestSide * 0.18;
        return AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final seconds = _c.value * 60;
            // They come up one after another in the first second.
            return Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                for (var i = 0; i < widget.names.length; i++)
                  () {
                    final rise = Curves.elasticOut.transform(
                      (seconds * 1.2 - i * 0.25).clamp(0.0, 1.0),
                    );
                    final bob = sin(seconds * 2.4 + i * 1.7) * 0.06;
                    return Positioned(
                      right: size * (0.1 + i * 0.62),
                      // Hidden below the edge, then up until 60% shows.
                      bottom: -size + size * (0.6 + bob) * rise,
                      child: Transform.rotate(
                        angle: sin(seconds * 1.3 + i) * 0.08 - 0.12,
                        child: Character(widget.names[i], size: size),
                      ),
                    );
                  }(),
              ],
            );
          },
        );
      },
    ),
  );
}

/// A character that jumps in from the top right corner in a big arc and
/// lands behind a word, peeking over it, as the frog does in the reference.
/// Place it below the word in the stack so the letters cover its legs.
class PerchedCharacter extends StatefulWidget {
  const PerchedCharacter({
    super.key,
    required this.name,
    required this.wordRect,
    this.jumpIn = true,
  });

  final String name;

  /// Where the word is, in this widget's coordinates.
  final Rect wordRect;

  /// False: already sitting there (no jump).
  final bool jumpIn;

  /// Where it sits, and how big it is, for a word at [word].
  static Rect perchFor(Rect word) {
    // Smaller than the word, its head and shoulders over the small letters.
    final size = word.height * 0.62;
    return Rect.fromLTWH(
      word.left + word.width * 0.4 - size / 2,
      word.top + word.height * 0.42 - size * 0.86,
      size,
      size,
    );
  }

  @override
  State<PerchedCharacter> createState() => _PerchedCharacterState();
}

class _PerchedCharacterState extends State<PerchedCharacter>
    with TickerProviderStateMixin {
  late final AnimationController _jump = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: widget.jumpIn ? 0 : 1,
  )..forward();
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _jump.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(
      builder: (context, box) {
        final perch = PerchedCharacter.perchFor(widget.wordRect);
        final from = Offset(box.maxWidth + perch.width, -perch.height * 1.2);
        return AnimatedBuilder(
          animation: Listenable.merge([_jump, _idle]),
          builder: (context, child) {
            // 0 to 0.75: through the air; then a squash as it lands.
            final t = _jump.value;
            final air = Curves.easeInOut.transform((t / 0.75).clamp(0, 1));
            final arc = -sin(air * pi) * perch.height * 1.1;
            final at = Offset.lerp(from, perch.topLeft, air)! + Offset(0, arc);
            final land = t > 0.75 ? sin((t - 0.75) / 0.25 * pi) : 0.0;
            final bob = t >= 1 ? sin(_idle.value * 2 * pi) : 0.0;
            return Stack(
              children: [
                Positioned(
                  left: at.dx,
                  top: at.dy - bob * perch.height * 0.03,
                  width: perch.width,
                  height: perch.height,
                  child: Transform(
                    alignment: Alignment.bottomCenter,
                    transform: Matrix4.diagonal3Values(
                      1 + land * 0.12,
                      1 - land * 0.14,
                      1,
                    ),
                    child: Transform.rotate(
                      angle: (1 - air) * -0.6 + bob * 0.04,
                      child: child,
                    ),
                  ),
                ),
              ],
            );
          },
          child: Character(
            widget.name,
            size: perch.width,
            pose: CharacterPose.cheer,
          ),
        );
      },
    ),
  );
}

/// The artist's puff and stars for the celebration (`assets/fx/`), turned
/// into images once so the burst can draw dozens of them smoothly. Until
/// they are ready (or if they are missing), the burst draws its own.
abstract final class CelebrationSprites {
  static List<ui.Image>? puff;
  static List<ui.Image>? stars;
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= () async {
    try {
      puff = [
        for (var i = 1; i <= 3; i++) await _image('assets/fx/puff_$i.svg', 512),
      ];
      stars = [
        for (var i = 1; i <= 8; i++) await _image('assets/fx/star_$i.svg', 160),
      ];
    } catch (_) {
      puff = null;
      stars = null;
    }
  }();

  static Future<ui.Image> _image(String asset, int px) async {
    final info = await vg.loadPicture(SvgAssetLoader(asset), null);
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..scale(px / info.size.width, px / info.size.height)
      ..drawPicture(info.picture);
    info.picture.dispose();
    return recorder.endRecording().toImage(px, px);
  }
}
