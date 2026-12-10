import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding, Ticker;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:xml/xml.dart';

/// One frame of a [Motion]: where it is at [t] (0 to 1 through the loop).
class MotionFrame {
  const MotionFrame(
    this.t, {
    this.dx = 0,
    this.dy = 0,
    this.turn = 0,
    this.sx = 1,
    this.sy = 1,
    this.opacity = 1,
    this.skewX = 0,
  });

  final double t;

  /// Moved, in the art's own units (as in its viewBox).
  final double dx, dy;

  /// Turned, in degrees.
  final double turn;
  final double sx, sy;
  final double opacity;

  /// Slanted sideways, in degrees.
  final double skewX;

  static MotionFrame lerp(MotionFrame a, MotionFrame b, double k) =>
      MotionFrame(
        a.t + (b.t - a.t) * k,
        dx: a.dx + (b.dx - a.dx) * k,
        dy: a.dy + (b.dy - a.dy) * k,
        turn: a.turn + (b.turn - a.turn) * k,
        sx: a.sx + (b.sx - a.sx) * k,
        sy: a.sy + (b.sy - a.sy) * k,
        opacity: a.opacity + (b.opacity - a.opacity) * k,
        skewX: a.skewX + (b.skewX - a.skewX) * k,
      );
}

/// Something that says where a moving part is at any moment.
abstract class _Source {
  /// Where it is [seconds] after the picture started moving.
  MotionFrame frameAt(double seconds);
}

/// A [Motion] from the app's own table, started after [delay].
class _Fixed implements _Source {
  _Fixed(this.motion, this.delay);

  final Motion motion;
  final double delay;
  Offset _origin = Offset.zero;

  @override
  MotionFrame frameAt(double seconds) => motion.at(seconds - delay);
}

/// A looping movement of one part of a picture, as the artist set it in
/// CSS: its keyframes, length, easing, and the point it turns around.
class Motion {
  const Motion(
    this.frames, {
    required this.seconds,
    this.curve = Curves.easeInOut,
    this.alternate = false,
    this.origin,
    this.boxOrigin,
  });

  final List<MotionFrame> frames;
  final double seconds;

  /// Easing within each step between two keyframes.
  final Curve curve;

  /// Back and forth (CSS `alternate`) rather than round and round.
  final bool alternate;

  /// The point it turns and scales around, in the art's units. If null, the
  /// part's own `transform-origin` style is used, or [boxOrigin].
  final Offset? origin;

  /// Around a point of the part's own box (CSS `transform-box: fill-box`):
  /// (0.5, 1) is the middle of its bottom edge.
  final Alignment? boxOrigin;

  /// Where it is [seconds] after it started.
  MotionFrame at(double time) {
    var local = time / seconds;
    var loop = local - local.floorToDouble();
    if (alternate && local.floor().isOdd) loop = 1 - loop;
    for (var i = 0; i < frames.length - 1; i++) {
      final a = frames[i], b = frames[i + 1];
      if (loop <= b.t) {
        final span = b.t - a.t;
        final k = span <= 0 ? 1.0 : ((loop - a.t) / span).clamp(0.0, 1.0);
        return MotionFrame.lerp(a, b, curve.transform(k));
      }
    }
    return frames.last;
  }
}

/// The movements the delivered art uses, by the class its parts carry.
abstract final class ArtMotions {
  /// Word art (`words/<word>/word.svg`): the parts in its mover group.
  static const word = <String, Motion>{
    // Candle flames: squeeze and stretch, leaning from side to side.
    'flame': Motion(
      [
        MotionFrame(0, turn: -4),
        MotionFrame(0.5, sx: 0.92, sy: 1.12, turn: 4),
        MotionFrame(1, turn: -4),
      ],
      seconds: 0.8,
      boxOrigin: Alignment.bottomCenter,
    ),
    // A wagging tail.
    'tail': Motion(
      [MotionFrame(0, turn: -14), MotionFrame(1, turn: 16)],
      seconds: 0.5,
      alternate: true,
    ),
    // Balls bouncing on the letters.
    'bounce': Motion(
      [MotionFrame(0), MotionFrame(0.5, dy: -56), MotionFrame(1)],
      seconds: 0.9,
      curve: Cubic(.3, 0, .7, 1),
    ),
    // The sun's rays going round.
    'spin': Motion(
      [MotionFrame(0), MotionFrame(1, turn: 360)],
      seconds: 24,
      curve: Curves.linear,
    ),
    // Bubbles rising and fading.
    'bubble': Motion([
      MotionFrame(0, dy: 24, opacity: 0),
      MotionFrame(0.2, dy: 11.2),
      MotionFrame(0.8, dy: -27.2),
      MotionFrame(1, dy: -40, opacity: 0),
    ], seconds: 2.4),
  };

