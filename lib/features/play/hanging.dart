import 'dart:math';

import 'package:flutter/material.dart';

/// A word hanging like a sign: it sits on a little board, two chains come
/// down from above the top of the screen to the board's top corners, and
/// the whole thing swings slowly, as if just hung up (a bigger swing at
/// first that settles into a gentle sway).
///
/// [child] fills [rect]; the board is a little larger. Swings about a point
/// above the screen, so the chains look as if they hang from out of sight.
class HangingSign extends StatefulWidget {
  const HangingSign({
    super.key,
    required this.rect,
    required this.child,
    this.still = false,
  });

  final Rect rect;
  final Widget child;

  /// No swinging (reduced motion).
  final bool still;

  @override
  State<HangingSign> createState() => _HangingSignState();
}

class _HangingSignState extends State<HangingSign>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController.unbounded(
    vsync: this,
  );

  /// One full swing there and back, in seconds: slow.
  static const _period = 3.2;

  @override
  void initState() {
    super.initState();
    if (!widget.still) {
      // Runs on in seconds, for as long as the sign is up.
      _clock.animateWith(_Seconds());
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  /// The board the word sits on: a little wider and taller than [word].
  static Rect boardFor(Rect word) => Rect.fromLTRB(
    word.left - word.height * 0.28,
    word.top - word.height * 0.06,
    word.right + word.height * 0.28,
    word.bottom + word.height * 0.14,
  );

  /// The swing at [s] seconds: starts at about 7 degrees and settles to
  /// about 2.5 within a few seconds, then keeps swaying.
  static double angleAt(double s) {
    final reach = 0.045 + 0.08 * exp(-s / 1.6);
    return reach * sin(2 * pi * s / _period);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.rect;
    final board = boardFor(r);
    // The point it swings about: above the screen, over the sign's middle.
    final pivot = Offset(r.center.dx, -r.height * 1.2);
    return AnimatedBuilder(
      animation: _clock,
      builder: (context, child) {
        final angle = widget.still ? 0.0 : angleAt(_clock.value);
        return Transform(
          transform: Matrix4.identity()
            ..translateByDouble(pivot.dx, pivot.dy, 0, 1)
            ..rotateZ(angle)
            ..translateByDouble(-pivot.dx, -pivot.dy, 0, 1),
          child: child,
        );
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The chains, from above the top edge down to the board.
          Positioned.fill(child: CustomPaint(painter: _Chains(board))),
          Positioned.fromRect(
            rect: board,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFFFFDF6),
                borderRadius: BorderRadius.circular(board.height * 0.24),
                border: Border.all(color: const Color(0xFFE3D6BC), width: 3),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x261F2A44),
                    blurRadius: 10,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
            ),
          ),
          Positioned.fromRect(rect: r, child: widget.child),
        ],
      ),
    );
  }
}

/// Time in seconds, for ever.
class _Seconds extends Simulation {
  @override
  double x(double time) => time;

  @override
  double dx(double time) => 1;

  @override
  bool isDone(double time) => false;
}

/// Two chains of links, from above the top edge down to the top of [sign]
/// (the board), a fifth of the way in from each side. The links take turns
/// facing the viewer (an open oval) and side on (a thin bar), as real chain
/// does.
class _Chains extends CustomPainter {
  _Chains(this.sign);

  final Rect sign;

  static const _metal = Color(0xFFA4ADBD);
  static const _edge = Color(0xFF6B7487);

  @override
  void paint(Canvas canvas, Size size) {
    final link = (sign.height * 0.2).clamp(9.0, 16.0);
    final inset = min(sign.width * 0.2, 60.0);
    for (final x in [sign.left + inset, sign.right - inset]) {
      _chain(canvas, x, -link, sign.top + link * 0.3, link);
    }
  }

  void _chain(Canvas canvas, double x, double top, double bottom, double link) {
    final face = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = link * 0.2
      ..color = _metal;
    final faceEdge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = link * 0.2 + 2
      ..color = _edge;
    final side = Paint()..color = _metal;
    final sideEdge = Paint()..color = _edge;
    final step = link * 0.78;
    var i = 0;
    for (var y = top; y < bottom; y += step, i++) {
      final r = Rect.fromCenter(
        center: Offset(x, y + link / 2),
        width: i.isEven ? link * 0.62 : link * 0.22,
        height: link,
      );
      final round = RRect.fromRectAndRadius(r, Radius.circular(link * 0.31));
      if (i.isEven) {
        canvas.drawRRect(round, faceEdge);
        canvas.drawRRect(round, face);
      } else {
        canvas.drawRRect(round.inflate(1), sideEdge);
        canvas.drawRRect(round, side);
      }
    }
  }

  @override
  bool shouldRepaint(_Chains old) => old.sign != sign;
}
