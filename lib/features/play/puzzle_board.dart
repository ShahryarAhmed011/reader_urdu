import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/face_anchors.dart';
import '../../core/palette.dart';
import 'puzzle_engine.dart';

enum PuzzleMode { word, sentence, items }

/// Draws a [PuzzleEngine] and turns touches into engine calls.
class PuzzleBoard extends StatefulWidget {
  const PuzzleBoard({
    super.key,
    required this.engine,
    required this.mode,
    this.topInset = 64,
    this.patterns = const [],
    this.itemAsset,
    this.faces,
    this.showAllFaces = false,
    this.demoFirst = false,
    this.partnersOf,
    this.onSlotTap,
    this.captionFor,
    this.hintAfter,
    this.onHint,
    this.onPickUp,
    this.onDrop,
    this.cheer = 0,
    this.hideWord = false,
    this.topper,
    this.toppersOn = false,
  });

  final PuzzleEngine engine;

  /// Bump to make the finished word cheer: its letters hop one after
  /// another, left to right, like a wave. 0: never.
  final int cheer;

  /// The finished word's letters and outlines are hidden: its word art is
  /// drawn in their place.
  final bool hideWord;

  /// Little copies of this picture stand on top of the letters while
  /// [toppersOn], like candles on a cake.
  final String? topper;
  final bool toppersOn;
  final PuzzleMode mode;

  /// Height of the button strip that scattered pieces keep clear of.
  final double topInset;

  /// Pattern tiles drawn over the piece colours. May be empty.
  final List<ui.Image> patterns;

  /// SVG drawn for every piece and outline in [PuzzleMode.items].
  final String? itemAsset;

  /// Face art (part name to asset path) shown on a held letter or digit.
  final Map<String, String>? faces;

  /// Debug gallery: draw the face on every piece, not only the held one.
  final bool showAllFaces;

  /// Show the hand moving a piece home as soon as the pieces have scattered.
  final bool demoFirst;

  /// The outlines (token indexes) lit up while a piece is held: when the s
  /// of "fish" is picked up, its own outline and the h's, since s and h make
  /// one sound. The held piece's own outline is lit the most.
  final Set<int> Function(PuzzlePiece held)? partnersOf;

  /// Called with a token's index when an empty slot is tapped, for example to
  /// play the sound that belongs there.
  final void Function(int tokenIndex)? onSlotTap;

  /// Text shown in a bubble above a held piece, for when the sound is off.
  final String? Function(PuzzlePiece piece)? captionFor;

  /// Show the hand again after this long without a touch. Null: never.
  final Duration? hintAfter;

  /// Called each time the hand appears, for example to speak the
  /// instruction again.
  final VoidCallback? onHint;
  final void Function(PuzzlePiece piece)? onPickUp;
  final void Function(PuzzlePiece piece, bool snapped)? onDrop;

  @override
  State<PuzzleBoard> createState() => _PuzzleBoardState();
}

