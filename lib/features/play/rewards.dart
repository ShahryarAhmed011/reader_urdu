import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:xml/xml.dart';

import '../../core/palette.dart';

/// The picture reward: the puzzle ([child]) squashes together and turns into
/// [picture], which then shrinks away as the puzzle springs back.
class PictureMorph extends StatefulWidget {
  const PictureMorph({
    super.key,
    required this.active,
    required this.picture,
    required this.child,
  });

  static const duration = Duration(milliseconds: 3400);

  /// Set true to play the morph once.
  final bool active;

  /// Picture asset, or null to leave [child] untouched.
  final String? picture;
  final Widget child;

  @override
  State<PictureMorph> createState() => _PictureMorphState();
}

class _PictureMorphState extends State<PictureMorph>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: PictureMorph.duration);
    if (widget.active) _c.forward();
  }

  @override
  void didUpdateWidget(PictureMorph old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _c.forward(from: 0);
    if (!widget.active && old.active) _c.value = 0;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static double _span(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final picture = widget.picture;
    if (picture == null) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = _c.value;
        // 0 = puzzle as normal, 1 = fully squashed away.
        final gone = t < 0.5
            ? Curves.easeIn.transform(_span(t, 0, 0.1))
            : 1 - Curves.elasticOut.transform(_span(t, 0.84, 1));
        final pictureScale =
            Curves.elasticOut.transform(_span(t, 0.06, 0.26)) *
            (1 - Curves.easeIn.transform(_span(t, 0.8, 0.88)));

        // While it is up, the picture keeps bouncing: it hops, squashes when
        // it lands, stretches as it rises, and rocks from side to side.
        final seconds = t * PictureMorph.duration.inMilliseconds / 1000;
        final settled = _span(t, 0.2, 0.3);
        final hop = (seconds * 1.7) % 1;
        final lift = sin(hop * pi) * settled;
        final landing = hop < 0.12 ? sin(hop / 0.12 * pi) * settled : 0.0;
        final rock = sin(seconds * 2 * pi * 0.85) * 0.07 * settled;
        return Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: (1 - gone).clamp(0.0, 1.0),
              child: Transform.scale(
                scaleX: 1 - 0.75 * gone,
                scaleY: 1 + 0.2 * gone,
                child: child,
              ),
            ),
            if (pictureScale > 0)
              IgnorePointer(
                child: LayoutBuilder(
                  builder: (context, box) {
                    // As big as the screen allows, keeping the 8:5 shape.
                    final width = min(
                      box.maxWidth * 0.9,
                      box.maxHeight * 0.82 * 1.6,
                    );
                    final height = width / 1.6;
                    return Center(
                      child: Transform.translate(
                        offset: Offset(0, -lift * height * 0.08),
                        child: Transform.rotate(
                          angle: rock,
                          child: Transform(
                            alignment: Alignment.bottomCenter,
                            transform: Matrix4.diagonal3Values(
                              pictureScale * (1 + landing * 0.1 - lift * 0.03),
                              pictureScale * (1 - landing * 0.1 + lift * 0.04),
                              1,
                            ),
                            child: SizedBox(
                              width: width,
                              height: height,
                              child: SvgPicture.asset(
                                picture,
                                key: const Key('reward_picture'),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
      child: widget.child,
    );
  }
}

/// Splits a scene into the still part and the group with id="mover".
/// Returns null for the mover if the scene has none.
(String base, String? mover) splitMover(String svg) {
  XmlElement? moverIn(XmlDocument doc) {
    for (final e in doc.descendants.whereType<XmlElement>()) {
      if (e.getAttribute('id') == 'mover') return e;
    }
    return null;
  }

  final baseDoc = XmlDocument.parse(svg);
  final inBase = moverIn(baseDoc);
  if (inBase == null) return (svg, null);
  inBase.parent!.children.remove(inBase);

  // Keep only the mover and its ancestors (which may carry transforms).
  final moverDoc = XmlDocument.parse(svg);
  XmlNode node = moverIn(moverDoc)!;
  while (node.parent is XmlElement) {
    final parent = node.parent! as XmlElement;
    parent.children.removeWhere(
      (c) =>
          !identical(c, node) && !(c is XmlElement && c.name.local == 'defs'),
    );
    node = parent;
  }
  return (baseDoc.toXmlString(), moverDoc.toXmlString());
}

/// Shows the sentence's scene on a card, with its "mover" hopping.
class SceneOverlay extends StatefulWidget {
  const SceneOverlay({super.key, required this.scene, required this.sentence});

  final String scene;
  final String sentence;

  @override
  State<SceneOverlay> createState() => _SceneOverlayState();
}

class _SceneOverlayState extends State<SceneOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hop;
  late final Future<(String, String?)> _parts;

  @override
  void initState() {
    super.initState();
    _hop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat();
    _parts = rootBundle.loadString(widget.scene).then(splitMover);
  }

  @override
  void dispose() {
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ColoredBox(
      color: paperColor.withValues(alpha: 0.9),
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.6, end: 1),
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutBack,
          builder: (context, v, child) =>
              Transform.scale(scale: v, child: child),
          child: FractionallySizedBox(
            widthFactor: 0.86,
            heightFactor: 0.8,
            child: FittedBox(
              child: Container(
                width: 1600,
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(56),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x331D2433),
                      blurRadius: 40,
                      offset: Offset(0, 16),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 1544,
                      height: 579,
                      child: FutureBuilder(
                        future: _parts,
                        builder: (context, snap) {
                          final parts = snap.data;
                          if (parts == null) return const SizedBox();
                          return Stack(
                            fit: StackFit.expand,
                            children: [
                              SvgPicture.string(parts.$1),
                              if (parts.$2 != null)
                                AnimatedBuilder(
                                  animation: _hop,
                                  builder: (context, child) =>
                                      Transform.translate(
                                        offset: Offset(
                                          0,
                                          -sin(_hop.value * pi) * 46,
                                        ),
                                        child: child,
                                      ),
                                  child: SvgPicture.string(parts.$2!),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.sentence,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: appFont,
                        fontVariations: fontWeightAxis(600),
                        fontSize: 84,
                        height: 1.1,
                        color: inkColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
