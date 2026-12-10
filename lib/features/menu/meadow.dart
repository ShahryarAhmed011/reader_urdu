import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Sizes for the "Word Meadow" home screen, taken from the design: one set
/// for tablets (designed at 1180 x 820) and one for phones (844 x 390), both
/// scaled to the actual screen.
class MeadowMetrics {
  const MeadowMetrics._(this.s, this.phone, this._v);

  factory MeadowMetrics.of(Size screen) {
    final phone = screen.height < 560;
    final s = phone
        ? screen.height / 390
        : min(screen.width / 1180, screen.height / 820);
    return MeadowMetrics._(s, phone, phone ? _phoneValues : _tabletValues);
  }

  /// Scale from the design to this screen.
  final double s;
  final bool phone;
  final Map<String, double> _v;

  double operator [](String name) => _v[name]! * s;

  /// Bunting sag and design width, for the flag angles.
  double get sag => phone ? 9 : 16;
  double get buntDesignWidth => phone ? 768 : 1012;

  static const _tabletValues = {
    'cardW': 500.0,
    'cardH': 360.0,
    'cardT': 172.0,
    'cardR': 34.0,
    'cardPad': 26.0,
    'off1': 345.0,
    'off2': 565.0,
    'illoW': 250.0,
    'illoH': 208.0,
    'word': 92.0,
    'chip': 14.0,
    'play': 104.0,
    'arrow': 84.0,
    'arrowX': 64.0,
    'arrowY': 288.0,
    'buntL': 84.0,
    'buntR': 84.0,
    'buntT': 6.0,
    'flagW': 34.0,
    'flagH': 46.0,
    'flagF': 21.0,
    'flagHit': 52.0,
    'pip': 230.0,
    'pipL': 34.0,
    'pipB': 4.0,
    'bubL': 236.0,
    'bubB': 220.0,
    'bubW': 280.0,
    'bubF': 22.0,
    'bubPV': 14.0,
    'bubPH': 20.0,
    'lvl': 76.0,
    'lvlF': 34.0,
    'trayR': 26.0,
    'trayB': 22.0,
    'trayGap': 12.0,
    'trayPV': 10.0,
    'trayPL': 22.0,
    'trayPR': 12.0,
    'ui': 20.0,
    'gu': 52.0,
    'sun': 116.0,
    'sunR': 58.0,
    'sunT': 96.0,
    'cloud': 170.0,
    'flower': 70.0,
    'bfly': 56.0,
  };

  static const _phoneValues = {
    'cardW': 300.0,
    'cardH': 212.0,
    'cardT': 76.0,
    'cardR': 24.0,
    'cardPad': 10.0,
    'off1': 212.0,
    'off2': 340.0,
    'illoW': 150.0,
    'illoH': 125.0,
    'word': 54.0,
    'chip': 11.0,
    'play': 64.0,
    'arrow': 56.0,
    'arrowX': 14.0,
    'arrowY': 136.0,
    'buntL': 62.0,
    'buntR': 14.0,
    'buntT': 2.0,
    'flagW': 24.0,
    'flagH': 34.0,
    'flagF': 15.0,
    'flagHit': 44.0,
    'pip': 112.0,
    'pipL': 8.0,
    'pipB': 2.0,
    'bubL': 112.0,
    'bubB': 96.0,
    'bubW': 190.0,
    'bubF': 14.0,
    'bubPV': 8.0,
    'bubPH': 12.0,
    'lvl': 48.0,
    'lvlF': 22.0,
    'trayR': 10.0,
    'trayB': 8.0,
    'trayGap': 6.0,
    'trayPV': 5.0,
    'trayPL': 12.0,
    'trayPR': 6.0,
    'ui': 14.0,
    'gu': 44.0,
    'sun': 58.0,
    'sunR': 20.0,
    'sunT': 50.0,
    'cloud': 96.0,
    'flower': 46.0,
    'bfly': 36.0,
  };
}

/// Design colours.
abstract final class Meadow {
  static const ink = Color(0xFF1F2A44);
  static const inkSoft = Color(0xFF4B5468);
  static const cream = Color(0xFFFFFBF3);
  static const tray = Color(0xFFFFF8EC);
  static const chip = Color(0xFFF1ECE2);
  static const keyShadow = Color(0xFFD9CFBF);
  static const green = Color(0xFF2FA35A);
  static const greenDark = Color(0xFF1E7A40);
  static const arrow = Color(0xFFE8553A);
  static const sticker = Color(0xFFFFB400);
  static const rope = Color(0xFF8C6A4E);

