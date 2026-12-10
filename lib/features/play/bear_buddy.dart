import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'svg_motion.dart';

/// What happened, for the bear to react to.
enum BearCue {
  /// A new word or sentence: the bear stands up and waves.
  wave,

  /// A word or sentence is finished: the bear jumps for joy, arms up.
  jump,

  /// A letter is picked up: wide eyes, round mouth.
  wow,

  /// A letter or word lands in its place: a wink.
  wink,

  /// The word is finished: a big laugh.
  laugh,

  /// Dropped in the wrong place: a gentle "oops".
  oops,

  /// Something is being said: the mouth moves.
  talk,
}

/// The bear, in the bottom right corner during a round: it peeks in, blinks,
/// and pulls a face at what happens (wow, wink, laugh, oops; sleepy if
/// nothing happens for a while). For a new word it stands up and waves, and
/// when a word is finished it jumps for joy. Art: `characters/bear/`.
class BearBuddy extends StatefulWidget {
  const BearBuddy({super.key, required this.cue, required this.cueId});

  /// The latest thing to react to, and a number that goes up each time,
  /// so the same cue twice is seen twice.
  final BearCue? cue;
  final int cueId;

  static const _folder = 'assets/characters/bear';
  static const faces = [
    'happy', 'laugh', 'wow', 'wink', 'blink', 'oops', 'sleepy', //
    'talk_a', 'talk_o', 'talk_ee',
  ];

  @override
  State<BearBuddy> createState() => _BearBuddyState();
}

class _BearBuddyState extends State<BearBuddy> {
  final _rng = Random();

  /// The face shown while peeking.
  String _face = 'happy';

  /// The move shown standing up (`wave`, `jump`), or null while peeking.
  String? _move;
  Timer? _back, _blink, _sleepy, _talk;
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    // Rises into the corner a moment after the round starts.
    Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _shown = true);
    });
    _scheduleBlink();
    _wakeUp();
    if (widget.cue != null) _react(widget.cue!);
  }

  @override
  void didUpdateWidget(BearBuddy old) {
    super.didUpdateWidget(old);
    if (widget.cueId != old.cueId && widget.cue != null) _react(widget.cue!);
  }

  @override
  void dispose() {
    for (final t in [_back, _blink, _sleepy, _talk]) {
      t?.cancel();
    }
    super.dispose();
  }

  /// Nothing for a while: the bear gets sleepy.
  void _wakeUp() {
    _sleepy?.cancel();
    _sleepy = Timer(const Duration(seconds: 14), () {
      if (mounted && _move == null) setState(() => _face = 'sleepy');
    });
  }

  void _scheduleBlink() {
    _blink = Timer(Duration(milliseconds: 2400 + _rng.nextInt(2600)), () {
      if (!mounted) return;
      if (_face == 'happy' && _move == null) {
        setState(() => _face = 'blink');
        Timer(const Duration(milliseconds: 150), () {
          if (mounted && _face == 'blink') setState(() => _face = 'happy');
        });
      }
      _scheduleBlink();
    });
  }

  void _react(BearCue cue) {
    _wakeUp();
    switch (cue) {
      case BearCue.wave:
        _stand('wave', 2200);
      case BearCue.jump:
        _stand('jump', 2300);
      case BearCue.talk:
        if (_move != null) return;
        _talk?.cancel();
        var n = 0;
        const shapes = ['talk_a', 'talk_o', 'talk_ee', 'talk_o'];
        _talk = Timer.periodic(const Duration(milliseconds: 130), (t) {
          if (!mounted) return t.cancel();
          if (n == 8) {
            t.cancel();
            setState(() => _face = 'happy');
            return;
          }
          setState(() => _face = shapes[n++ % shapes.length]);
        });
      default:
        // A face, unless the bear is busy standing up.
        if (_move != null) return;
        _talk?.cancel();
        final (face, ms) = switch (cue) {
          BearCue.wow => ('wow', 1100),
          BearCue.wink => ('wink', 800),
          BearCue.laugh => ('laugh', 1400),
          _ => ('oops', 1300),
        };
        setState(() => _face = face);
        _back?.cancel();
        _back = Timer(Duration(milliseconds: ms), () {
          if (mounted) setState(() => _face = 'happy');
        });
    }
  }

  /// Stands up and does [move] for [ms], then peeks again, laughing.
  void _stand(String move, int ms) {
    _talk?.cancel();
    _back?.cancel();
    setState(() => _move = move);
    _back = Timer(Duration(milliseconds: ms), () {
      if (!mounted) return;
      setState(() {
        _move = null;
        _face = move == 'jump' ? 'laugh' : 'happy';
      });
      _back = Timer(const Duration(milliseconds: 1200), () {
        if (mounted) setState(() => _face = 'happy');
      });
    });
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(
      builder: (context, box) {
        final head = min(box.maxHeight * 0.3, box.maxWidth * 0.2);
        final body = head * 1.75;
        final move = _move;
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // Peeking: head and shoulders over the bottom edge.
            AnimatedPositioned(
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutBack,
              right: head * 0.08,
              bottom: _shown && move == null ? -head * 0.1 : -head * 1.1,
              width: head,
              height: head,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Every face stays loaded, so switching never flickers.
                  for (final f in BearBuddy.faces)
                    Opacity(
                      opacity: f == _face ? 1 : 0,
                      child: SvgPicture.asset(
                        '${BearBuddy._folder}/face_$f.svg',
                        key: f == _face ? const Key('bear_face') : null,
                      ),
                    ),
                ],
              ),
            ),
            // Standing up to wave or jump.
            AnimatedPositioned(
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutBack,
              right: 0,
              bottom: move != null ? -body * 0.02 : -body * 1.1,
              width: body * 440 / 495,
              height: body,
              child: move == null
                  ? const SizedBox.shrink()
                  : SvgMotionArt(
                      '${BearBuddy._folder}/move_$move.svg',
                      key: ValueKey('bear_$move'),
                      motions: ArtMotions.bear[move]!,
                    ),
            ),
          ],
        );
      },
    ),
  );
}
