import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';

/// The rules of a drag-to-outline puzzle. No widgets here: the board measures
/// text and hands slot rectangles to [PuzzleEngine.layout], then draws
/// whatever the engine says.
enum PuzzlePhase { intro, scattered, solving, solved }

class PuzzleToken {
  PuzzleToken(
    this.text, {
    this.suffix = '',
    this.movable = true,
    this.decoy = false,
  });

  final String text;

  /// A spare piece's home: never drawn and never accepts a piece, so the
  /// piece made from it fits nowhere. Used for a wrong choice in sentences.
  final bool decoy;

  /// Trailing punctuation. Drawn after the token, never moves.
  final String suffix;
  final bool movable;

  Rect slot = Rect.zero;

  /// Id of the piece sitting in this slot, if any.
  int? pieceId;
}

class PuzzlePiece {
  PuzzlePiece({
    required this.id,
    required this.text,
    required this.home,
    this.pinned = false,
  });

  final int id;
  final String text;

  /// Index of the token whose outline this piece belongs in: at first the
  /// one it was created from. Twin letters (the two l's of "ball") can swap
  /// when one fills the other's outline; see [PuzzleEngine.claim].
  int home;

  /// A pinned piece waits at the top centre instead of being scattered.
  final bool pinned;

  Offset pos = Offset.zero;

  /// Current size: [full] in its outline or while held, smaller while loose.
  Size size = Size.zero;

  /// The size of its outline.
  Size full = Size.zero;
  double tilt = 0;
  bool held = false;
  bool touched = false;

  /// Index of the token slot this piece is placed in.
  int? slot;

  bool get placed => slot != null;
  Rect get rect => pos & size;

  /// A spare piece that belongs nowhere (see [PuzzleToken.decoy]).
  bool decoy = false;
}

final _trailingPunctuation = RegExp(r'^(.*?)([.,!?;:]*)$');

/// Splits a sentence into tokens. Words listed in [blanks] become movable.
/// Blanks match without regard to case, so "look" matches a leading "Look".
List<PuzzleToken> tokenizeSentence(String text, List<String> blanks) {
  final wanted = {for (final b in blanks) b.toLowerCase()};
  final tokens = <PuzzleToken>[];
  for (final chunk in text.trim().split(RegExp(r'\s+'))) {
    final m = _trailingPunctuation.firstMatch(chunk)!;
    final word = m.group(1)!;
    tokens.add(
      PuzzleToken(
        word,
        suffix: m.group(2)!,
        movable: wanted.contains(word.toLowerCase()),
      ),
    );
  }
  return tokens;
}

class PuzzleEngine extends ChangeNotifier {
  PuzzleEngine({
    required this.tokens,
    String? pinnedText,
    this.snapFactor = defaultSnapFactor,
    Random? random,
  }) : _random = random ?? Random() {
    var id = 0;
    for (var i = 0; i < tokens.length; i++) {
      final t = tokens[i];
      if (!t.movable) continue;
      pieces.add(
        PuzzlePiece(
          id: id++,
          text: t.text,
          home: i,
          pinned: t.text.toLowerCase() == pinnedText?.toLowerCase(),
        ),
      );
    }
    for (final p in pieces) {
      p.decoy = tokens[p.home].decoy;
    }
    zOrder.addAll(pieces.map((p) => p.id));
  }

  /// One movable token per letter.
  factory PuzzleEngine.word(
    String word, {
    double snapFactor = defaultSnapFactor,
    Random? random,
  }) => PuzzleEngine(
    tokens: [for (final ch in word.split('')) PuzzleToken(ch)],
    snapFactor: snapFactor,
    random: random,
  );

  /// [count] identical pieces for counting. Any piece fits any outline.
  factory PuzzleEngine.items(
    int count, {
    double snapFactor = defaultSnapFactor,
    Random? random,
  }) => PuzzleEngine(
    tokens: [for (var i = 0; i < count; i++) PuzzleToken('item')],
    snapFactor: snapFactor,
    random: random,
  );

  /// Only [blanks] move. [pinned] is the word that waits at the top centre.
  /// [decoys] are extra words that fit no gap, so the child has to choose.
  factory PuzzleEngine.sentence(
    String text,
    List<String> blanks, {
    String? pinned,
    List<String> decoys = const [],
    double snapFactor = defaultSnapFactor,
    Random? random,
  }) => PuzzleEngine(
    tokens: [
      ...tokenizeSentence(text, blanks),
      for (final d in decoys) PuzzleToken(d, decoy: true),
    ],
    pinnedText: pinned,
    snapFactor: snapFactor,
    random: random,
  );

  static const maxTilt = 0.35; // about 20 degrees
  static const defaultSnapFactor = 0.6;

  /// How close a dropped piece must be to snap in, as a multiple of the
  /// outline's shorter side. Larger is easier.
  final double snapFactor;
  static const minSnapDistance = 28.0;

  final List<PuzzleToken> tokens;
  final List<PuzzlePiece> pieces = [];

  /// Piece ids from back to front.
  final List<int> zOrder = [];
  final Random _random;