  static const _bob = Motion([
    MotionFrame(0),
    MotionFrame(0.5, dy: -4),
    MotionFrame(1),
  ], seconds: 2.4);

  /// The bear's moves (`characters/bear/move_<name>.svg`).
  static const bear = <String, Map<String, Motion>>{
    'idle': {
      'p-body': Motion(
        [MotionFrame(0), MotionFrame(0.5, sx: 1.02, sy: 1.04), MotionFrame(1)],
        seconds: 2.4,
        origin: Offset(200, 364),
      ),
      'p-head': _bob,
      'p-arm_left': _bob,
      'p-arm_right': _bob,
    },
    'wave': {
      'p-arm_right': Motion(
        [MotionFrame(0, turn: -118), MotionFrame(1, turn: -160)],
        seconds: 0.45,
        alternate: true,
        origin: Offset(260, 252),
      ),
      'p-head': Motion(
        [MotionFrame(0, turn: -5), MotionFrame(1, turn: -5)],
        seconds: 1,
        origin: Offset(200, 236),
      ),
    },
    'jump': {
      'all': Motion(
        [
          MotionFrame(0, sx: 1.06, sy: 0.92),
          MotionFrame(0.15),
          MotionFrame(0.5, dy: -70, sx: 0.97, sy: 1.04),
          MotionFrame(0.85),
          MotionFrame(1, sx: 1.06, sy: 0.92),
        ],
        seconds: 1.1,
        curve: Cubic(.3, 0, .4, 1),
        origin: Offset(200, 376),
      ),
      'p-arm_left': Motion(
        [MotionFrame(0), MotionFrame(0.5, turn: 130), MotionFrame(1)],
        seconds: 1.1,
        origin: Offset(140, 252),
      ),
      'p-arm_right': Motion(
        [MotionFrame(0), MotionFrame(0.5, turn: -130), MotionFrame(1)],
        seconds: 1.1,
        origin: Offset(260, 252),
      ),
      'shadow': Motion(
        [MotionFrame(0), MotionFrame(0.5, sx: 0.6, sy: 0.6), MotionFrame(1)],
        seconds: 1.1,
        curve: Cubic(.3, 0, .4, 1),
        origin: Offset(200, 378),
      ),
    },
  };
}

/// An SVG picture whose parts move as its artist set them: each part with a
/// class in [motions] loops its [Motion], everything else stays still. The
/// picture keeps its own shape (its viewBox); size it with the parent.
class SvgMotionArt extends StatefulWidget {
  const SvgMotionArt(
    this.asset, {
    super.key,
    required this.motions,
    this.still = false,
    this.since,
  });

  final String asset;
  final Map<String, Motion> motions;

  /// Drawn without moving (for screen readers' reduced motion, or tests).
  final bool still;

  /// The frame time (SchedulerBinding's currentSystemFrameTimeStamp) the
  /// picture started playing at. Two copies given the same time play in
  /// step, so a picture handed from one place to another carries on rather
  /// than starting again. Null: it starts when it appears.
  final Duration? since;

  /// The picture's viewBox, once it has been read (null before).
  static Future<Rect?> viewBox(String asset) async =>
      (await _parse(asset, const {}))?.viewBox;

