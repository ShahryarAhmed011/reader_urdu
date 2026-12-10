// Pieces shared by the meadow screens (the home screen and the category
// screen): the curved card carousel, the card itself, round buttons, and
// letters drawn as characters.
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/face_anchors.dart';
import '../../core/palette.dart';
import '../play/puzzle_board.dart' show Glyph;
import 'meadow.dart';

/// Cards on a curve: the middle one faces forward, two on each side turn
/// away and shrink, the rest are hidden. The cards follow the finger while
/// dragging and glide to the nearest card on release; taps elsewhere (a side
/// card, a flag) glide there too.
class MeadowCarousel extends StatefulWidget {
  const MeadowCarousel({
    super.key,
    required this.m,
    required this.count,
    required this.index,
    required this.builder,
    required this.onTap,
    required this.onSettled,
    required this.still,
    this.dragKey = const Key('carousel'),
    this.endless = true,
  });

  final MeadowMetrics m;

  /// Round and round (after the last card comes the first again). False:
  /// it stops at the first and the last card, with a little give.
  final bool endless;

  /// Key of the area that takes the swipes.
  final Key dragKey;
  final int count;
  final int index;
  final Widget Function(int i, bool centre) builder;

  /// A card was tapped; [centre] if it was the middle one.
  final void Function(int i, bool centre) onTap;

  /// Called with the card that ends up in the middle after a drag.
  final ValueChanged<int> onSettled;
  final bool still;

  @override
  State<MeadowCarousel> createState() => _MeadowCarouselState();
}