  PuzzlePhase phase = PuzzlePhase.intro;

  /// The placed pieces being sounded out, drawn larger: one letter, or the
  /// letters that make one sound together (the s and h of "fish").
  Set<int> glowing = const {};

  void glow(Iterable<int>? pieceIds) {
    glowing = {...?pieceIds};
    notifyListeners();
  }

  /// [piece] has just been picked up. Of twin letters (two pieces with the
  /// same text, like the a's of "animal"), it belongs in the first free
  /// outline with its text, in reading order, so it says that outline's
  /// sound; the twin whose home that was takes [piece]'s. If it then lands in
  /// another outline, [claim] still makes that its home.
  void rehome(PuzzlePiece piece) {
    if (piece.placed || piece.decoy) return;
    for (var i = 0; i < tokens.length; i++) {
      final t = tokens[i];
      if (!t.movable || t.decoy || t.pieceId != null || t.text != piece.text) {
        continue;
      }
      if (i == piece.home) return;
      for (final twin in pieces) {
        if (twin.id != piece.id && twin.home == i) {
          // The twin is in another hand: leave both as they are.
          if (twin.held) return;
          twin.home = piece.home;
          break;
        }
      }
      piece.home = i;
      notifyListeners();
      return;
    }
  }

  /// [piece] has just filled the outline at [slot]. If that outline was
  /// another piece's home (a twin with the same text), the twin now belongs
  /// where [piece] came from, so every piece's home stays the outline it
  /// will fill: a held twin then says the sound of the outline still free.
  void claim(PuzzlePiece piece, int slot) {
    if (piece.home == slot) return;
    for (final twin in pieces) {
      if (twin.id != piece.id && twin.home == slot) {
        twin.home = piece.home;
        break;
      }
    }
    piece.home = slot;
  }

  /// Size of loose pieces relative to their outlines. Below 1, loose pieces
  /// take less room, so the word itself can be drawn bigger. A piece grows to
  /// full size when picked up.
  double looseScale = 1;
  Size board = Size.zero;
  double topInset = 0;
  Offset? _pinnedAnchor;

  PuzzlePiece piece(int id) => pieces[id];

  bool get isSolved => phase == PuzzlePhase.solved;

  /// The area covered by all slots.
  Rect get outlineArea => tokens
      .where((t) => !t.decoy)
      .map((t) => t.slot)
      .reduce((a, b) => a.expandToInclude(b));

  /// Called by the board whenever its size changes. [pinnedAnchor] is the
  /// top-centre point where the pinned piece waits.
  void layout(
    Size newBoard,
    List<Rect> slots, {
    Offset? pinnedAnchor,
    double topInset = 0,
  }) {
    assert(slots.length == tokens.length);
    final old = board;
    board = newBoard;
    this.topInset = topInset;
    _pinnedAnchor = pinnedAnchor;
    for (var i = 0; i < tokens.length; i++) {
      tokens[i].slot = slots[i];
    }
    for (final p in pieces) {
      p.full = tokens[p.home].slot.size;
      final loose =
          !p.placed && !p.held && !p.pinned && phase != PuzzlePhase.intro;
      p.size = loose ? p.full * looseScale : p.full;
      if (p.placed) {
        p.pos = tokens[p.slot!].slot.topLeft;
      } else if (phase == PuzzlePhase.intro) {
        p.pos = tokens[p.home].slot.topLeft;
      } else if (p.pinned && !p.touched) {
        p.pos = _pinnedPos(p);
      } else {
        if (!old.isEmpty) {
          p.pos = Offset(
            p.pos.dx * board.width / old.width,
            p.pos.dy * board.height / old.height,
          );
        }
        p.pos = _clamp(p.pos, p.size);
      }
    }
  }

  /// Knocks every piece out of its slot to a random free spot.
  void scatter() {
    if (phase != PuzzlePhase.intro) return;
    phase = PuzzlePhase.scattered;
    final margin = min(board.shortestSide * 0.04, 24.0);
    final avoid = outlineArea.inflate(margin);
    final pinnedTaken = <Rect>[];
    for (final p in pieces.where((p) => p.pinned)) {
      p.pos = _pinnedPos(p);
      p.tilt = 0;
      pinnedTaken.add(p.rect.inflate(margin));
    }
    // Shuffled, so a packed layout does not lay the letters out in order.
    final loose = pieces.where((p) => !p.pinned).toList()..shuffle(_random);
    for (final p in loose) {
      p.size = p.full * looseScale;
    }

    // Places every loose piece with [pick], or returns null if one has no
    // free spot.
    List<Offset>? attempt(Offset? Function(Size size, List<Rect> taken) pick) {
      final taken = [...pinnedTaken];
      final spots = <Offset>[];
      for (final p in loose) {
        final spot = pick(p.size, taken);
        if (spot == null) return null;
        spots.add(spot);
        taken.add((spot & p.size).inflate(4));
      }
      return spots;
    }

    bool free(Rect r, List<Rect> taken) =>
        !r.overlaps(avoid) && !taken.any(r.overlaps);

    // Random spots look best; try a few whole layouts. When space is tight,
    // random choices can leave gaps too small to use, so finish by packing
    // pieces into the first free spots in reading order.
    List<Offset>? spots;
    for (var i = 0; i < 25 && spots == null; i++) {
      spots = attempt((size, taken) {
        for (var t = 0; t < 60; t++) {
          final r = _randomSpot(size) & size;
          if (free(r, taken)) return r.topLeft;
        }
        return null;
      });
    }
    spots ??= attempt((size, taken) {
      for (final spot in _grid(size)) {
        if (free(spot & size, taken)) return spot;
      }
      return null;
    });

    if (spots != null) {
      for (var k = 0; k < loose.length; k++) {
        loose[k].pos = spots[k];
      }
    } else {
      // No room for every piece: let them overlap each other, but keep the
      // outlines clear.
      final taken = [...pinnedTaken];
      for (final p in loose) {
        p.pos = _crowdedSpot(p.size, avoid, taken);
        taken.add(p.rect.inflate(4));
      }
    }
    for (final p in loose) {
      p.tilt = (_random.nextDouble() * 2 - 1) * maxTilt;
    }
    notifyListeners();
  }