  /// How a word's whole drawing should dance, from what moves in it: a
  /// bouncing part makes it bounce, bubbles make it swim, a tail makes it
  /// wiggle, spinning rays make it pulse, anything else wobbles like jelly.
  static Future<String> danceOf(String asset) async {
    try {
      final text = await rootBundle.loadString(asset);
      // Art that brings its own animation moves as its artist made it.
      if (text.contains('@keyframes')) return 'none';
      for (final (cls, dance) in const [
        ('bounce', 'bounce'),
        ('bubble', 'swim'),
        ('tail', 'wiggle'),
        ('spin', 'pulse'),
      ]) {
        if (text.contains('class="$cls"')) return dance;
      }
    } catch (_) {}
    return 'jelly';
  }

  static final _cache = <String, Future<_Parsed?>>{};

  /// Pictures already read, so a second copy draws on its first frame.
  static final _ready = <String, _Parsed?>{};

  static String _key(String asset, Map<String, Motion> motions) =>
      '$asset|${motions.keys.join(',')}';

  static Future<_Parsed?> _parse(String asset, Map<String, Motion> motions) =>
      _cache[_key(asset, motions)] ??= () async {
        _Parsed? art;
        try {
          final text = await rootBundle.loadString(asset);
          art = _Parsed.of(text, motions);
        } catch (_) {}
        _ready[_key(asset, motions)] = art;
        return art;
      }();

  @override
  State<SvgMotionArt> createState() => _SvgMotionArtState();
}

class _SvgMotionArtState extends State<SvgMotionArt>
    with SingleTickerProviderStateMixin {
  _Parsed? _art;

  /// Started once the picture is read, if anything in it moves.
  Ticker? _ticker;
  double _seconds = 0;

  @override
  void initState() {
    super.initState();
    final key = SvgMotionArt._key(widget.asset, widget.motions);
    if (SvgMotionArt._ready.containsKey(key)) {
      _show(SvgMotionArt._ready[key]);
    } else {
      SvgMotionArt._parse(widget.asset, widget.motions).then((art) {
        if (mounted) setState(() => _show(art));
      });
    }
  }

  void _show(_Parsed? art) {
    _art = art;
    if (widget.still || art == null || !art.moves) return;
    _seconds = _now(Duration.zero);
    _ticker = createTicker((elapsed) {
      setState(() => _seconds = _now(elapsed));
    })..start();
  }

  /// Seconds into the picture's animation.
  double _now(Duration elapsed) {
    final since = widget.since;
    final t = since == null
        ? elapsed
        : SchedulerBinding.instance.currentSystemFrameTimeStamp - since;
    return max(0, t.inMicroseconds / 1e6);
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final art = _art;
    if (art == null) return const SizedBox.shrink();
    return AspectRatio(
      aspectRatio: art.viewBox.width / art.viewBox.height,
      child: LayoutBuilder(
        builder: (context, box) {
          final scale = box.maxWidth / art.viewBox.width;
          return Stack(
            fit: StackFit.expand,
            children: [
              for (final layer in art.layers)
                layer.build(_seconds, scale, art.viewBox.topLeft),
            ],
          );
        },
      ),
    );
  }
}

/// A picture split into layers: runs of still parts (each drawn as one SVG
/// over the whole picture) and moving parts (each a [_Moving] holding its
/// own layers), in the order they are drawn.
class _Parsed {
  _Parsed(this.viewBox, this.layers, this.moves);

  final Rect viewBox;
  final List<_Layer> layers;
  final bool moves;

