// End-to-end checks on a real device or simulator, with the real voice,
// sound, video and storage:
//
//   flutter test integration_test -d <device id>
//
// Each step drives the app the way a child would: tap cards, drag pieces into
// their outlines, wait for rewards, and come back to the home screen.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:word_parade/app.dart';
import 'package:word_parade/core/providers.dart';
import 'package:word_parade/features/categories/category_screen.dart';
import 'package:word_parade/features/grownups/grownups_screen.dart';
import 'package:word_parade/features/menu/menu_screen.dart';
import 'package:word_parade/features/play/puzzle_board.dart';
import 'package:word_parade/features/play/puzzle_engine.dart';
import 'package:word_parade/features/play/rewards.dart';
import 'package:word_parade/features/welcome/welcome_screen.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// Lets real time pass while frames keep coming.
  Future<void> wait(WidgetTester tester, Duration d) async {
    final end = DateTime.now().add(d);
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 50));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  /// Waits until [finder] finds something, up to [limit].
  Future<void> waitFor(
    WidgetTester tester,
    Finder finder, {
    Duration limit = const Duration(seconds: 20),
  }) async {
    final end = DateTime.now().add(limit);
    while (finder.evaluate().isEmpty) {
      if (DateTime.now().isAfter(end)) {
        fail('Timed out waiting for $finder');
      }
      await wait(tester, const Duration(milliseconds: 200));
    }
  }

  PuzzleEngine engine(WidgetTester tester) =>
      tester.widget<PuzzleBoard>(find.byType(PuzzleBoard)).engine;

  /// Waits for the pieces to be knocked loose and the knock-away to finish.
  Future<void> waitForScatter(WidgetTester tester) async {
    await waitFor(tester, find.byType(PuzzleBoard));
    final end = DateTime.now().add(const Duration(seconds: 20));
    while (engine(tester).phase == PuzzlePhase.intro) {
      if (DateTime.now().isAfter(end)) fail('Pieces never scattered');
      await wait(tester, const Duration(milliseconds: 200));
    }
    // Let the knock-away animation finish.
    await wait(tester, const Duration(milliseconds: 1600));
  }

  /// Drags every piece that belongs somewhere into its outline, like a
  /// child would, and checks each one snaps.
  Future<void> solve(WidgetTester tester) async {
    final e = engine(tester);
    final origin = tester.getTopLeft(find.byType(PuzzleBoard));
    for (final piece in e.pieces.where((p) => !p.placed && !p.decoy).toList()) {
      final target = e.tokens.firstWhere(
        (t) =>
            !t.decoy && t.movable && t.pieceId == null && t.text == piece.text,
      );
      final g = await tester.startGesture(origin + piece.rect.center);
      await wait(tester, const Duration(milliseconds: 250));
      for (var step = 1; step <= 8; step++) {
        await g.moveTo(
          origin +
              Offset.lerp(piece.rect.center, target.slot.center, step / 8)!,
        );
        await tester.pump(const Duration(milliseconds: 30));
      }
      await g.up();
      await wait(tester, const Duration(milliseconds: 600));
      expect(piece.placed, isTrue, reason: '"${piece.text}" did not snap in');
    }
  }

  /// Taps a card: once to bring it to the middle if it is at the side, and
  /// again to open it.
  Future<void> openCard(WidgetTester tester, Finder card) async {
    await waitFor(tester, card);
    await tester.tap(card, warnIfMissed: false);
    await wait(tester, const Duration(milliseconds: 900));
    if (find.byType(PuzzleBoard).evaluate().isEmpty) {
      await tester.tap(card, warnIfMissed: false);
    }
    await waitFor(tester, find.byType(PuzzleBoard));
  }

  /// Waits until the round has ended and the home screen is back.
  Future<void> waitForHome(WidgetTester tester) async {
    final end = DateTime.now().add(const Duration(seconds: 40));
    while (find.byType(PuzzleBoard).evaluate().isNotEmpty ||
        find.byType(MenuScreen).evaluate().isEmpty) {
      if (DateTime.now().isAfter(end)) {
        fail('Never returned to the home screen');
      }
      await wait(tester, const Duration(milliseconds: 300));
    }
    await wait(tester, const Duration(milliseconds: 600));
  }

  /// Opens [level] on the choice of what to learn. A card at the side is
  /// dragged to the middle first: on a phone its name can sit under Pip.
  Future<void> openCategory(WidgetTester tester, int level) async {
    final card = find.byKey(Key('category_$level'));
    await waitFor(tester, card);
    final middle =
        tester.view.physicalSize.width / tester.view.devicePixelRatio / 2;
    for (var i = 0; i < 4; i++) {
      final dx = tester.getCenter(card).dx - middle;
      if (dx.abs() < 40) break;
      await tester.drag(
        find.byKey(const Key('category_carousel')),
        Offset(-dx, 0),
      );
      await wait(tester, const Duration(milliseconds: 900));
    }
    await tester.tap(card);
    await waitFor(tester, find.byType(MenuScreen));
  }

  /// The home screen's back button: back to the choice of what to learn.
  Future<void> leaveHome(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('home_back')));
    final end = DateTime.now().add(const Duration(seconds: 10));
    while (find.byType(MenuScreen).evaluate().isNotEmpty) {
      if (DateTime.now().isAfter(end)) fail('The home screen did not close');
      await wait(tester, const Duration(milliseconds: 100));
    }
    await wait(tester, const Duration(milliseconds: 600));
  }

  /// Changes what is being learned: the home screen's back button, then the
  /// card for [level]. (The level tray on the home screen is hidden.)
  Future<void> changeTopic(WidgetTester tester, int level) async {
    await leaveHome(tester);
    await openCategory(tester, level);
  }

  /// Grown-ups is on the choice of what to learn, behind its parental gate:
  /// a two-second hold.
  Future<void> openGrownups(WidgetTester tester) async {
    await leaveHome(tester);
    // The home screen has no Grown-ups button.
    expect(find.byKey(const Key('grownups')), findsNothing);
    final hold = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('grownups_start'))),
    );
    await wait(tester, const Duration(milliseconds: 2300));
    await hold.up();
    await waitFor(tester, find.byType(GrownupsScreen));
  }

  /// Leaves Grown-ups, back on the choice of what to learn.
  Future<void> leaveGrownups(WidgetTester tester) async {
    await tester.pageBack();
    final end = DateTime.now().add(const Duration(seconds: 10));
    while (find.byType(GrownupsScreen).evaluate().isNotEmpty) {
      if (DateTime.now().isAfter(end)) fail('Grown-ups did not close');
      await wait(tester, const Duration(milliseconds: 100));
    }
    await wait(tester, const Duration(milliseconds: 800));
  }

  testWidgets('Reader, A to Z', (tester) async {
    // A fresh install: the intro video, then the age question.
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

    // 1. Intro, then the age question on first launch. Choose 5. Then the
    //    choice of what to learn: words opens the home screen.
    await waitFor(tester, find.byType(WelcomeScreen));
    await tester.tap(find.byKey(const Key('age_5')));
    await waitFor(tester, find.byType(CategoryScreen));
    await waitFor(tester, find.byKey(const Key('category_1')));
    await wait(tester, const Duration(milliseconds: 1000));
    await tester.tap(find.byKey(const Key('category_1')));
    await waitFor(tester, find.byType(MenuScreen));
    await waitFor(tester, find.byKey(const Key('card_ball')));

    // 2. Home: a side card comes to the middle when tapped, and the home
    //    button (held) leaves a round.
    await openCard(tester, find.byKey(const Key('card_cake')));
    await waitForScatter(tester);
    final home = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('home'))),
    );
    await wait(tester, const Duration(milliseconds: 1200));
    await home.up();
    await waitForHome(tester);

    // 3. A whole word round, then its sentence.
    await openCard(tester, find.byKey(const Key('card_ball')));
    await waitForScatter(tester);
    await solve(tester);
    expect(engine(tester).isSolved, isTrue, reason: 'word not solved');
    // Sounding out, then the picture reward, then the sentence appears.
    await waitFor(tester, find.byKey(const Key('reward_picture')));
    final end = DateTime.now().add(const Duration(seconds: 30));
    while (find.byType(PuzzleBoard).evaluate().isEmpty ||
        !engine(tester).tokens.any((t) => t.decoy)) {
      if (DateTime.now().isAfter(end)) fail('Sentence never appeared');
      await wait(tester, const Duration(milliseconds: 300));
    }
    expect(engine(tester).pieces.where((p) => p.decoy), hasLength(1));
    await waitForScatter(tester);
    await solve(tester);
    expect(engine(tester).isSolved, isTrue, reason: 'sentence not solved');
    await waitFor(tester, find.byType(SceneOverlay));
    await waitForHome(tester);
    expect(find.byKey(const Key('star_ball')), findsOneWidget);
    expect(prefs.getStringList('completed_words'), contains('sentence_ball'));

    // 4. A sentence straight from the sentence cards.
    await changeTopic(tester, -1);
    await wait(tester, const Duration(milliseconds: 800));
    await openCard(tester, find.byKey(const Key('sentence_card_cake')));
    await waitForScatter(tester);
    await solve(tester);
    expect(engine(tester).isSolved, isTrue, reason: 'sentence card not solved');
    await waitFor(tester, find.byType(SceneOverlay));
    await waitForHome(tester);
    expect(prefs.getStringList('completed_words'), contains('sentence_cake'));

    // 5. A longer word with plain slots, then its sentence. Age 5's words
    //    run from four letters to five; the Z flag jumps along to zebra,
    //    which has no four-letter word before it.
    await changeTopic(tester, 1);
    await wait(tester, const Duration(milliseconds: 800));
    await tester.tap(find.byKey(const Key('flag_z')));
    await wait(tester, const Duration(milliseconds: 1200));
    await openCard(tester, find.byKey(const Key('card_zebra')));
    await waitForScatter(tester);
    await solve(tester);
    expect(engine(tester).isSolved, isTrue, reason: 'level 2 word not solved');
    final end2 = DateTime.now().add(const Duration(seconds: 30));
    while (find.byType(PuzzleBoard).evaluate().isEmpty ||
        !engine(tester).tokens.any((t) => t.decoy)) {
      if (DateTime.now().isAfter(end2)) fail('Level 2 sentence never appeared');
      await wait(tester, const Duration(milliseconds: 300));
    }
    await waitForScatter(tester);
    await solve(tester);
    expect(
      engine(tester).isSolved,
      isTrue,
      reason: 'level 2 sentence not solved',
    );
    await waitForHome(tester);

    // 6. Switch to age 4, then place the 3 and count three objects.
    await openGrownups(tester);
    // On a phone held sideways the row is further down the list.
    await tester.scrollUntilVisible(
      find.byKey(const Key('player_age')),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('player_age')));
    await waitFor(tester, find.byKey(const Key('age_4')));
    await tester.tap(find.byKey(const Key('age_4')));
    await waitFor(tester, find.byType(GrownupsScreen));
    await leaveGrownups(tester);
    await openCategory(tester, 0);
    await wait(tester, const Duration(milliseconds: 800));
    // The home screen has no level switch for now.
    expect(find.byKey(const Key('level_watch')), findsNothing);
    await openCard(tester, find.byKey(const Key('card_number_3')));
    await waitForScatter(tester);
    await solve(tester);
    final end3 = DateTime.now().add(const Duration(seconds: 30));
    while (find.byType(PuzzleBoard).evaluate().isEmpty ||
        engine(tester).tokens.length != 3) {
      if (DateTime.now().isAfter(end3)) fail('Counting never appeared');
      await wait(tester, const Duration(milliseconds: 300));
    }
    await waitForScatter(tester);
    await solve(tester);
    await waitForHome(tester);
    expect(prefs.getStringList('completed_words'), contains('number_3'));

    // 7. Grown-ups: switch to age 3; the home screen shows picture words,
    //    letters and numbers only, and a word round ends after the word.
    await openGrownups(tester);
    // On a phone held sideways the row is further down the list.
    await tester.scrollUntilVisible(
      find.byKey(const Key('player_age')),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('player_age')));
    await waitFor(tester, find.byKey(const Key('age_3')));
    await tester.tap(find.byKey(const Key('age_3')));
    await waitFor(tester, find.byType(GrownupsScreen));
    await leaveGrownups(tester);
    // Age 3 chooses between words, letters and numbers: no sentences.
    expect(find.byKey(const Key('category_-1')), findsNothing);
    await openCategory(tester, 1);
    await wait(tester, const Duration(milliseconds: 800));
    await openCard(tester, find.byKey(const Key('card_dog')));
    await waitForScatter(tester);
    await solve(tester);
    await waitForHome(tester);
    expect(prefs.getStringList('completed_words'), contains('dog'));

    // 8. Swiping the carousel moves the middle card.
    final carousel = find.byKey(const Key('carousel'));
    await tester.timedDrag(
      carousel,
      const Offset(-260, 0),
      const Duration(milliseconds: 300),
    );
    await wait(tester, const Duration(milliseconds: 900));
    await tester.timedDrag(
      carousel,
      const Offset(260, 0),
      const Duration(milliseconds: 300),
    );
    await wait(tester, const Duration(milliseconds: 900));

    // Quiet before the app is torn down, so no clip is still playing.
    await ProviderScope.containerOf(
      tester.element(find.byType(MenuScreen)),
    ).read(audioServiceProvider).stop();
    await wait(tester, const Duration(milliseconds: 1500));
  });
}
