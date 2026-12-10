// Steps shared by the tours of the app on a simulator or device:
// screenshots_test.dart (a picture of every screen) and demo_test.dart (the
// app at an easy pace, for a video). Not a test itself.
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:word_parade/app.dart';
import 'package:word_parade/core/providers.dart';
import 'package:word_parade/features/grownups/grownups_screen.dart';
import 'package:word_parade/features/menu/menu_screen.dart';
import 'package:word_parade/features/play/puzzle_board.dart';
import 'package:word_parade/features/play/puzzle_engine.dart';

/// A finger on the screen. Its touches reach the app the way a real
/// finger's do, so unlike the test's own gestures it leaves no crosshair on
/// screen, and pictures and videos show only the app.
class Finger {
  Finger._(this._tester, this._pointer);

  final WidgetTester _tester;
  final TestPointer _pointer;
  static var _next = 900;

  static Future<Finger> down(WidgetTester tester, Offset at) async {
    tester.binding.shouldPropagateDevicePointerEvents = true;
    final finger = Finger._(
      tester,
      TestPointer(_next++, PointerDeviceKind.touch),
    );
    finger._send(finger._pointer.down(at, view: tester.view));
    await tester.pump();
    return finger;
  }

  void moveTo(Offset to) => _send(_pointer.move(to, view: tester.view));

  Future<void> up() async {
    _send(_pointer.up(view: _tester.view));
    // Only while a finger is down: the test framework expects this off by
    // the end of every test.
    _tester.binding.shouldPropagateDevicePointerEvents = false;
    await _tester.pump();
  }

  WidgetTester get tester => _tester;

  void _send(PointerEvent event) => _tester.binding.handlePointerEventForSource(
    event,
    source: TestBindingEventSource.device,
  );
}

/// Taps the middle of what [finder] finds, like a finger.
Future<void> tapOn(WidgetTester tester, Finder finder) async {
  final finger = await Finger.down(tester, tester.getCenter(finder.first));
  await wait(tester, const Duration(milliseconds: 70));
  await finger.up();
}

/// Lets real time pass while frames keep coming.
Future<void> wait(WidgetTester tester, Duration d) async {
  final end = DateTime.now().add(d);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 16));
    await Future<void>.delayed(const Duration(milliseconds: 16));
  }
}

/// Waits until [test] is true, up to [limit].
Future<void> waitUntil(
  WidgetTester tester,
  bool Function() test,
  String what, {
  Duration limit = const Duration(seconds: 30),
}) async {
  final end = DateTime.now().add(limit);
  while (!test()) {
    if (DateTime.now().isAfter(end)) fail('Timed out waiting for $what');
    await wait(tester, const Duration(milliseconds: 100));
  }
}

/// Waits until [finder] finds something, up to [limit].
Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration limit = const Duration(seconds: 30),
}) => waitUntil(
  tester,
  () => finder.evaluate().isNotEmpty,
  '$finder',
  limit: limit,
);

bool get onBoard => find.byType(PuzzleBoard).evaluate().isNotEmpty;

PuzzleEngine engine(WidgetTester tester) =>
    tester.widget<PuzzleBoard>(find.byType(PuzzleBoard)).engine;

/// Starts the app as a fresh install: the intro, then the age question.
Future<SharedPreferences> startFresh(WidgetTester tester) async {
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  final prefs = await SharedPreferences.getInstance();
  await prefs.clear();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const WordParadeApp(),
    ),
  );
  return prefs;
}

/// Waits for a round's pieces to be knocked loose. With [settle], also lets
/// the knock-away finish.
Future<void> waitForScatter(WidgetTester tester, {bool settle = true}) async {
  await waitFor(tester, find.byType(PuzzleBoard));
  await waitUntil(
    tester,
    () => onBoard && engine(tester).phase != PuzzlePhase.intro,
    'the pieces to scatter',
  );
  if (settle) await wait(tester, const Duration(milliseconds: 1600));
}