  static _Parsed? of(String text, Map<String, Motion> motions) {
    final doc = XmlDocument.parse(text);
    final root = doc.rootElement;
    final box = (root.getAttribute('viewBox') ?? '')
        .trim()
        .split(RegExp(r'[\s,]+'))
        .map(double.tryParse)
        .toList();
    if (box.length != 4 || box.any((v) => v == null)) return null;
    final viewBox = Rect.fromLTWH(box[0]!, box[1]!, box[2]!, box[3]!);
    final css = _Css.parse(
      root.descendantElements
          .where((e) => e.name.local == 'style')
          .map((e) => e.innerText)
          .join('\n'),
    );
    // Every clip path and definition goes into every layer, so a layer can
    // use one that is written elsewhere in the picture.
    final defs = StringBuffer();
    for (final e in root.descendantElements) {
      if (e.name.local == 'defs' || e.name.local == 'clipPath') {
        if (e.parentElement?.name.local == 'defs') continue;
        defs.write(e.toXmlString());
      }
    }
    var moves = false;
    final header =
        '<svg xmlns="http://www.w3.org/2000/svg" '
        'viewBox="${root.getAttribute('viewBox')}" '
        'width="${viewBox.width}" height="${viewBox.height}">'
        '<defs>$defs</defs>';

    // How each part moves: its own CSS animation, or else a motion from the
    // app's table for its class. Worked out once per part.
    final sources = <XmlElement, _Source?>{};
    _Source? sourceOf(XmlElement e) => sources.putIfAbsent(e, () {
      final style = e.getAttribute('style') ?? '';
      final own = _CssMotion.of(css.declsFor(e), css, () => _boxOf(e));
      if (own != null) return own;
      for (final c in (e.getAttribute('class') ?? '').split(' ')) {
        final m = motions[c];
        if (m == null) continue;
        return _Fixed(m, _delay(style))
          .._origin =
              m.origin ??
              _styleOrigin(style) ??
              (m.boxOrigin ?? Alignment.center).withinRect(_boxOf(e));
      }
      return null;
    });

    final hasMotion = <XmlElement, bool>{};
    bool moving(XmlElement e) => hasMotion.putIfAbsent(
      e,
      () => sourceOf(e) != null || e.childElements.any(moving),
    );

    // A part with a fixed CSS opacity and no animation: the SVG reader does
    // not read CSS, so the opacity is written on the part itself.
    for (final e in root.descendantElements.toList()) {
      final opacity = css.declsFor(e)['opacity'];
      if (opacity != null && sourceOf(e) == null) {
        e.setAttribute('opacity', opacity);
      }
    }

    // The attributes a group passes down to its parts, without its class
    // and style (the moving is done here).
    String open(XmlElement g) {
      final attrs = g.attributes
          .where((a) => a.name.local != 'class' && a.name.local != 'style')
          .where((a) => a.name.local != 'id')
          .map((a) => a.toXmlString())
          .join(' ');
      return '<g $attrs>';
    }

    List<_Layer> split(XmlElement parent, List<String> wrappers) {
      final layers = <_Layer>[];
      final run = StringBuffer();
      void flush() {
        if (run.isEmpty) return;
        final opened = wrappers.join();
        final closed = '</g>' * wrappers.length;
        layers.add(_Still('$header$opened$run$closed</svg>'));
        run.clear();
      }

      for (final child in parent.children) {
        if (child is! XmlElement) continue;
        final name = child.name.local;
        if (const {'defs', 'clipPath', 'title', 'style'}.contains(name)) {
          continue;
        }
        if (!moving(child)) {
          run.write(child.toXmlString());
          continue;
        }
        flush();
        final source = sourceOf(child);
        if (source == null) {
          layers.addAll(split(child, [...wrappers, open(child)]));
          continue;
        }
        moves = true;
        final inner = name == 'g'
            ? split(child, [...wrappers, open(child)])
            : [
                _Still(
                  '$header${wrappers.join()}${child.toXmlString()}${'</g>' * wrappers.length}</svg>',
                ),
              ];
        layers.add(
          _Moving(
            source,
            origin: switch (source) {
              _CssMotion() => source.origin,
              _Fixed() => source._origin,
              _ => Offset.zero,
            },
            layers: inner,
          ),
        );
      }
      flush();
      return layers;
    }

    final layers = split(root, const []);
    return _Parsed(viewBox, layers, moves);
  }

  /// `animation-delay:-0.23s` as seconds (negative: already under way).
  static double _delay(String style) {
    final m = RegExp(r'animation-delay:\s*(-?[\d.]+)s').firstMatch(style);
    return m == null ? 0 : double.parse(m.group(1)!);
  }