  /// Flag colours, in alphabet order, repeating.
  static const flags = [
    Color(0xFFFF9A7A), Color(0xFFFFCF5C), Color(0xFF6FD6B8), //
    Color(0xFF7DC1F4), Color(0xFFC2ADF3), Color(0xFFFFAACB),
  ];

  /// Card tint (behind the picture) and accent (first letter), repeating.
  static const cardColours = [
    (Color(0xFFDDF4EC), Color(0xFF13866B)),
    (Color(0xFFDCEEFB), Color(0xFF2A78C2)),
    (Color(0xFFFFE3EC), Color(0xFFD63A72)),
    (Color(0xFFFFF0CC), Color(0xFFB86A00)),
    (Color(0xFFFFE6DA), Color(0xFFD9472B)),
    (Color(0xFFECE4FB), Color(0xFF6F4FD0)),
  ];

  static const folder = 'assets/meadow';
}

/// A clock in seconds for the ambient animation; stops when [still].
class MeadowClock extends StatefulWidget {
  const MeadowClock({super.key, required this.builder, this.still = false});

  final Widget Function(BuildContext context, double seconds) builder;
  final bool still;

  @override
  State<MeadowClock> createState() => _MeadowClockState();
}

class _MeadowClockState extends State<MeadowClock>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _seconds = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((e) => _seconds.value = e.inMicroseconds / 1e6)
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: _seconds,
    builder: (context, t, _) => widget.builder(context, widget.still ? 0 : t),
  );
}

/// The meadow behind everything: sky, hills, path and trees, plus clouds, the
/// sun, a butterfly and flowers that move gently and react when tapped.
class MeadowBackdrop extends StatefulWidget {
  const MeadowBackdrop({super.key, required this.m, this.still = false});

  final MeadowMetrics m;
  final bool still;

  @override
  State<MeadowBackdrop> createState() => _MeadowBackdropState();
}

class _MeadowBackdropState extends State<MeadowBackdrop> {
  /// When each toy was last tapped, in clock seconds.
  final _popped = <String, double>{};
  double _now = 0;

  void _pop(String id) => setState(() => _popped[id] = _now);

  /// 0..1 through a tap reaction lasting [length] seconds, or null.
  double? _popT(String id, double length) {
    final at = _popped[id];
    if (at == null) return null;
    final p = (_now - at) / length;
    return p >= 0 && p < 1 ? p : null;
  }