class _PuzzleBoardState extends State<PuzzleBoard>
    with TickerProviderStateMixin {
  late final AnimationController _wobble;

  /// Slow clock for the held piece's eyes (looking around and blinking).
  late final AnimationController _eyes;

  /// One run of the hint: the hand slides a loose piece's way home, twice.
  late final AnimationController _hint;
  Timer? _hintClock;
  DateTime _lastTouch = DateTime.now();
  bool _demoDone = false;

  /// The hand's path, in board coordinates, while a hint is showing.
  (Offset, Offset)? _hintPath;
  Size? _laidOut;
  double _fontSize = 0;

  PuzzleEngine get engine => widget.engine;

  /// Size of loose pieces relative to their outlines (see
  /// [PuzzleEngine.looseScale]).
  static const _looseScale = 0.72;

  /// How much bigger a piece is drawn while a child holds it.
  static const _heldScale = 1.3;

  @override
  void initState() {
    super.initState();
    _wobble = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _eyes = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    _hint =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 3000),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            setState(() => _hintPath = null);
          }
        });
    _hintClock = Timer.periodic(const Duration(milliseconds: 500), _checkHint);
  }

  /// Starts a hint when the pieces have just scattered (once, if
  /// [PuzzleBoard.demoFirst]) or when nobody has touched the board for
  /// [PuzzleBoard.hintAfter].
  void _checkHint(Timer _) {
    if (!mounted || _hint.isAnimating || _pointers.isNotEmpty) return;
    final phase = engine.phase;
    if (phase != PuzzlePhase.scattered && phase != PuzzlePhase.solving) return;
    final idle = DateTime.now().difference(_lastTouch);
    final demo =
        widget.demoFirst && !_demoDone && phase == PuzzlePhase.scattered;
    final after = widget.hintAfter;
    if (demo && idle > const Duration(milliseconds: 1400)) {
      _demoDone = true;
      _showHint();
    } else if (after != null && idle >= after) {
      _showHint();
    }
  }

  void _showHint() {
    // The first loose piece and the free outline it belongs in.
    for (final p in engine.pieces) {
      if (p.placed || p.held || p.decoy) continue;
      for (final t in engine.tokens) {
        if (t.movable && !t.decoy && t.pieceId == null && t.text == p.text) {
          _lastTouch = DateTime.now();
          setState(() => _hintPath = (p.rect.center, t.slot.center));
          _hint.forward(from: 0);
          widget.onHint?.call();
          return;
        }
      }
    }
  }

  @override
  void didUpdateWidget(PuzzleBoard old) {
    super.didUpdateWidget(old);
    if (old.engine != widget.engine || old.mode != widget.mode) _laidOut = null;
  }

  @override
  void dispose() {
    _wobble.dispose();
    _eyes.dispose();
    _hint.dispose();
    _hintClock?.cancel();
    super.dispose();
  }

  TextStyle _style(double fontSize) => TextStyle(
    fontFamily: appFont,
    fontSize: fontSize,
    height: 1.0,
    // Letters use Bold: the face anchors were measured on it.
    fontVariations: fontWeightAxis(widget.mode == PuzzleMode.word ? 700 : 600),
  );

  /// Where the face sits inside a held piece's box, or null if this piece
  /// gets no face.
  Rect? _faceRect(PuzzlePiece p) {
    final anchor = faceAnchors[p.text];
    if (widget.faces == null ||
        widget.mode != PuzzleMode.word ||
        anchor == null) {
      return null;
    }
    final tp = TextPainter(
      text: TextSpan(text: p.text, style: _style(_fontSize)),
      textDirection: TextDirection.ltr,
    )..layout();
    // The glyph is painted centred in the piece's box.
    final originX = (p.full.width - tp.width) / 2;
    final baseline =
        (p.full.height - tp.height) / 2 +
        tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    tp.dispose();
    return Rect.fromCenter(
      center: Offset(
        originX + anchor.dx * _fontSize,
        baseline + anchor.dy * _fontSize,
      ),
      width: anchor.side * _fontSize,
      height: anchor.side * _fontSize,
    );
  }

  Size _measure(String text, double fontSize) {
    if (text.isEmpty) return Size.zero;
    final tp = TextPainter(
      text: TextSpan(text: text, style: _style(fontSize)),
      textDirection: TextDirection.ltr,
    )..layout();
    final size = tp.size;
    tp.dispose();
    return size;
  }

  void _layout(Size board) {
    if (board == _laidOut || board.isEmpty) return;
    _laidOut = board;
    // Loose pieces are drawn smaller than their outlines, so the outlines can
    // be bigger while every loose piece still has room of its own.
    engine.looseScale = _looseScale;
    if (widget.mode == PuzzleMode.word) {
      engine.layout(board, _layoutWord(board), topInset: widget.topInset);
    } else if (widget.mode == PuzzleMode.items) {
      engine.layout(board, _layoutItems(board), topInset: widget.topInset);
    } else {
      final slots = _layoutSentence(board);
      engine.layout(
        board,
        slots,
        pinnedAnchor: Offset(board.width / 2, board.height * 0.04),
        topInset: widget.topInset,
      );
    }
  }

  /// Whether [count] pieces of [piece] size fit on the board without
  /// touching the outlines in [outline]: in the bands above and below them,
  /// and in the strips either side. Mirrors the engine's scatter margins.
  bool _roomToScatter(Size board, Rect outline, Size piece, int count) {
    final margin = min(board.shortestSide * 0.04, 24.0);
    // The engine keeps 4 apart on every side and searches a 12 grid, so
    // count each piece as 20 larger than it is.
    const pad = 8.0, gap = 20.0;
    final area = outline.inflate(margin);
    int fit(double w, double h) => w < piece.width || h < piece.height
        ? 0
        : ((w + gap) / (piece.width + gap)).floor() *
              ((h + gap) / (piece.height + gap)).floor();
    final top = fit(board.width - 2 * pad, area.top - widget.topInset);
    final bottom = fit(board.width - 2 * pad, board.height - pad - area.bottom);
    final sides =
        fit(area.left - pad, area.height) +
        fit(board.width - pad - area.right, area.height);
    return top + bottom + sides >= count;
  }

  /// The word as large as the screen allows, while leaving room around it for
  /// every loose letter.
  List<Rect> _layoutWord(Size board) {
    final tokens = engine.tokens;
    List<Size> sizesAt(double f) {
      final sizes = [
        for (final t in tokens)
          () {
            final s = _measure(t.text, f);
            return Size(max(s.width, f * 0.45), s.height);
          }(),
      ];
      return sizes;
    }

    double totalWidth(List<Size> sizes, double f) =>
        sizes.fold(0.0, (a, s) => a + s.width) + f * 0.05 * (sizes.length - 1);

    const probe = 100.0;
    final probeSizes = sizesAt(probe);
    var scale = min(
      board.width * 0.86 / totalWidth(probeSizes, probe),
      board.height * 0.46 / probeSizes.first.height,
    );
    late List<Size> sizes;
    late Rect outline;
    while (true) {
      _fontSize = probe * scale;
      sizes = sizesAt(_fontSize);
      final width = totalWidth(sizes, _fontSize);
      final height = sizes.first.height;
      final widest = sizes.map((s) => s.width).reduce(max);
      final piece = Size(widest, height);
      // Always centred; shrink until the loose letters have room around it.
      outline = Rect.fromLTWH(
        (board.width - width) / 2,
        (board.height - height) / 2 + board.height * 0.03,
        width,
        height,
      );
      if (scale * probe < 24 ||
          _roomToScatter(board, outline, piece * _looseScale, tokens.length)) {
        break;
      }
      scale *= 0.94;
    }
    var x = outline.left;
    final slots = <Rect>[];
    for (final s in sizes) {
      slots.add(Offset(x, outline.top) & s);
      x += s.width + _fontSize * 0.05;
    }
    return slots;
  }

  /// Square slots in one row (up to five) or two rows, as large as the screen
  /// allows while leaving room around them for every loose object.
  List<Rect> _layoutItems(Size board) {
    final n = engine.tokens.length;
    final rows = n <= 5 ? 1 : 2;
    final cols = (n / rows).ceil();
    final gap = board.shortestSide * 0.03;
    var side = min(
      (board.width * 0.8 - gap * (cols - 1)) / cols,
      board.height * (rows == 1 ? 0.4 : 0.26),
    );
    while (true) {
      final block = Rect.fromLTWH(
        (board.width - (cols * side + (cols - 1) * gap)) / 2,
        (board.height - (rows * side + (rows - 1) * gap)) / 2 +
            board.height * 0.03,
        cols * side + (cols - 1) * gap,
        rows * side + (rows - 1) * gap,
      );
      if (side < 24 ||
          _roomToScatter(board, block, Size(side, side) * _looseScale, n)) {
        break;
      }
      side *= 0.94;
    }
    var y =
        (board.height - (rows * side + (rows - 1) * gap)) / 2 +
        board.height * 0.03;
    final slots = <Rect>[];
    for (var r = 0; r < rows; r++) {
      final inRow = r == 0 ? cols : n - cols;
      var x = (board.width - (inRow * side + (inRow - 1) * gap)) / 2;
      for (var c = 0; c < inRow; c++) {
        slots.add(Rect.fromLTWH(x, y, side, side));
        x += side + gap;
      }
      y += side + gap;
    }
    return slots;
  }

  List<Rect> _layoutSentence(Size board) {
    final tokens = engine.tokens;
    var f = board.height * 0.17;
    while (true) {
      final space = f * 0.3;
      final maxWidth = board.width * 0.92;
      final words = [for (final t in tokens) _measure(t.text, f)];
      final suffixes = [for (final t in tokens) _measure(t.suffix, f).width];

      // Greedy line breaking. Punctuation stays attached to its word. Spare
      // words are not part of the sentence.
      final lines = <List<int>>[[]];
      final lineWidths = <double>[0];
      for (var i = 0; i < tokens.length; i++) {
        if (tokens[i].decoy) continue;
        final w = words[i].width + suffixes[i];
        final extra = lines.last.isEmpty ? w : space + w;
        if (lines.last.isNotEmpty && lineWidths.last + extra > maxWidth) {
          lines.add([i]);
          lineWidths.add(w);
        } else {
          lines.last.add(i);
          lineWidths.last += extra;
        }
      }
      final fits = lines.length <= 2 && lineWidths.every((w) => w <= maxWidth);
      if (!fits && f > 14) {
        f *= 0.92;
        continue;
      }
      // The loose words (blanks and the spare word, plus room for the word
      // waiting at the top) must all fit around the sentence without
      // landing on each other.
      if (f > 14) {
        final lineH = words.first.height * 1.2;
        final blockH = lineH * lines.length;
        final blockW = lineWidths.reduce(max);
        final block = Rect.fromLTWH(
          (board.width - blockW) / 2,
          board.height * 0.54 - blockH / 2,
          blockW,
          blockH,
        );
        var widest = Size.zero;
        var loose = 0;
        for (var i = 0; i < tokens.length; i++) {
          if (!tokens[i].movable) continue;
          loose++;
          if (words[i].width > widest.width) widest = words[i];
        }
        if (!_roomToScatter(board, block, widest * _looseScale, loose)) {
          f *= 0.92;
          continue;
        }
      }

      _fontSize = f;
      final lineHeight = words.first.height * 1.2;
      final blockHeight = lineHeight * lines.length;
      var y = board.height * 0.54 - blockHeight / 2;
      // Spare words get a size but no place on the board.
      final slots = [
        for (var i = 0; i < tokens.length; i++)
          tokens[i].decoy ? const Offset(-9999, -9999) & words[i] : Rect.zero,
      ];
      for (var l = 0; l < lines.length; l++) {
        var x = (board.width - lineWidths[l]) / 2;
        for (final i in lines[l]) {
          slots[i] = Offset(x, y) & words[i];
          x += words[i].width + suffixes[i] + space;
        }
        y += lineHeight;
      }
      return slots;
    }
  }

  /// Piece id to the pointer that is holding it.
  final Map<int, int> _pointers = {};

  void _down(PuzzlePiece p, int pointer) {
    _lastTouch = DateTime.now();
    if (_hint.isAnimating) {
      _hint.stop();
      setState(() => _hintPath = null);
    }
    if (!engine.startDrag(p.id)) return;
    _pointers[p.id] = pointer;
    _nextStyle(p);
    _wobble.repeat();
    _eyes.repeat();
    widget.onPickUp?.call(p);
  }

  void _up(PuzzlePiece p, int pointer) {
    _lastTouch = DateTime.now();
    if (_pointers[p.id] != pointer) return;
    _pointers.remove(p.id);
    _heldStyle.remove(p.id);
    final snapped = engine.endDrag(p.id);
    if (_pointers.isEmpty) {
      _wobble.stop();
      _eyes.stop();
    }
    widget.onDrop?.call(p, snapped);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _layout(constraints.biggest);
        return ListenableBuilder(
          listenable: engine,
          builder: (context, _) {
            final style = _style(_fontSize);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                ..._fixedLayer(style),
                for (final id in engine.zOrder)
                  _pieceWidget(engine.piece(id), style),
                if (widget.topper != null) ..._toppers(style),
                if (_hintPath != null) _hintHand(_hintPath!),
                ..._captions(),
              ],
            );
          },
        );
      },
    );
  }

  /// A pointing hand that presses on a piece, slides it home and lifts off,
  /// twice. It never blocks touches.
  Widget _hintHand((Offset, Offset) path) {
    final (from, to) = path;
    final size = max(56.0, min(96.0, _fontSize * 0.7));
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _hint,
          builder: (context, _) {
            // Two passes: appear, slide, lift.
            final pass = (_hint.value * 2) % 1;
            final slide = Curves.easeInOut.transform(
              ((pass - 0.2) / 0.55).clamp(0.0, 1.0),
            );
            final fade = pass < 0.12
                ? pass / 0.12
                : pass > 0.85
                ? (1 - pass) / 0.15
                : 1.0;
            final at = Offset.lerp(from, to, slide)!;
            final press = pass > 0.12 && pass < 0.85 ? 0.9 : 1.0;
            return Stack(
              children: [
                // The trail shows where the piece belongs.
                Positioned(
                  left: to.dx - size * 0.45,
                  top: to.dy - size * 0.45,
                  width: size * 0.9,
                  height: size * 0.9,
                  child: Opacity(
                    opacity: 0.5 * fade,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0x55F7C531),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  // The fingertip, not the icon's corner, sits on the point.
                  left: at.dx - size * 0.38,
                  top: at.dy - size * 0.12,
                  child: Opacity(
                    opacity: fade.clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: press,
                      child: Icon(
                        Icons.touch_app_rounded,
                        key: const Key('hint_hand'),
                        size: size,
                        color: Colors.white,
                        shadows: const [
                          Shadow(color: Color(0x991D2433), blurRadius: 8),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Bubbles above held pieces, saying what the voice would say.
  List<Widget> _captions() {
    final captionFor = widget.captionFor;
    if (captionFor == null) return const [];
    return [
      for (final p in engine.pieces)
        if (p.held)
          if (captionFor(p) case final text? when text.isNotEmpty)
            Positioned(
              left: p.rect.center.dx - 80,
              width: 160,
              top: p.rect.top - _fontSize * 0.55 - 30,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    key: const Key('caption'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: tealColor, width: 3),
                    ),
                    child: Text(
                      text,
                      style: TextStyle(
                        fontFamily: appFont,
                        fontSize: 24,
                        fontVariations: fontWeightAxis(700),
                        color: tealColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
    ];
  }

  List<Widget> _fixedLayer(TextStyle style) {
    final widgets = <Widget>[];
    if (widget.mode == PuzzleMode.items) {
      // Outlines: the item as a pale silhouette.
      return [
        for (final t in engine.tokens)
          Positioned.fromRect(
            rect: t.slot,
            child: SvgPicture.asset(
              widget.itemAsset!,
              colorFilter: ColorFilter.mode(
                outlineColor.withValues(alpha: 0.5),
                BlendMode.srcIn,
              ),
            ),
          ),
      ];
    }
    final partners = {
      for (final p in engine.pieces)
        if (p.held) ...?widget.partnersOf?.call(p),
    };
    // Where each held piece itself goes.
    final homes = {
      for (final p in engine.pieces)
        if (p.held) p.home,
    };
    for (var i = 0; i < engine.tokens.length; i++) {
      final t = engine.tokens[i];
      if (t.decoy) continue;
      // While the finished word cheers, its letters leave their outlines:
      // the empty outlines must not show under them.
      if ((widget.cheer > 0 || widget.hideWord) && t.pieceId != null) {
        continue;
      }
      // An empty slot shows the outline of exactly what goes there. The
      // letters of the held piece's sound are lit up: its own outline
      // strongly, its partner's softly.
      final partner = partners.contains(i) && t.pieceId == null;
      final own = partner && homes.contains(i);
      Widget outline = t.movable
          ? Glyph(
              t.text,
              style,
              color: own
                  ? tealColor.withValues(alpha: 0.3)
                  : partner
                  ? tealColor.withValues(alpha: 0.1)
                  : null,
              strokeColor: partner ? tealColor : outlineColor,
              strokeWidth:
                  _fontSize *
                  (own
                      ? 0.07
                      : partner
                      ? 0.05
                      : 0.045),
            )
          : Glyph(t.text, style, color: inkColor);
      if (t.movable && widget.onSlotTap != null) {
        final index = i;
        outline = GestureDetector(
          key: Key('slot_$index'),
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (engine.tokens[index].pieceId == null) {
              widget.onSlotTap!(index);
            }
          },
          child: outline,
        );
      }
      widgets.add(Positioned.fromRect(rect: t.slot, child: outline));
      if (t.suffix.isNotEmpty) {
        final size = _measure(t.suffix, _fontSize);
        widgets.add(
          Positioned.fromRect(
            rect: t.slot.topRight & size,
            child: Glyph(t.suffix, style, color: inkColor),
          ),
        );
      }
    }
    return widgets;
  }

  /// How many movements a held piece can have (see [heldMotion]).
  static const _motions = 12;

  /// The three movements of a letter (or word): its own, set by its text,
  /// so neighbours usually differ, and two more spread across the rest.
  List<int> _variantsOf(PuzzlePiece p) {
    final units = p.text.toLowerCase().codeUnits;
    final h = units.fold<int>(0, (a, c) => a * 31 + c) % _motions;
    return [h, (h + 4) % _motions, (h + 8) % _motions];
  }

  /// How many times each letter has been picked up, so its three movements
  /// take turns: first one, then the next, then the third, then round again.
  /// Kept for the whole time the app is open.
  static final Map<String, int> _pickUps = {};

  /// The movement chosen for each piece being held, kept until it is
  /// dropped so it does not change mid-hold.
  final Map<int, int> _heldStyle = {};

  /// Which movement a piece uses now. Counting things (items) keep one each.
  int _styleOf(PuzzlePiece p) {
    if (widget.mode == PuzzleMode.items) return p.id % 8;
    return _heldStyle[p.id] ?? _variantsOf(p).first;
  }

  /// Picks the next of [p]'s three movements for this pick-up.
  void _nextStyle(PuzzlePiece p) {
    if (widget.mode == PuzzleMode.items) return;
    final key = p.text.toLowerCase();
    final turn = _pickUps[key] ?? 0;
    _pickUps[key] = turn + 1;
    _heldStyle[p.id] = _variantsOf(p)[turn % 3];
  }

  /// [child] hopping with letter [p] in the finished word's cheer (the
  /// letter itself, or the little picture on it), or as it is otherwise.
  Widget _withHop(PuzzlePiece p, Widget child) => _Hop(
    // Always there, so what it holds keeps its state; it hops each time
    // [PuzzleBoard.cheer] goes up.
    cheer: widget.cheer,
    delay: Duration(milliseconds: 90 * p.home),
    height: p.full.height,
    child: child,
  );

  /// Letters that reach above the small letters' height.
  static const _tall = 'bdfhklt';

  /// The little pictures on top of the letters (on every letter of a short
  /// word, every other one of a long word), each popping up in turn.
  List<Widget> _toppers(TextStyle style) {
    final pieces = [...engine.pieces]..sort((a, b) => a.home.compareTo(b.home));
    if (pieces.isEmpty || _fontSize <= 0) return const [];
    final tp = TextPainter(
      text: TextSpan(text: 'x', style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final baseline = tp.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    final textTop = (pieces.first.full.height - tp.height) / 2;
    tp.dispose();
    final every = pieces.length <= 5 ? 1 : 2;
    // Word pictures are 8:5, so the box is too: the picture fills it and
    // stands right on the letter.
    final width = _fontSize * 0.52;
    final height = width * 5 / 8;
    return [
      for (var i = 0; i < pieces.length; i += every)
        () {
          final p = pieces[i];
          final ch = p.text;
          final tall = _tall.contains(ch) || ch.toUpperCase() == ch;
          final letterTop =
              p.rect.top +
              textTop +
              baseline -
              _fontSize * (tall ? 0.7 : (ch == 'i' || ch == 'j' ? 0.66 : 0.49));
          return Positioned(
            key: ValueKey('topper_${p.id}'),
            left: p.rect.center.dx - width / 2,
            top: letterTop - height * 0.92,
            width: width,
            height: height,
            child: IgnorePointer(
              child: _withHop(
                p,
                _Topper(
                  // The first one, for tests and the demo tour to wait for.
                  key: i == 0 ? const Key('reward_picture') : null,
                  asset: widget.topper!,
                  visible: widget.toppersOn,
                  delay: Duration(milliseconds: 70 * (i ~/ every)),
                  phase: i * 1.3,
                ),
              ),
            ),
          );
        }(),
    ];
  }

  Widget _pieceWidget(PuzzlePiece p, TextStyle style) {
    final color = pieceColor(p.id);
    Widget glyph = widget.mode == PuzzleMode.items
        ? SvgPicture.asset(widget.itemAsset!)
        : Glyph(
            p.text,
            style,
            color: color,
            strokeColor: darken(color),
            strokeWidth:
                _fontSize * (widget.mode == PuzzleMode.word ? 0.07 : 0.05),
            pattern: widget.patterns.isEmpty
                ? null
                : widget.patterns[p.id % widget.patterns.length],
            patternTile:
                _fontSize * (widget.mode == PuzzleMode.word ? 0.42 : 0.6),
          );
    final faceRect = p.held || widget.showAllFaces ? _faceRect(p) : null;
    if (faceRect != null) {
      glyph = Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          glyph,
          Positioned.fromRect(
            rect: faceRect,
            child: _Face(parts: widget.faces!, talk: _wobble, eyes: _eyes),
          ),
        ],
      );
    }
    // Always drawn at outline size, then scaled: smaller while loose, bigger
    // while held.
    final loose = p.full.width > 0 ? p.size.width / p.full.width : 1.0;
    final glowing = engine.glowing.contains(p.id);
    glyph = AnimatedScale(
      scale: p.held
          ? _heldScale
          : glowing
          ? 1.25
          : loose,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutBack,
      child: OverflowBox(
        minWidth: p.full.width,
        maxWidth: p.full.width,
        minHeight: p.full.height,
        maxHeight: p.full.height,
        child: glyph,
      ),
    );
    final motion = _styleOf(p);
    if (p.held) {
      // Held pieces come alive, each letter in its own way, until dropped.
      glyph = AnimatedBuilder(
        animation: _wobble,
        builder: (context, child) =>
            heldMotion(motion, _wobble.value, p.full, child!),
        child: glyph,
      );
    } else {
      glyph = Transform.rotate(angle: p.tilt, child: glyph);
    }
    if (p.placed) glyph = _withHop(p, glyph);
    if (widget.hideWord && p.placed) {
      glyph = AnimatedOpacity(
        opacity: 0,
        duration: const Duration(milliseconds: 120),
        child: glyph,
      );
    }
    // The spare word fades away once the sentence is complete.
    if (p.decoy) {
      glyph = AnimatedOpacity(
        opacity: engine.isSolved ? 0 : 1,
        duration: const Duration(milliseconds: 400),
        child: glyph,
      );
    }
    return AnimatedPositioned(
      key: ValueKey(p.id),
      // Knocked-away pieces fly out slowly enough to follow; a dropped piece
      // snaps into place quickly.
      duration: p.held
          ? Duration.zero
          : p.touched
          ? const Duration(milliseconds: 380)
          : const Duration(milliseconds: 800),
      curve: Curves.easeOutBack,
      left: p.pos.dx,
      top: p.pos.dy,
      width: p.size.width,
      height: p.size.height,
      // Raw pointer events: a gesture recogniser would wait for touch slop
      // and leave the piece trailing behind the finger.
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => _down(p, e.pointer),
        onPointerMove: (e) {
          if (_pointers[p.id] == e.pointer) engine.dragBy(p.id, e.delta);
        },
        onPointerUp: (e) => _up(p, e.pointer),
        onPointerCancel: (e) => _up(p, e.pointer),
        child: glyph,
      ),
    );
  }
}

/// The face on a held piece: the mouth opens and closes with each repeat of
/// the sound, while the eyes look around and blink.
class _Face extends StatelessWidget {
  const _Face({required this.parts, required this.talk, required this.eyes});

  final Map<String, String> parts;
  final Animation<double> talk;
  final Animation<double> eyes;

  static String _mouthAt(double t) => t < 0.2
      ? 'mouth_small'
      : t < 0.6
      ? 'mouth_big'
      : t < 0.8
      ? 'mouth_small'
      : 'mouth_closed';

  static String _eyesAt(double t) => t < 0.36
      ? 'eyes_open'
      : t < 0.5
      ? 'eyes_left'
      : t < 0.64
      ? 'eyes_right'
      : t < 0.88
      ? 'eyes_open'
      : t < 0.91
      ? 'eyes_half'
      : t < 0.96
      ? 'eyes_closed'
      : 'eyes_half';

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([talk, eyes]),
    builder: (context, _) {
      final shown = {_mouthAt(talk.value), _eyesAt(eyes.value)};
      // Every part stays in the tree so switching never waits on a load.
      return Stack(
        fit: StackFit.expand,
        children: [
          for (final part in parts.entries)
            Opacity(
              opacity: shown.contains(part.key) ? 1 : 0,
              child: SvgPicture.asset(part.value),
            ),
        ],
      );
    },
  );
}

/// Paints text centred in its box: an optional outline, a colour fill, and an
/// optional pattern tiled over the fill.
class Glyph extends StatelessWidget {
  const Glyph(
    this.text,
    this.style, {
    super.key,
    this.color,
    this.strokeColor,
    this.strokeWidth = 0,
    this.pattern,
    this.patternTile = 0,
  });

  final String text;
  final TextStyle style;
  final Color? color;
  final Color? strokeColor;
  final double strokeWidth;
  final ui.Image? pattern;
  final double patternTile;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _GlyphPainter(
      text,
      style,
      color,
      strokeColor,
      strokeWidth,
      pattern,
      patternTile,
    ),
    size: Size.infinite,
  );
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(
    this.text,
    this.style,
    this.color,
    this.strokeColor,
    this.strokeWidth,
    this.pattern,
    this.patternTile,
  );

  final String text;
  final TextStyle style;
  final Color? color;
  final Color? strokeColor;
  final double strokeWidth;
  final ui.Image? pattern;
  final double patternTile;

  @override
  void paint(Canvas canvas, Size size) {
    void draw(TextStyle s) {
      final tp = TextPainter(
        text: TextSpan(text: text, style: s),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset((size.width - tp.width) / 2, (size.height - tp.height) / 2),
      );
      tp.dispose();
    }

    if (strokeColor != null) {
      draw(
        style.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth
            ..strokeJoin = StrokeJoin.round
            ..color = strokeColor!,
        ),
      );
    }
    if (color != null) draw(style.copyWith(color: color));
    if (pattern != null && patternTile > 0) {
      final k = patternTile / pattern!.width;
      final matrix = Float64List.fromList([
        k,
        0,
        0,
        0,
        0,
        k,
        0,
        0,
        0,
        0,
        1,
        0,
        0,
        0,
        0,
        1,
      ]);
      draw(
        style.copyWith(
          foreground: Paint()
            ..shader = ui.ImageShader(
              pattern!,
              TileMode.repeated,
              TileMode.repeated,
              matrix,
            ),
        ),
      );
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.text != text ||
      old.style != style ||
      old.color != color ||
      old.strokeColor != strokeColor ||
      old.pattern != pattern ||
      old.patternTile != patternTile ||
      old.strokeWidth != strokeWidth;
}

/// A little picture standing on top of a letter: it pops up, sways like a
/// candle flame and bobs, and pops away again when no longer [visible].
class _Topper extends StatefulWidget {
  const _Topper({
    super.key,
    required this.asset,
    required this.visible,
    required this.delay,
    required this.phase,
  });

  final String asset;
  final bool visible;
  final Duration delay;
  final double phase;

  @override
  State<_Topper> createState() => _TopperState();
}

class _TopperState extends State<_Topper> with SingleTickerProviderStateMixin {
  late final AnimationController _sway = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();
  bool _shown = false;
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    _follow();
  }

  @override
  void didUpdateWidget(_Topper old) {
    super.didUpdateWidget(old);
    if (old.visible != widget.visible) _follow();
  }

  void _follow() {
    _wait?.cancel();
    if (!widget.visible) {
      if (_shown) setState(() => _shown = false);
      return;
    }
    _wait = Timer(widget.delay, () {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  void dispose() {
    _wait?.cancel();
    _sway.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: _shown ? 1 : 0,
    alignment: Alignment.bottomCenter,
    duration: Duration(milliseconds: _shown ? 600 : 220),
    curve: _shown ? Curves.elasticOut : Curves.easeIn,
    child: AnimatedBuilder(
      animation: _sway,
      builder: (context, child) {
        final a = _sway.value * 2 * pi + widget.phase;
        return Transform.translate(
          offset: Offset(0, -sin(a * 2).abs() * 3),
          child: Transform.rotate(
            alignment: Alignment.bottomCenter,
            angle: sin(a) * 0.1,
            child: child,
          ),
        );
      },
      child: SvgPicture.asset(widget.asset),
    ),
  );
}

/// One hop of a letter in the finished word's cheer, each time [cheer] goes
/// up: after [delay] it jumps up, stretching, and lands with a little
/// squash.
class _Hop extends StatefulWidget {
  const _Hop({
    required this.cheer,
    required this.delay,
    required this.height,
    required this.child,
  });

  final int cheer;
  final Duration delay;
  final double height;
  final Widget child;

  @override
  State<_Hop> createState() => _HopState();
}

class _HopState extends State<_Hop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    if (widget.cheer > 0) _start();
  }

  @override
  void didUpdateWidget(_Hop old) {
    super.didUpdateWidget(old);
    if (widget.cheer > old.cheer) _start();
  }

  void _start() {
    _wait?.cancel();
    _wait = Timer(widget.delay, () {
      if (mounted) _c.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _wait?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) {
      final t = _c.isAnimating ? _c.value : 0.0;
      // Up and down in the first 80%, then a squash as it lands.
      final air = (t / 0.8).clamp(0.0, 1.0);
      final up = sin(air * pi);
      final land = t > 0.8 ? sin((t - 0.8) / 0.2 * pi) : 0.0;
      return Transform.translate(
        offset: Offset(0, -up * widget.height * 0.28),
        child: Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.diagonal3Values(
            1 - up * 0.05 + land * 0.12,
            1 + up * 0.08 - land * 0.14,
            1,
          ),
          child: child,
        ),
      );
    },
    child: widget.child,
  );
}

/// One loop of a held piece's movement [style] (0 to 11), [t] from 0 to
/// 1. A held letter comes alive in one of these; each letter has three
/// that take turns (see `_PuzzleBoardState._variantsOf`).
@visibleForTesting
Widget heldMotion(int style, double t, Size size, Widget child) {
  final a = t * 2 * pi;
  switch (style) {
    case 0: // Wobble: rock and squash.
      return Transform.rotate(
        angle: sin(a) * 0.14,
        child: Transform.scale(
          scaleX: 1 + sin(a * 2) * 0.09,
          scaleY: 1 - sin(a * 2) * 0.09,
          child: child,
        ),
      );
    case 1: // Bounce: hops up, squashes on landing.
      final up = sin(a).abs();
      return Transform.translate(
        offset: Offset(0, -up * size.height * 0.14),
        child: Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.diagonal3Values(
            1 + (1 - up) * 0.1,
            1 - (1 - up) * 0.1 + up * 0.05,
            1,
          ),
          child: child,
        ),
      );
    case 2: // Jelly: stretches wide, then tall.
      return Transform.scale(
        scaleX: 1 + sin(a) * 0.15,
        scaleY: 1 - sin(a) * 0.13,
        child: child,
      );
    case 3: // Swing: a pendulum from the top.
      return Transform.rotate(
        alignment: Alignment.topCenter,
        angle: sin(a) * 0.26,
        child: child,
      );
    case 4: // Shake: quick side to side.
      return Transform.translate(
        offset: Offset(sin(a * 2) * size.width * 0.07, 0),
        child: Transform.rotate(angle: sin(a * 2) * 0.05, child: child),
      );
    case 5: // Heartbeat: two quick pulses.
      final beat = pow(sin(a).abs(), 3).toDouble();
      return Transform.scale(scale: 1 + beat * 0.16, child: child);
    case 6: // Turn: swivels left and right in 3D.
      return Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.002)
          ..rotateY(sin(a) * 0.7),
        child: child,
      );
    case 7: // Tip-toe: tips side to side with a little hop each way.
      return Transform.translate(
        offset: Offset(0, -sin(a * 2).abs() * size.height * 0.07),
        child: Transform.rotate(
          alignment: Alignment.bottomCenter,
          angle: sin(a) * 0.18,
          child: child,
        ),
      );
    case 8: // Nod: tips forward and back in 3D, like nodding hello.
      return Transform(
        alignment: Alignment.bottomCenter,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.002)
          ..rotateX(sin(a) * 0.55),
        child: child,
      );
    case 9: // Stretch: reaches up tall and thin, then settles.
      final up = sin(a).abs();
      return Transform(
        alignment: Alignment.bottomCenter,
        transform: Matrix4.diagonal3Values(1 - up * 0.1, 1 + up * 0.22, 1),
        child: child,
      );
    case 10: // Dance: steps side to side, leaning into each step.
      return Transform.translate(
        offset: Offset(
          sin(a) * size.width * 0.09,
          -cos(a * 2).abs() * size.height * 0.05,
        ),
        child: Transform.rotate(angle: -sin(a) * 0.16, child: child),
      );
    default: // Pop: shrinks a little, then pops up bigger. Never turns
      // round: a b turned over would read as q.
      return Transform.scale(scale: 1 + sin(a) * 0.16, child: child);
  }
}