  /// `transform-origin:552.4px 290px`.
  static Offset? _styleOrigin(String style) {
    final m = RegExp(
      r'transform-origin:\s*(-?[\d.]+)px\s+(-?[\d.]+)px',
    ).firstMatch(style);
    if (m == null) return null;
    return Offset(double.parse(m.group(1)!), double.parse(m.group(2)!));
  }

  /// [e]'s box, worked out from the shapes in it.
  static Rect _boxOf(XmlElement e) {
    var left = double.infinity, top = double.infinity;
    var right = -double.infinity, bottom = -double.infinity;
    void add(double x, double y) {
      left = min(left, x);
      right = max(right, x);
      top = min(top, y);
      bottom = max(bottom, y);
    }

    double n(XmlElement el, String a) =>
        double.tryParse(el.getAttribute(a) ?? '') ?? 0;
    for (final el in [e, ...e.descendantElements]) {
      switch (el.name.local) {
        case 'path':
          final d = el.getAttribute('d') ?? '';
          // Absolute points only (as the delivered art is drawn).
          if (RegExp(r'[a-zHVA]').hasMatch(d)) break;
          final v = RegExp(
            r'-?\d*\.?\d+(?:e-?\d+)?',
          ).allMatches(d).map((m) => double.parse(m.group(0)!)).toList();
          for (var i = 0; i + 1 < v.length; i += 2) {
            add(v[i], v[i + 1]);
          }
        case 'circle':
          final r = n(el, 'r');
          add(n(el, 'cx') - r, n(el, 'cy') - r);
          add(n(el, 'cx') + r, n(el, 'cy') + r);
        case 'ellipse':
          add(n(el, 'cx') - n(el, 'rx'), n(el, 'cy') - n(el, 'ry'));
          add(n(el, 'cx') + n(el, 'rx'), n(el, 'cy') + n(el, 'ry'));
        case 'rect':
          add(n(el, 'x'), n(el, 'y'));
          add(n(el, 'x') + n(el, 'width'), n(el, 'y') + n(el, 'height'));
      }
    }
    if (left > right) return Rect.zero;
    return Rect.fromLTRB(left, top, right, bottom);
  }
}

sealed class _Layer {
  Widget build(double seconds, double scale, Offset viewOrigin);
}

class _Still extends _Layer {
  _Still(this.svg);

  final String svg;
  late final Widget _picture = SvgPicture.string(svg, fit: BoxFit.fill);

  @override
  Widget build(double seconds, double scale, Offset viewOrigin) => _picture;
}

class _Moving extends _Layer {
  _Moving(this.source, {required this.origin, required this.layers});

  final _Source source;
  final Offset origin;
  final List<_Layer> layers;

  @override
  Widget build(double seconds, double scale, Offset viewOrigin) {
    final f = source.frameAt(seconds);
    final o = (origin - viewOrigin) * scale;
    final m = Matrix4.identity()
      ..translateByDouble(o.dx + f.dx * scale, o.dy + f.dy * scale, 0, 1)
      ..rotateZ(f.turn * pi / 180);
    if (f.skewX != 0) {
      m.multiply(Matrix4.identity()..setEntry(0, 1, tan(f.skewX * pi / 180)));
    }
    m
      ..scaleByDouble(f.sx, f.sy, 1, 1)
      ..translateByDouble(-o.dx, -o.dy, 0, 1);
    Widget child = Stack(
      fit: StackFit.expand,
      children: [
        for (final layer in layers) layer.build(seconds, scale, viewOrigin),
      ],
    );
    child = Transform(transform: m, child: child);
    if (f.opacity < 1) {
      child = Opacity(opacity: f.opacity.clamp(0.0, 1.0), child: child);
    }
    return child;
  }
}

/// The CSS in an SVG picture, as far as its animations need: the rules for
/// classes and elements, and the keyframes.
class _Css {
  final Map<String, Map<String, String>> _classes = {};
  final Map<String, Map<String, String>> _elements = {};
  final Map<String, List<(double, Map<String, String>)>> keyframes = {};