/// The first round of each kind shows a helping hand as the pieces scatter.
/// Waits for it to finish, if it comes.
Future<void> waitForNoHand(WidgetTester tester) async {
  await wait(tester, const Duration(milliseconds: 700));
  await waitUntil(
    tester,
    () => find.byKey(const Key('hint_hand')).evaluate().isEmpty,
    'the helping hand to finish',
  );
}

/// Waits for the sentence that follows a word, once its spare word is there.
Future<void> waitForSentence(WidgetTester tester) => waitUntil(
  tester,
  () => onBoard && engine(tester).tokens.any((t) => t.decoy),
  'the sentence',
);

/// Moves a held finger from [from] to [to] over [duration], eased like a
/// hand. Timed by the clock, so it takes [duration] however fast frames come.
Future<void> glide(
  Finger finger,
  Offset from,
  Offset to,
  Duration duration,
) async {
  final tester = finger.tester;
  final clock = Stopwatch()..start();
  while (true) {
    final t = duration == Duration.zero
        ? 1.0
        : (clock.elapsedMicroseconds / duration.inMicroseconds).clamp(0.0, 1.0);
    finger.moveTo(Offset.lerp(from, to, Curves.easeInOut.transform(t))!);
    await tester.pump();
    if (t >= 1) return;
    await Future<void>.delayed(const Duration(milliseconds: 8));
  }
}

/// The empty outline [piece] belongs in.
PuzzleToken outlineFor(PuzzleEngine e, PuzzlePiece piece) =>
    e.tokens.firstWhere(
      (t) => !t.decoy && t.movable && t.pieceId == null && t.text == piece.text,
    );

/// Where [piece] is, and where its outline is, on screen.
(Offset, Offset) path(WidgetTester tester, PuzzlePiece piece) {
  final e = engine(tester);
  final origin = tester.getTopLeft(find.byType(PuzzleBoard));
  return (
    origin + piece.rect.center,
    origin + outlineFor(e, piece).slot.center,
  );
}

/// Picks up [piece], holds it for [hold], carries it to its outline over
/// [move] and lets go, then waits [after].
Future<void> place(
  WidgetTester tester,
  PuzzlePiece piece, {
  Duration hold = const Duration(milliseconds: 250),
  Duration move = const Duration(milliseconds: 300),
  Duration after = const Duration(milliseconds: 600),
}) async {
  final (from, to) = path(tester, piece);
  final finger = await Finger.down(tester, from);
  await wait(tester, hold);
  await glide(finger, from, to, move);
  await finger.up();
  await wait(tester, after);
  expect(piece.placed, isTrue, reason: '"${piece.text}" did not snap in');
}

/// Puts every piece that belongs somewhere into its outline, in order.
Future<void> solve(
  WidgetTester tester, {
  Duration hold = const Duration(milliseconds: 250),
  Duration move = const Duration(milliseconds: 300),
  Duration after = const Duration(milliseconds: 600),
}) async {
  final e = engine(tester);
  for (final piece in e.pieces.where((p) => !p.placed && !p.decoy).toList()) {
    await place(tester, piece, hold: hold, move: move, after: after);
  }
}

/// The next piece still to place.
PuzzlePiece nextPiece(WidgetTester tester) =>
    engine(tester).pieces.firstWhere((p) => !p.placed && !p.decoy);

/// Taps a home card: once to bring it to the middle if it is at the side,
/// and again to open it.
Future<void> openCard(WidgetTester tester, Finder card) async {
  await waitFor(tester, card);
  await tapOn(tester, card);
  // The middle card opens at once; a side card first glides to the middle.
  final end = DateTime.now().add(const Duration(milliseconds: 900));
  while (!onBoard && DateTime.now().isBefore(end)) {
    await wait(tester, const Duration(milliseconds: 50));
  }
  if (!onBoard) await tapOn(tester, card);
  await waitFor(tester, find.byType(PuzzleBoard));
}