  Offset _randomSpot(Size size) {
    const pad = 8.0;
    final maxX = max(pad, board.width - size.width - pad);
    final maxY = max(topInset, board.height - size.height - pad);
    return Offset(
      pad + _random.nextDouble() * (maxX - pad),
      topInset + _random.nextDouble() * (maxY - topInset),
    );
  }

  /// Every spot on a 12-unit grid, top to bottom, left to right.
  List<Offset> _grid(Size size) => [
    for (var y = topInset; y <= board.height - size.height - 8; y += 12)
      for (var x = 8.0; x <= board.width - size.width - 8; x += 12)
        Offset(x, y),
  ];

  Offset _crowdedSpot(Size size, Rect avoid, List<Rect> taken) {
    final grid = _grid(size)..shuffle(_random);
    for (final spot in grid) {
      final r = spot & size;
      if (!r.overlaps(avoid) && !taken.any(r.overlaps)) return spot;
    }
    for (final spot in grid) {
      if (!(spot & size).overlaps(avoid)) return spot;
    }
    return _clamp(_randomSpot(size), size);
  }

  bool startDrag(int id) {
    final p = pieces[id];
    if (p.placed || p.held) return false;
    if (phase != PuzzlePhase.scattered && phase != PuzzlePhase.solving) {
      return false;
    }
    phase = PuzzlePhase.solving;
    p.held = true;
    p.touched = true;
    p.tilt = 0;
    _resize(p, p.full);
    zOrder
      ..remove(id)
      ..add(id);
    notifyListeners();
    return true;
  }

  void dragBy(int id, Offset delta) {
    final p = pieces[id];
    if (!p.held) return;
    p.pos = _clamp(p.pos + delta, p.size);
    notifyListeners();
  }

  /// Releases the piece. Returns true if it snapped into an outline.
  bool endDrag(int id) {
    final p = pieces[id];
    if (!p.held) return false;
    p.held = false;

    int? best;
    var bestDistance = double.infinity;
    for (var i = 0; i < tokens.length; i++) {
      final t = tokens[i];
      if (!t.movable || t.decoy || t.pieceId != null || t.text != p.text) {
        continue;
      }
      final d = (t.slot.center - p.rect.center).distance;
      if (d < bestDistance) {
        bestDistance = d;
        best = i;
      }
    }

    var snapped = false;
    if (best != null) {
      final slot = tokens[best].slot;
      final reach = max(minSnapDistance, slot.shortestSide * snapFactor);
      if (bestDistance <= reach) {
        snapped = true;
        tokens[best].pieceId = id;
        p.slot = best;
        claim(p, best);
        p.size = p.full;
        p.pos = slot.topLeft;
        p.tilt = 0;
        if (tokens.every((t) => !t.movable || t.decoy || t.pieceId != null)) {
          phase = PuzzlePhase.solved;
        }
      }
    }
    if (!snapped) {
      p.tilt = (_random.nextDouble() * 2 - 1) * 0.12;
      _resize(p, p.full * looseScale);
    }
    notifyListeners();
    return snapped;
  }

  /// Changes a piece's size, keeping its centre where it is.
  void _resize(PuzzlePiece p, Size size) {
    final centre = p.rect.center;
    p.size = size;
    p.pos = _clamp(centre - Offset(size.width / 2, size.height / 2), size);
  }

  Offset _pinnedPos(PuzzlePiece p) {
    final a = _pinnedAnchor;
    if (a == null) return _clamp(p.pos, p.size);
    return _clamp(Offset(a.dx - p.size.width / 2, a.dy), p.size);
  }

  Offset _clamp(Offset pos, Size size) => Offset(
    pos.dx.clamp(0.0, max(0.0, board.width - size.width)),
    pos.dy.clamp(0.0, max(0.0, board.height - size.height)),
  );
}