  static _Css parse(String text) {
    final css = _Css();
    text = text.replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '');
    for (final (prelude, body) in _blocks(text)) {
      if (prelude.startsWith('@keyframes')) {
        final name = prelude.substring('@keyframes'.length).trim();
        final frames = <(double, Map<String, String>)>[];
        for (final (at, decls) in _blocks(body)) {
          final d = _decls(decls);
          for (final part in at.split(',')) {
            final p = part.trim();
            final t = p == 'from'
                ? 0.0
                : p == 'to'
                ? 1.0
                : (double.tryParse(p.replaceAll('%', '')) ?? -100) / 100;
            if (t >= 0 && t <= 1) frames.add((t, d));
          }
        }
        css.keyframes[name] = frames;
        continue;
      }
      if (prelude.startsWith('@')) continue; // @media and the like
      final d = _decls(body);
      for (final selector in prelude.split(',')) {
        final sel = selector.trim();
        if (RegExp(r'^\.[\w-]+$').hasMatch(sel)) {
          (css._classes[sel.substring(1)] ??= {}).addAll(d);
        } else if (RegExp(r'^[a-zA-Z]+$').hasMatch(sel)) {
          (css._elements[sel] ??= {}).addAll(d);
        }
      }
    }
    return css;
  }

  /// The declarations that apply to [e]: its element's rule, its classes'
  /// rules in order, then its own style attribute.
  Map<String, String> declsFor(XmlElement e) {
    final out = <String, String>{...?_elements[e.name.local]};
    for (final c in (e.getAttribute('class') ?? '').split(' ')) {
      if (c.isNotEmpty) out.addAll(_classes[c] ?? const {});
    }
    final style = e.getAttribute('style');
    if (style != null) out.addAll(_decls(style));
    return out;
  }

  /// The top-level `prelude { body }` blocks of [css].
  static List<(String, String)> _blocks(String css) {
    final out = <(String, String)>[];
    var i = 0;
    while (i < css.length) {
      final open = css.indexOf('{', i);
      if (open < 0) break;
      var depth = 1, j = open + 1;
      while (j < css.length && depth > 0) {
        if (css[j] == '{') depth++;
        if (css[j] == '}') depth--;
        j++;
      }
      out.add((css.substring(i, open).trim(), css.substring(open + 1, j - 1)));
      i = j;
    }
    return out;
  }

  static Map<String, String> _decls(String body) {
    final out = <String, String>{};
    for (final d in body.split(';')) {
      final colon = d.indexOf(':');
      if (colon < 0) continue;
      final value = d.substring(colon + 1).replaceAll('!important', '').trim();
      out[d.substring(0, colon).trim().toLowerCase()] = value;
    }
    return out;
  }
}

/// A part moving as its CSS says: the keyframes of its animation, how long
/// it lasts, its easing and delay, whether it goes back and forth, and the
/// point it turns around. Transform and opacity have their own keyframes,
/// as in CSS.
class _CssMotion implements _Source {
  _CssMotion._({
    required this.seconds,
    required this.delay,
    required this.curve,
    required this.alternate,
    required this.origin,
    required this.baseOpacity,
    required this.moves,
    required this.fades,
  });

  final double seconds, delay;
  final Curve curve;
  final bool alternate;
  final Offset origin;
  final double baseOpacity;
  final List<(double, MotionFrame)> moves;
  final List<(double, double)> fades;