class _MeadowCarouselState extends State<MeadowCarousel>
    with SingleTickerProviderStateMixin {
  /// Position in cards, not wrapped: 3.4 is between cards 3 and 4.
  late final AnimationController _pos = AnimationController.unbounded(
    vsync: this,
    value: widget.index.toDouble(),
  );

  int _wrap(int i) {
    final n = widget.count;
    if (n == 0) return 0;
    if (!widget.endless) return i.clamp(0, n - 1);
    return ((i % n) + n) % n;
  }

  /// The furthest a position may settle: the last card, when not endless.
  double _settleAt(double pos) {
    if (widget.endless) return pos;
    return pos.clamp(0, max(0, widget.count - 1)).toDouble();
  }

  @override
  void didUpdateWidget(MeadowCarousel old) {
    super.didUpdateWidget(old);
    final n = widget.count;
    if (n == 0) return;
    final here = _pos.value.round();
    if (_wrap(here) == widget.index && !_pos.isAnimating) return;
    if (!widget.endless) {
      _glide(widget.index.toDouble(), settle: false);
      return;
    }
    // Glide the short way round to the new card.
    var delta = widget.index - _wrap(here);
    if (delta > n / 2) delta -= n;
    if (delta < -n / 2) delta += n;
    _glide((here + delta).toDouble(), settle: false);
  }

  @override
  void dispose() {
    _pos.dispose();
    super.dispose();
  }

  void _glide(double target, {required bool settle}) {
    final distance = (target - _pos.value).abs();
    final ms = (240 + 160 * distance).clamp(240, 650).round();
    _pos
        .animateTo(
          target,
          duration: Duration(milliseconds: ms),
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() {
          if (settle && mounted) widget.onSettled(_wrap(target.round()));
        });
  }

  /// One card's width of dragging moves one card.
  double get _perCard => widget.m['off1'];

  void _dragUpdate(DragUpdateDetails d) {
    _pos.stop();
    var step = d.delta.dx / _perCard;
    // Past the first or last card it only gives a little, then springs back.
    final pos = _pos.value;
    if (!widget.endless && (pos < 0 || pos > widget.count - 1)) step *= 0.3;
    _pos.value -= step;
  }

  void _dragEnd(DragEndDetails d) {
    // A flick carries on a little, at most two cards.
    final fling = (-(d.primaryVelocity ?? 0) / _perCard * 0.18).clamp(
      -2.0,
      2.0,
    );
    _glide(_settleAt((_pos.value + fling).roundToDouble()), settle: true);
  }

  /// The places on show at [pos]: each a slot on the endless ring (slot k
  /// holds card k, wrapped), its distance from the middle, and how solid it
  /// is, furthest first.
  ///
  /// With six cards or more, a card has faded out at one edge long before it
  /// comes round at the other. With fewer it would have to jump across, so
  /// instead it fades out on one side exactly as its other self fades in on
  /// the other: going round and round stays smooth, and at rest every card
  /// still shows once.
  List<(int, double, double)> _visible(double pos) {
    final n = widget.count;
    if (n == 0) return const [];
    if (!widget.endless) {
      // Only real cards: nothing before the first or after the last.
      return [
        for (var k = (pos - 2.95).floor(); k <= (pos + 2.95).ceil(); k++)
          if (k >= 0 && k < n && (k - pos).abs() < 2.95)
            (k, k - pos, (3 - (k - pos).abs()).clamp(0.0, 1.0)),
      ]..sort((a, b) => b.$2.abs().compareTo(a.$2.abs()));
    }
    final few = n < 6;
    final low = few ? -n / 2 : -2.95;
    final high = few ? n / 2 + 0.5 : 2.95;
    final slots = <(int, double, double)>[];
    for (var k = (pos + low).floor(); k <= (pos + high).ceil(); k++) {
      final d = k - pos;
      if (d <= low || d >= high) continue;
      final opacity = few
          ? (min(d - low, high - d) / 0.5).clamp(0.0, 1.0)
          : (3 - d.abs()).clamp(0.0, 1.0);
      if (opacity > 0) slots.add((k, d, opacity));
    }
    return slots..sort((a, b) => b.$2.abs().compareTo(a.$2.abs()));
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.m;
    return GestureDetector(
      key: widget.dragKey,
      behavior: HitTestBehavior.translucent,
      onHorizontalDragDown: (_) => _pos.stop(),
      onHorizontalDragUpdate: _dragUpdate,
      onHorizontalDragEnd: _dragEnd,
      child: LayoutBuilder(
        builder: (context, box) {
          // Each card paints into its own layer, so while moving only the
          // layers' positions change.
          return AnimatedBuilder(
            animation: _pos,
            builder: (context, _) {
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final (slot, d, opacity) in _visible(_pos.value))
                    _place(slot, d, opacity, box.maxWidth, m),
                ],
              );
            },
          );
        },
      ),
    );
  }

  /// Positions the card in [slot], [d] steps from the middle.
  Widget _place(
    int slot,
    double d,
    double opacity,
    double width,
    MeadowMetrics m,
  ) {
    final i = _wrap(slot);
    final a = d.abs();
    double lerp(double v0, double v1, double v2, double v3) => a <= 1
        ? v0 + (v1 - v0) * a
        : a <= 2
        ? v1 + (v2 - v1) * (a - 1)
        : v2 + (v3 - v2) * (a - 2);
    final x = lerp(0, m['off1'], m['off2'], m['off2']) * d.sign;
    final scale = lerp(1, 0.74, 0.56, 0.3);
    final turn = lerp(0, 24, 34, 34) * pi / 180 * -d.sign;
    final centre = a < 0.5;
    Widget card = RepaintBoundary(
      child: _Floaty(
        on: centre && !widget.still,
        child: widget.builder(i, centre),
      ),
    );
    // Only cards leaving the edge fade; the rest stay fully opaque, which
    // keeps moving cheap.
    if (opacity < 1) card = Opacity(opacity: opacity, child: card);
    // Each card is laid out where it is drawn (moved and scaled), because a
    // widget only receives taps inside its own laid-out box. Only the 3D turn
    // is a paint transform, and taps are caught outside it.
    final w = m['cardW'] * scale, h = m['cardH'] * scale;
    return Positioned(
      key: ValueKey(slot),
      left: width / 2 + x - w / 2,
      top: 20 * m.s + (m['cardH'] - h) / 2,
      width: w,
      height: h,
      child: IgnorePointer(
        ignoring: opacity < 0.5,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => widget.onTap(i, centre),
          child: FittedBox(
            child: SizedBox(
              width: m['cardW'],
              height: m['cardH'],
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 1 / (1400 * m.s))
                  ..rotateY(turn),
                child: card,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The middle card floats gently up and down.
class _Floaty extends StatefulWidget {
  const _Floaty({required this.on, required this.child});

  final bool on;
  final Widget child;

  @override
  State<_Floaty> createState() => _FloatyState();
}

class _FloatyState extends State<_Floaty> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.on) _c.repeat();
  }

  @override
  void didUpdateWidget(_Floaty old) {
    super.didUpdateWidget(old);
    if (widget.on && !_c.isAnimating) _c.repeat();
    if (!widget.on && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) => Transform.translate(
      offset: Offset(0, widget.on ? -3 + 3 * cos(2 * pi * _c.value) : 0),
      child: child,
    ),
    child: widget.child,
  );
}

/// A round white button with a soft shadow that presses down when tapped.
class MeadowRoundButton extends StatefulWidget {
  const MeadowRoundButton({
    super.key,
    required this.size,
    required this.label,
    required this.onTap,
    required this.child,
    this.translucent = false,
  });

  final double size;
  final String label;
  final VoidCallback onTap;
  final Widget child;
  final bool translucent;

  @override
  State<MeadowRoundButton> createState() => _MeadowRoundButtonState();
}

class _MeadowRoundButtonState extends State<MeadowRoundButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: size,
          height: size,
          transform: Matrix4.translationValues(0, _down ? 4 : 0, 0),
          decoration: BoxDecoration(
            color: widget.translucent
                ? Colors.white.withValues(alpha: 0.72)
                : Colors.white,
            shape: BoxShape.circle,
            boxShadow: widget.translucent
                ? const [
                    BoxShadow(
                      color: Color(0x1F1F2A44),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: const Color(0x241F2A44),
                      offset: Offset(0, _down ? 2 : 6),
                    ),
                    const BoxShadow(
                      color: Color(0x241F2A44),
                      blurRadius: 24,
                      offset: Offset(0, 12),
                    ),
                  ],
          ),
          child: IconTheme(
            data: IconThemeData(
              size: size * (widget.translucent ? 0.54 : 0.62),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// What Pip's bubble shows when the Grown-ups button is only tapped.
const grownupsHint = 'Grown-ups: hold for 2 seconds';

/// A round button that opens only after it has been held for [holdTime]
/// while a ring fills around it: the parental gate in front of Grown-ups.
/// A tap or a shorter press calls [onTap] instead, which says to hold.
class MeadowHoldButton extends StatefulWidget {
  const MeadowHoldButton({
    super.key,
    required this.size,
    required this.label,
    required this.onHeld,
    required this.onTap,
    required this.child,
    this.holdTime = const Duration(seconds: 2),
  });

  final double size;
  final String label;
  final VoidCallback onHeld;
  final VoidCallback onTap;
  final Widget child;
  final Duration holdTime;

  @override
  State<MeadowHoldButton> createState() => _MeadowHoldButtonState();
}

class _MeadowHoldButtonState extends State<MeadowHoldButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold;

  /// True from the moment the hold completes until the finger lifts, so
  /// that lift is not taken for a tap.
  bool _held = false;

  @override
  void initState() {
    super.initState();
    _hold = AnimationController(vsync: this, duration: widget.holdTime)
      ..addStatusListener((status) {
        if (status != AnimationStatus.completed) return;
        _held = true;
        _hold.reset();
        widget.onHeld();
      });
  }

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  void _release({required bool lifted}) {
    if (_held) {
      _held = false;
      return;
    }
    _hold.reverse();
    if (lifted) widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return Semantics(
      button: true,
      label:
          '${widget.label}, press and hold for '
          '${widget.holdTime.inSeconds} seconds',
      onLongPress: widget.onHeld,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) {
          _held = false;
          _hold.forward();
        },
        onPointerUp: (_) => _release(lifted: true),
        onPointerCancel: (_) => _release(lifted: false),
        child: AnimatedBuilder(
          animation: _hold,
          builder: (context, child) => SizedBox(
            width: size,
            height: size,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Transform.scale(scale: 1 + _hold.value * 0.1, child: child),
                if (_hold.value > 0)
                  CircularProgressIndicator(
                    value: _hold.value,
                    strokeWidth: size * 0.09,
                    strokeCap: StrokeCap.round,
                    color: Meadow.green,
                  ),
              ],
            ),
          ),
          // The look of the other round buttons; the holding is done here.
          child: ExcludeSemantics(
            child: IgnorePointer(
              child: MeadowRoundButton(
                size: size,
                label: widget.label,
                translucent: true,
                onTap: () {},
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A card's frame: a picture (or [figure]) on a tinted circle, a [title]
/// under it, a [chip] in the corner, and a sticker once it is [done].
class MeadowCardShell extends StatelessWidget {
  const MeadowCardShell({
    super.key,
    required this.m,
    required this.label,
    required this.tint,
    required this.title,
    required this.chip,
    this.picture,
    this.figure,
    this.picturePadding = 0.06,
    this.done = false,
    this.doneKey,
  });

  final MeadowMetrics m;

  /// Read out by screen readers.
  final String label;

  /// The circle behind the picture.
  final Color tint;
  final Widget title;
  final String chip;

  /// Picture asset, drawn on the circle.
  final String? picture;

  /// Drawn on the circle when there is no [picture]: letter characters.
  final Widget? figure;

  /// Space around the [picture], as a share of the circle's height.
  final double picturePadding;
  final bool done;
  final Key? doneKey;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: m['cardW'],
          height: m['cardH'],
          padding: EdgeInsets.all(m['cardPad']),
          decoration: BoxDecoration(
            color: Meadow.cream,
            borderRadius: BorderRadius.circular(m['cardR']),
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x331F2A44),
                blurRadius: 44,
                offset: Offset(0, 22),
              ),
              BoxShadow(color: Color(0x0F1F2A44), offset: Offset(0, 3)),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _circle(),
              Flexible(child: title),
            ],
          ),
        ),
        // Chip, bottom right.
        Positioned(
          right: 14 * m.s,
          bottom: 12 * m.s,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 10 * m.s,
              vertical: 5 * m.s,
            ),
            decoration: BoxDecoration(
              color: Meadow.chip,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              chip,
              style: TextStyle(
                fontFamily: 'Fredoka',
                fontVariations: const [FontVariation('wght', 600)],
                fontSize: m['chip'],
                height: 1,
                color: Meadow.inkSoft,
              ),
            ),
          ),
        ),
        if (done)
          Positioned(
            right: -12 * m.s,
            top: -12 * m.s,
            child: DoneSticker(key: doneKey, size: m['cardW'] * 0.1),
          ),
      ],
    ),
  );

  Widget _circle() => SizedBox(
    width: m['illoW'],
    height: m['illoH'],
    child: Stack(
      children: [
        // A soft tinted circle behind the picture.
        Positioned(
          left: m['illoW'] * 0.09,
          right: m['illoW'] * 0.09,
          top: m['illoH'] * 0.06,
          bottom: 0,
          child: DecoratedBox(
            decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
          ),
        ),
        if (picture != null)
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.all(m['illoH'] * picturePadding),
              child: SvgPicture.asset(picture!, fit: BoxFit.contain),
            ),
          )
        else if (figure != null)
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                m['illoW'] * 0.12,
                m['illoH'] * 0.12,
                m['illoW'] * 0.12,
                m['illoH'] * 0.04,
              ),
              child: figure,
            ),
          ),
      ],
    ),
  );
}