  static double _pingPong(double t, double period) {
    final p = (t % (2 * period)) / period;
    return Curves.easeInOut.transform(p < 1 ? p : 2 - p);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.m;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        return MeadowClock(
          still: widget.still,
          builder: (context, t) {
            _now = t;
            Widget svg(String name, {double? width, double? height}) =>
                SvgPicture.asset(
                  '${Meadow.folder}/$name.svg',
                  width: width,
                  height: height,
                );
            Widget toy(String id, String label, Widget child) => Semantics(
              button: true,
              label: label,
              child: GestureDetector(
                key: Key('toy_$id'),
                behavior: HitTestBehavior.opaque,
                onTap: () => _pop(id),
                child: child,
              ),
            );

            // Clouds drift back and forth; a tap puffs them up.
            Widget cloud(
              String id,
              double left,
              double top,
              double size,
              double period, {
              double offset = 0,
            }) {
              final drift = -18 + 44 * _pingPong(t + offset, period);
              final puff = _popT(id, 0.8);
              final sx = puff == null ? 1.0 : 1 + 0.18 * sin(pi * puff);
              final sy = puff == null ? 1.0 : 1 + 0.10 * sin(pi * puff);
              final cw = m['cloud'] * size;
              return Positioned(
                left: w * left + drift * m.s,
                top: h * top,
                width: cw,
                height: cw * 0.55,
                child: toy(
                  id,
                  'Cloud',
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.diagonal3Values(sx, sy, 1),
                    child: svg('cloud', width: cw, height: cw * 0.55),
                  ),
                ),
              );
            }

            // The sun's rays turn slowly; a tap spins them and pops its face.
            final sun = m['sun'];
            final sunPop = _popT('sun', 1.0);
            final rays =
                t * 2 * pi / 48 +
                (sunPop == null
                    ? 0
                    : Curves.easeOut.transform(sunPop) * 2 * pi);
            final facePop = sunPop == null
                ? 1.0
                : 1 + 0.22 * sin(pi * min(1.0, sunPop * 1.25));

            // The butterfly flies a slow loop, flapping; a tap makes it loop.
            final bf = m['bfly'];
            final fly = (t % 16) / 16;
            final path = [
              const Offset(0, 0),
              const Offset(70, -34),
              const Offset(130, 6),
              const Offset(50, 26),
              const Offset(0, 0),
            ];
            final seg = min(3, (fly * 4).floor());
            final segT = Curves.easeInOut.transform(fly * 4 - seg);
            final flyAt = Offset.lerp(path[seg], path[seg + 1], segT)! * m.s;
            final flap = 1 - 0.65 * _pingPong(t, 0.28);
            final loop = _popT('bf', 1.0);
            final loopY = loop == null ? 0.0 : -40 * m.s * sin(pi * loop);
            final loopA = loop == null ? 0.0 : 2 * pi * loop;

            // Flowers sway; a tap spins the head.
            Widget flower(
              String id,
              int head,
              double left,
              double bottom,
              double period,
              double offset,
            ) {
              final fw = m['flower'];
              final sway = sin(2 * pi * (t + offset) / period) * 3 * pi / 180;
              final spin = _popT(id, 0.8);
              final headTurn = spin == null
                  ? 0.0
                  : Curves.easeOut.transform(spin) * 2 * pi;
              final headScale = spin == null ? 1.0 : 1 + 0.25 * sin(pi * spin);
              final k = fw / 60;
              return Positioned(
                left: w * left,
                bottom: h * bottom,
                width: fw,
                height: fw * 1.5,
                child: toy(
                  id,
                  'Flower',
                  Transform.rotate(
                    angle: sway,
                    alignment: Alignment.bottomCenter,
                    child: Stack(
                      children: [
                        svg('flower_stem', width: fw, height: fw * 92 / 60),
                        Transform(
                          origin: Offset(30 * k, 30 * k),
                          transform: Matrix4.identity()
                            ..rotateZ(headTurn)
                            ..scaleByDouble(headScale, headScale, 1, 1),
                          child: svg(
                            'flower_head_$head',
                            width: fw,
                            height: fw * 92 / 60,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            return Stack(
              fit: StackFit.expand,
              children: [
                // Sky and hills, anchored to the bottom, covering the screen.
                RepaintBoundary(
                  child: SvgPicture.asset(
                    '${Meadow.folder}/background.svg',
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                  ),
                ),
                cloud('c0', 0.05, 0.14, 1, 26),
                cloud('c1', 0.41, 0.07, 0.8, 34, offset: 7),
                cloud('c2', 0.75, 0.31, 0.9, 26, offset: 9),
                Positioned(
                  right: m['sunR'],
                  top: m['sunT'],
                  width: sun,
                  height: sun,
                  child: toy(
                    'sun',
                    'Sun',
                    Stack(
                      children: [
                        Transform.rotate(
                          angle: rays,
                          child: svg('sun_rays', width: sun, height: sun),
                        ),
                        Transform.scale(
                          scale: facePop,
                          child: svg('sun_face', width: sun, height: sun),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: w * (m.phone ? 0.70 : 0.72) + flyAt.dx,
                  top: h * (m.phone ? 0.68 : 0.62) + flyAt.dy + loopY,
                  width: bf,
                  height: bf * 0.84,
                  child: toy(
                    'bf',
                    'Butterfly',
                    Transform.rotate(
                      angle: loopA,
                      child: Stack(
                        children: [
                          Transform(
                            origin: Offset(30 * bf / 60, 0),
                            transform: Matrix4.diagonal3Values(flap, 1, 1),
                            child: svg(
                              'butterfly_wing_left',
                              width: bf,
                              height: bf * 0.84,
                            ),
                          ),
                          Transform(
                            origin: Offset(30 * bf / 60, 0),
                            transform: Matrix4.diagonal3Values(flap, 1, 1),
                            child: svg(
                              'butterfly_wing_right',
                              width: bf,
                              height: bf * 0.84,
                            ),
                          ),
                          svg('butterfly_body', width: bf, height: bf * 0.84),
                        ],
                      ),
                    ),
                  ),
                ),
                flower('f0', 0, 0.29, 0.01, 5, 0),
                flower('f1', 1, 0.36, 0.05, 6.2, -2),
                flower('f2', 2, 0.555, 0.02, 6.2, -2),
                flower('f3', 3, 0.615, 0.06, 5, 0),
              ],
            );
          },
        );
      },
    );
  }
}

/// The alphabet bunting along the top: one flag per letter on a sagging
/// rope. Letters that start a word in this set are coloured; the current
/// word's letter is bigger and swings; letters whose words are all read get
/// a tick.
class Bunting extends StatefulWidget {
  const Bunting({
    super.key,
    required this.m,
    required this.open,
    required this.done,
    required this.current,
    required this.onFlag,
    required this.seconds,
  });

  final MeadowMetrics m;

  /// Letters with at least one word in the current set.
  final Set<String> open;

  /// Letters whose words have all been read.
  final Set<String> done;
  final String current;
  final ValueChanged<String> onFlag;
  final double seconds;

  static const letters = 'abcdefghijklmnopqrstuvwxyz';

  /// Now and then a wave runs along the flags, left to right, inviting a
  /// tap. This often, in seconds.
  static const inviteEvery = 9.0;

  @override
  State<Bunting> createState() => _BuntingState();
}

class _BuntingState extends State<Bunting> {
  /// The flag tapped last, and when (on the clock in [Bunting.seconds]).
  int _tapped = -1;
  double _tapAt = 0;

  MeadowMetrics get m => widget.m;

  void _tap(int i) {
    setState(() {
      _tapped = i;
      _tapAt = widget.seconds;
    });
    widget.onFlag(Bunting.letters[i]);
  }

  @override
  Widget build(BuildContext context) {
    final sag = m.sag;
    final ropeH = (sag + 10) * m.s;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          bottom: null,
          child: SizedBox(
            height: ropeH,
            child: CustomPaint(
              painter: _RopePainter(sag: sag, scale: m.s),
            ),
          ),
        ),
        Row(children: [for (var i = 0; i < 26; i++) Expanded(child: _flag(i))]),
      ],
    );
  }

  /// Flag [i]'s extra movement now: swing (radians), lift and sideways shake
  /// (design pixels), and a pop in size.
  ({double swing, double lift, double shake, double pop}) _motion(
    int i,
    bool isOpen,
  ) {
    final t = widget.seconds;
    var swing = 0.0, lift = 0.0, shake = 0.0, pop = 1.0;

    // The invitation: a ripple along the flags that have words.
    if (isOpen) {
      final p = (t % Bunting.inviteEvery) - 1.5 - i * 0.05;
      if (p > 0 && p < 0.7) {
        final k = p / 0.7;
        swing += sin(k * 2 * pi) * (1 - k) * 9 * pi / 180;
        lift -= sin(k * pi) * 5;
      }
    }

    // A tapped flag jumps and swings; the rope tugs its neighbours.
    if (_tapped >= 0) {
      final d = (i - _tapped).abs();
      final dt = t - _tapAt - d * 0.06;
      if (d <= 3 && dt > 0 && dt < 1.4) {
        final fade = exp(-3.2 * dt);
        if (d == 0 && !isOpen) {
          // No words yet: a quick "not yet" shake.
          shake = sin(dt * 38) * 4 * fade;
        } else if (d == 0) {
          swing += sin(dt * 12) * 22 * pi / 180 * fade;
          final up = min(dt / 0.4, 1.0);
          lift -= sin(up * pi) * 12;
          pop = 1 + 0.2 * sin(up * pi);
        } else {
          swing += sin(dt * 12) * (9 / d) * pi / 180 * fade;
        }
      }
    }
    return (swing: swing, lift: lift, shake: shake, pop: pop);
  }

  Widget _flag(int i) {
    final letter = Bunting.letters[i];
    final t = (i + 0.5) / 26;
    final sag = m.sag;
    final y = (4 + 4 * sag * t * (1 - t) - 2) * m.s;
    final rot = atan(4 * sag * (1 - 2 * t) / m.buntDesignWidth);
    final isOpen = widget.open.contains(letter);
    final isCurrent = letter == widget.current;
    final motion = _motion(i, isOpen);
    final swing =
        (isCurrent ? sin(2 * pi * widget.seconds / 2.6) * 5 * pi / 180 : 0.0) +
        motion.swing;
    final flagW = m['flagW'], flagH = m['flagH'];

    Widget flag = ClipPath(
      clipper: _FlagClipper(),
      child: Container(
        width: flagW,
        height: flagH,
        color: isOpen ? Meadow.flags[i % 6] : const Color(0xFFF3EEE4),
        alignment: Alignment.topCenter,
        padding: EdgeInsets.only(top: flagH * 0.12),
        child: Text(
          letter,
          style: TextStyle(
            fontFamily: 'Andika',
            fontWeight: FontWeight.w700,
            fontSize: m['flagF'],
            height: 1,
            color: isOpen ? Meadow.ink : const Color(0xFF6B7280),
          ),
        ),
      ),
    );
    if (isCurrent) {
      // A white edge makes the current flag stand out.
      flag = DecoratedBox(
        decoration: const BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Color(0x401F2A44),
              blurRadius: 6,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: flag,
      );
    }
    return Transform.translate(
      offset: Offset(motion.shake * m.s, y + motion.lift * m.s),
      child: Transform.rotate(
        angle: rot,
        alignment: Alignment.topCenter,
        child: Semantics(
          button: true,
          label: isOpen ? 'Letter $letter' : 'Letter $letter, no words yet',
          child: GestureDetector(
            key: Key('flag_$letter'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _tap(i),
            child: SizedBox(
              height: m['flagHit'],
              child: Align(
                alignment: Alignment.topCenter,
                child: Transform.rotate(
                  angle: swing,
                  alignment: Alignment.topCenter,
                  child: Transform.scale(
                    scale: motion.pop,
                    alignment: Alignment.topCenter,
                    child: AnimatedScale(
                      scale: isCurrent ? 1.3 : 1,
                      alignment: Alignment.topCenter,
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOutBack,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          flag,
                          if (widget.done.contains(letter))
                            Positioned(
                              left: flagW * 0.25,
                              bottom: -2,
                              child: _Tick(size: flagW * 0.5),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FlagClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..moveTo(0, 0)
    ..lineTo(s.width, 0)
    ..lineTo(s.width, s.height * 0.74)
    ..lineTo(s.width / 2, s.height)
    ..lineTo(0, s.height * 0.74)
    ..close();

  @override
  bool shouldReclip(_FlagClipper old) => false;
}

class _RopePainter extends CustomPainter {
  const _RopePainter({required this.sag, required this.scale});

  final double sag;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final qy = (4 + 2 * sag) * scale;
    final path = Path()
      ..moveTo(-0.04 * w, -6 * scale)
      ..quadraticBezierTo(-0.02 * w, 2 * scale, 0, 4 * scale)
      ..quadraticBezierTo(w / 2, qy, w, 4 * scale)
      ..quadraticBezierTo(1.02 * w, 2 * scale, 1.04 * w, -6 * scale);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = Meadow.rope,
    );
  }

  @override
  bool shouldRepaint(_RopePainter old) => old.sag != sag || old.scale != scale;
}

/// An orange circle with a white tick: "read".
class _Tick extends StatelessWidget {
  const _Tick({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(
      color: Meadow.sticker,
      shape: BoxShape.circle,
      boxShadow: [BoxShadow(color: Colors.white, spreadRadius: 2)],
    ),
    child: Icon(Icons.check_rounded, color: Colors.white, size: size * 0.75),
  );
}

/// The orange "done" sticker on a card.
class DoneSticker extends StatelessWidget {
  const DoneSticker({super.key, required this.size, this.check = false});

  final double size;

  /// A green check instead of the star (while testing).
  final bool check;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: 12 * pi / 180,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: check ? Meadow.green : Meadow.sticker,
        shape: BoxShape.circle,
        boxShadow: const [
          BoxShadow(color: Colors.white, spreadRadius: 4),
          BoxShadow(
            color: Color(0x331F2A44),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Icon(
        check ? Icons.check_rounded : Icons.star_rounded,
        color: Colors.white,
        size: size * 0.66,
      ),
    ),
  );
}