  /// The animation the declarations [d] give a part, or null if none.
  /// [box] is the part's own box, for a `fill-box` origin in percent.
  static _CssMotion? of(Map<String, String> d, _Css css, Rect Function() box) {
    String? name;
    double? duration;
    var delay = 0.0;
    Curve curve = const Cubic(0.25, 0.1, 0.25, 1); // CSS "ease"
    var alternate = false;
    final shorthand = d['animation'];
    if (shorthand != null) {
      var times = 0;
      for (final m in RegExp(
        r'cubic-bezier\([^)]*\)|steps\([^)]*\)|\S+',
      ).allMatches(shorthand)) {
        final t = m.group(0)!;
        final time = _time(t);
        if (time != null) {
          times++ == 0 ? duration = time : delay = time;
        } else if (_curve(t) case final c?) {
          curve = c;
        } else if (t.startsWith('alternate')) {
          alternate = true;
        } else if (!const {
              'infinite',
              'normal',
              'reverse',
              'forwards',
              'backwards',
              'both',
              'none',
              'running',
              'paused',
            }.contains(t) &&
            double.tryParse(t) == null) {
          name = t;
        }
      }
    }
    name = d['animation-name'] ?? name;
    duration = _time(d['animation-duration'] ?? '') ?? duration;
    delay = _time(d['animation-delay'] ?? '') ?? delay;
    curve = _curve(d['animation-timing-function'] ?? '') ?? curve;
    if (d['animation-direction'] case final dir?) {
      alternate = dir.startsWith('alternate');
    }
    final frames = css.keyframes[name];
    if (name == null || frames == null || duration == null || duration <= 0) {
      return null;
    }
    final baseOpacity = double.tryParse(d['opacity'] ?? '') ?? 1;
    final moves = <(double, MotionFrame)>[];
    final fades = <(double, double)>[];
    for (final (t, f) in frames) {
      if (f['transform'] case final v?) moves.add((t, _transform(v)));
      if (f['opacity'] case final v?) {
        fades.add((t, double.tryParse(v) ?? baseOpacity));
      }
    }
    int byTime((double, Object) a, (double, Object) b) => a.$1.compareTo(b.$1);
    moves.sort(byTime);
    fades.sort(byTime);
    // A missing 0% or 100% is the part as it is without the animation.
    if (moves.isNotEmpty) {
      if (moves.first.$1 > 0) moves.insert(0, (0, const MotionFrame(0)));
      if (moves.last.$1 < 1) moves.add((1, const MotionFrame(1)));
    }
    if (fades.isNotEmpty) {
      if (fades.first.$1 > 0) fades.insert(0, (0, baseOpacity));
      if (fades.last.$1 < 1) fades.add((1, baseOpacity));
    }
    return _CssMotion._(
      seconds: duration,
      delay: delay,
      curve: curve,
      alternate: alternate,
      origin: _origin(
        d['transform-origin'],
        fillBox: d['transform-box'] == 'fill-box',
        box: box,
      ),
      baseOpacity: baseOpacity,
      moves: moves,
      fades: fades,
    );
  }

  @override
  MotionFrame frameAt(double time) {
    final local = time - delay;
    // Before its delay is over, a part is as it is without the animation.
    if (local < 0) return MotionFrame(0, opacity: baseOpacity);
    final loops = local / seconds;
    var p = loops - loops.floorToDouble();
    if (alternate && loops.floor().isOdd) p = 1 - p;
    final move = _at(moves, p, MotionFrame.lerp) ?? const MotionFrame(0);
    final fade =
        _at(fades, p, (double a, double b, double k) => a + (b - a) * k) ??
        baseOpacity;
    return MotionFrame(
      p,
      dx: move.dx,
      dy: move.dy,
      turn: move.turn,
      sx: move.sx,
      sy: move.sy,
      skewX: move.skewX,
      opacity: fade,
    );
  }

  /// [track] at [p], eased within the step it falls in.
  T? _at<T>(List<(double, T)> track, double p, T Function(T, T, double) lerp) {
    if (track.isEmpty) return null;
    for (var i = 0; i < track.length - 1; i++) {
      final (ta, a) = track[i];
      final (tb, b) = track[i + 1];
      if (p <= tb) {
        final span = tb - ta;
        final k = span <= 0 ? 1.0 : ((p - ta) / span).clamp(0.0, 1.0);
        return lerp(a, b, curve.transform(k));
      }
    }
    return track.last.$2;
  }

  /// `0.9s`, `900ms`.
  static double? _time(String t) {
    final m = RegExp(r'^(-?[\d.]+)(ms|s)$').firstMatch(t.trim());
    if (m == null) return null;
    final v = double.parse(m.group(1)!);
    return m.group(2) == 'ms' ? v / 1000 : v;
  }