/// [text] drawn the way the puzzle draws its pieces: each character in its
/// own colour, patterned and outlined, with a friendly face, together
/// filling the box.
class GlyphCharacters extends StatelessWidget {
  const GlyphCharacters({
    super.key,
    required this.text,
    this.colour = 0,
    this.patterns = const [],
    this.faces,
  });

  final String text;

  /// Index into the piece colours for the first character; the rest follow.
  final int colour;
  final List<ui.Image> patterns;
  final Map<String, String>? faces;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final fontSize = box.maxHeight * 0.92;
      final style = TextStyle(
        fontFamily: appFont,
        fontSize: fontSize,
        height: 1.0,
        fontVariations: fontWeightAxis(700),
      );
      final chars = text.split('');
      return FittedBox(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (k, ch) in chars.indexed)
              _character(ch, colour + k, style, fontSize),
          ],
        ),
      );
    },
  );

  Widget _character(String ch, int index, TextStyle style, double fontSize) {
    final tp = TextPainter(
      text: TextSpan(text: ch, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final size = tp.size;
    final baseline = tp.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    tp.dispose();
    final color = pieceColor(index);
    final anchor = faceAnchors[ch];
    final face = faces;
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Glyph(
              ch,
              style,
              color: color,
              strokeColor: darken(color),
              strokeWidth: fontSize * 0.07,
              pattern: patterns.isEmpty
                  ? null
                  : patterns[index % patterns.length],
              patternTile: fontSize * 0.42,
            ),
          ),
          if (face != null && anchor != null)
            Positioned.fromRect(
              rect: Rect.fromCenter(
                center: Offset(
                  anchor.dx * fontSize,
                  baseline + anchor.dy * fontSize,
                ),
                width: anchor.side * fontSize,
                height: anchor.side * fontSize,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  SvgPicture.asset(face['eyes_open']!),
                  SvgPicture.asset(face['mouth_small']!),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
