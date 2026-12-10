// Plays every word of every age, one by one, for listening: from a fresh
// install it picks age 2, opens the words and finishes each word card in
// order (and its sentence, from age 4), then moves on to the next age.
// Each round prints a WORD line, so a word that sounds wrong can be named.
//
//   flutter test integration_test/words_test.dart -d <device id>
//
// Options (add as --dart-define=NAME=value):
//   AGES=2,3,4,5,6   the ages to play, in this order (default: all)
//   FROM=cat         start the first age at this word (to carry on after a
//                    stop)
//   SENTENCES=false  leave each round after its word, without the sentence
//
// All the ages take about two hours. A round that goes wrong is printed as
// PROBLEM and left; the run carries on with the next word.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:word_parade/core/age_plan.dart';
import 'package:word_parade/core/content/models.dart';
import 'package:word_parade/core/providers.dart';
import 'package:word_parade/features/categories/category_screen.dart';
import 'package:word_parade/features/menu/menu_screen.dart';
import 'package:word_parade/features/welcome/welcome_screen.dart';

import 'tour.dart';

const _ages = String.fromEnvironment('AGES', defaultValue: '2,3,4,5,6');
const _from = String.fromEnvironment('FROM');
const _sentences = bool.fromEnvironment('SENTENCES', defaultValue: true);

void main() {
  // Every frame drawn and real time, so sounds play as they do for a child.
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  void log(String line) {
    // ignore: avoid_print
    print(line);
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MenuScreen)));

  /// The word cards [age] sees, in the order of the home screen.
  List<WordEntry> wordsOf(WidgetTester tester, int age) {
    final catalog = container(tester).read(catalogProvider).value!;
    return easyForAge(age) ? catalog.youngWords : wordsForAge(catalog, age);
  }

  /// Puts every piece in, slowly enough to hear each letter or word.
  Future<void> solveToHear(WidgetTester tester) => solve(
    tester,
    hold: const Duration(milliseconds: 600),
    move: const Duration(milliseconds: 500),
    after: const Duration(milliseconds: 800),
  );

  /// Brings the card for [words][index] on screen: swipes towards it while
  /// it is not among the cards shown.
  Future<void> bringCard(
    WidgetTester tester,
    List<WordEntry> words,
    int index,
  ) async {
    final card = find.byKey(Key('card_${words[index].id}'));
    for (var tries = 0; tries < 80 && card.evaluate().isEmpty; tries++) {
      final shown = [
        for (final (i, w) in words.indexed)
          if (find.byKey(Key('card_${w.id}')).evaluate().isNotEmpty) i,
      ];
      // Cards further on are to the right: swipe left to reach them.
      final ahead =
          shown.isEmpty || index > shown.reduce((a, b) => a > b ? a : b);
      await swipe(tester, const Key('carousel'), ahead ? -260 : 260);
      await wait(tester, const Duration(milliseconds: 700));
    }
    await waitFor(tester, card, limit: const Duration(seconds: 5));
  }

  /// After the word: from age 4 its sentence follows. Plays it (or leaves
  /// it, with SENTENCES=false) until the home screen is back.
  Future<void> finishRound(WidgetTester tester, String word) async {
    final first = engine(tester);
    while (true) {
      await waitUntil(
        tester,
        () => !onBoard || !identical(engine(tester), first),
        'the sentence or the home screen after "$word"',
        limit: const Duration(seconds: 60),
      );
      // A new puzzle on the board: the sentence.
      if (onBoard) break;
      // The word's board is gone: home, unless a sentence is on its way.
      await wait(tester, const Duration(milliseconds: 1500));
      if (!onBoard) return waitForHome(tester);
      if (!identical(engine(tester), first)) break;
    }
    if (!_sentences) return leaveRound(tester);
    await waitForScatter(tester);
    await waitForNoHand(tester);
    final sentence = engine(
      tester,
    ).tokens.where((t) => !t.decoy).map((t) => t.text + t.suffix).join(' ');
    log('  SENTENCE: $sentence');
    await solveToHear(tester);
    await waitForHome(tester);
  }

  testWidgets('every word at every age', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final ages = [for (final a in _ages.split(',')) int.parse(a.trim())];
    await startFresh(tester);

    // The intro, the age question (the first age), then Words.
    await waitFor(tester, find.byType(WelcomeScreen));
    await waitFor(tester, find.byKey(Key('age_${ages.first}')));
    await wait(tester, const Duration(milliseconds: 1500));
    await tapOn(tester, find.byKey(Key('age_${ages.first}')));
    await waitFor(tester, find.byType(CategoryScreen));
    await openCategory(tester, wordsLevel);
    await wait(tester, const Duration(milliseconds: 1500));

    var from = _from;
    var problems = 0;
    for (final age in ages) {
      // Each age starts with nothing played, so its first card is in the
      // middle and every card is opened in order.
      container(tester).read(completedWordsProvider.notifier).reset();
      await setAge(tester, age);
      await watchTo(tester, wordsLevel);
      final words = wordsOf(tester, age);
      log('AGE $age: ${words.length} words');
      var start = 0;
      if (from.isNotEmpty) {
        start = words.indexWhere((w) => w.id == from).clamp(0, words.length);
        from = '';
      }
      for (var i = start; i < words.length; i++) {
        final word = words[i].text;
        log('WORD age $age, ${i + 1} of ${words.length}: $word');
        try {
          await bringCard(tester, words, i);
          await openCard(tester, find.byKey(Key('card_${words[i].id}')));
          await waitForScatter(tester);
          await waitForNoHand(tester);
          await solveToHear(tester);
          await finishRound(tester, word);
        } catch (e) {
          problems++;
          log('PROBLEM age $age, $word: $e');
          if (onBoard) await leaveRound(tester);
        }
      }
    }
    log('DONE: ${problems == 0 ? 'no problems' : '$problems problems'}');
    await quiet(tester);
    debugDefaultTargetPlatformOverride = null;
  }, timeout: const Timeout(Duration(hours: 6)));
}