  static Curve? _curve(String t) {
    switch (t.trim()) {
      case 'linear':
        return Curves.linear;
      case 'ease':
        return const Cubic(0.25, 0.1, 0.25, 1);
      case 'ease-in':
        return const Cubic(0.42, 0, 1, 1);
      case 'ease-out':
        return const Cubic(0, 0, 0.58, 1);
      case 'ease-in-out':
        return const Cubic(0.42, 0, 0.58, 1);
    }
    final m = RegExp(r'^cubic-bezier\(([^)]*)\)$').firstMatch(t.trim());
    if (m != null) {
      final v = m
          .group(1)!
          .split(',')
          .map((x) => double.parse(x.trim()))
          .toList();
      if (v.length == 4) return Cubic(v[0], v[1], v[2], v[3]);
    }
    if (t.trim().startsWith('steps(')) return Curves.linear;
    return null;
  }

  /// A CSS transform list as one frame: moved, turned, scaled, slanted.
  static MotionFrame _transform(String v) {
    double dx = 0, dy = 0, turn = 0, sx = 1, sy = 1, skew = 0;
    for (final m in RegExp(r'([a-zA-Z]+)\(([^)]*)\)').allMatches(v)) {
      final args = m
          .group(2)!
          .split(RegExp(r'[\s,]+'))
          .where((a) => a.isNotEmpty)
          .toList();
      double len(int i) => i < args.length
          ? double.tryParse(args[i].replaceAll('px', '')) ?? 0
          : 0;
      double angle(int i) {
        if (i >= args.length) return 0;
        final a = args[i];
        final n = double.tryParse(a.replaceAll(RegExp(r'[a-z]+$'), '')) ?? 0;
        if (a.endsWith('rad')) return n * 180 / pi;
        if (a.endsWith('turn')) return n * 360;
        return n;
      }

      switch (m.group(1)!) {
        case 'translate':
          dx += len(0);
          dy += len(1);
        case 'translateX':
          dx += len(0);
        case 'translateY':
          dy += len(0);
        case 'rotate':
          turn += angle(0);
        case 'scale':
          final x = double.tryParse(args.isEmpty ? '1' : args[0]) ?? 1;
          sx *= x;
          sy *= args.length > 1 ? double.tryParse(args[1]) ?? x : x;
        case 'scaleX':
          sx *= double.tryParse(args.isEmpty ? '1' : args[0]) ?? 1;
        case 'scaleY':
          sy *= double.tryParse(args.isEmpty ? '1' : args[0]) ?? 1;
        case 'skewX':
          skew += angle(0);
      }
    }
    return MotionFrame(
      0,
      dx: dx,
      dy: dy,
      turn: turn,
      sx: sx,
      sy: sy,
      skewX: skew,
    );
  }

  /// `transform-origin`: `552px 290px`, `50% 100%` or words like `center`.
  /// Plain CSS starts SVG parts at 0 0.
  static Offset _origin(
    String? v, {
    required bool fillBox,
    required Rect Function() box,
  }) {
    if (v == null) return Offset.zero;
    final parts = v.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length == 1) parts.add('center');
    final b = fillBox ? box() : Rect.zero;
    double axis(String p, double start, double size, bool horizontal) {
      switch (p) {
        case 'left' || 'top':
          return start;
        case 'right' || 'bottom':
          return start + size;
        case 'center':
          return start + size / 2;
      }
      if (p.endsWith('%')) {
        return start +
            size * (double.tryParse(p.replaceAll('%', '')) ?? 0) / 100;
      }
      return start + (double.tryParse(p.replaceAll('px', '')) ?? 0);
    }

    // "bottom center" names the vertical first.
    var x = parts[0], y = parts[1];
    if (const {'top', 'bottom'}.contains(x) ||
        const {'left', 'right'}.contains(y)) {
      (x, y) = (y, x);
    }
    return Offset(
      axis(x, b.left, b.width, true),
      axis(y, b.top, b.height, false),
    );
  }
}