/// Opens [level] from the category screen. A card at the side is swiped to
/// the middle first: on a phone a side card's name can sit under Pip.
Future<void> openCategory(WidgetTester tester, int level) async {
  final card = find.byKey(Key('category_$level'));
  await waitFor(tester, card);
  final middle =
      tester.view.physicalSize.width / tester.view.devicePixelRatio / 2;
  for (var i = 0; i < 4; i++) {
    final dx = tester.getCenter(card).dx - middle;
    if (dx.abs() < 40) break;
    await swipe(
      tester,
      const Key('category_carousel'),
      -dx,
      duration: const Duration(milliseconds: 600),
    );
    await wait(tester, const Duration(milliseconds: 900));
  }
  await tapOn(tester, card);
  await waitFor(tester, find.byType(MenuScreen));
}

/// Changes level with the level parrot in the bottom right corner of the
/// home screen: taps it until [level] is the one on show.
Future<void> watchTo(WidgetTester tester, int level) async {
  // While the parrot is hidden, go by the choice of what to learn instead.
  if (find.byKey(const Key('level_watch')).evaluate().isEmpty) {
    return changeTopic(tester, level);
  }
  final shown = find.byKey(Key('level_on_$level'));
  for (var i = 0; i < 5 && shown.evaluate().isEmpty; i++) {
    await tapOn(tester, find.byKey(const Key('level_watch')));
    await wait(tester, const Duration(milliseconds: 1100));
  }
  await waitFor(tester, shown);
}

/// The home screen's back button: back to the choice of what to learn,
/// which is also where Grown-ups is.
Future<void> backToTopics(WidgetTester tester) async {
  await tapOn(tester, find.byKey(const Key('home_back')));
  await waitUntil(
    tester,
    () => find.byType(MenuScreen).evaluate().isEmpty,
    'the choice of what to learn',
  );
  await wait(tester, const Duration(milliseconds: 600));
}

/// Changes what is being learned from the choice of what to learn: the home
/// screen's back button, then the card for [level]. (The level watch on the
/// home screen does the same without leaving it.)
Future<void> changeTopic(WidgetTester tester, int level) async {
  await backToTopics(tester);
  await openCategory(tester, level);
}

/// Changes the player's age from the home screen, as Grown-ups > Player's
/// age does, without the walk there and back.
Future<void> setAge(WidgetTester tester, int age) async {
  ProviderScope.containerOf(
    tester.element(find.byType(MenuScreen)),
  ).read(playerAgeProvider.notifier).set(age);
  await wait(tester, const Duration(milliseconds: 1000));
}

/// Waits until the round has ended and the home screen is back.
Future<void> waitForHome(WidgetTester tester) async {
  await waitUntil(
    tester,
    () => !onBoard && find.byType(MenuScreen).evaluate().isNotEmpty,
    'the home screen',
    limit: const Duration(seconds: 45),
  );
  await wait(tester, const Duration(milliseconds: 600));
}

/// Opens Grown-ups from the choice of what to learn, through its parental
/// gate: holds the button with [key] for two seconds, with the finger
/// showing.
Future<void> holdGrownups(
  WidgetTester tester, {
  Key key = const Key('grownups_start'),
}) async {
  final finger = await Finger.down(tester, tester.getCenter(find.byKey(key)));
  await wait(tester, const Duration(milliseconds: 2300));
  await finger.up();
  await waitFor(tester, find.byType(GrownupsScreen));
}

/// Swipes the carousel whose swipe area has [key] sideways by [dx].
Future<void> swipe(
  WidgetTester tester,
  Key key,
  double dx, {
  Duration duration = const Duration(milliseconds: 450),
}) async {
  final from = tester.getCenter(find.byKey(key));
  final finger = await Finger.down(tester, from);
  await glide(finger, from, from + Offset(dx, 0), duration);
  await finger.up();
}

/// Holds the round's home button until the home screen is back.
Future<void> leaveRound(WidgetTester tester) async {
  final finger = await Finger.down(
    tester,
    tester.getCenter(find.byKey(const Key('home'))),
  );
  await wait(tester, const Duration(milliseconds: 1200));
  await finger.up();
  await waitForHome(tester);
}

/// Stops anything still being said, so nothing plays as the app closes.
Future<void> quiet(WidgetTester tester) async {
  final context = tester.element(find.byType(Navigator).first);
  await ProviderScope.containerOf(context).read(audioServiceProvider).stop();
  await wait(tester, const Duration(milliseconds: 1500));
}
