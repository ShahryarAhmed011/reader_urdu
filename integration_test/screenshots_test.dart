// A picture of every screen in the app, saved into screenshots/ in the order
// a child meets them. Run it with the capture script, which runs this on a
// simulator and collects the pictures:
//
//   python3 tool/capture_screenshots.py <simulator id>
//
// Each picture is the app's own window, so the simulator's Dynamic Island
// and rounded corners are not in it.
import 'dart:io';

import 'package:flutter/material.dart' show BackButton;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:word_parade/features/categories/category_screen.dart';
import 'package:word_parade/features/grownups/grownups_screen.dart';
import 'package:word_parade/features/play/effects.dart';
import 'package:word_parade/features/play/puzzle_board.dart';
import 'package:word_parade/features/play/rewards.dart';
import 'package:word_parade/features/welcome/welcome_screen.dart';

import 'tour.dart';

/// Where the pictures go: the project's screenshots/ folder, passed in by
/// the capture script. If the app cannot write there, it saves them in its
/// own temporary folder and the script copies them across.
const _folder = String.fromEnvironment('SHOTS_DIR');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  var count = 0;

  /// Saves what is on screen as NN_[name].png.
  Future<void> shot(WidgetTester tester, String name) async {
    await tester.pump();
    final file = '${(++count).toString().padLeft(2, '0')}_$name';
    final bytes = await binding.takeScreenshot(file);
    // Each picture is saved right away; do not keep them all in memory.
    binding.reportData?.remove('screenshots');
    String save(String folder) {
      final f = File('$folder/$file.png')..createSync(recursive: true);
      f.writeAsBytesSync(bytes);
      return f.path;
    }

    String saved;
    try {
      saved = save(
        _folder.isEmpty ? '${Directory.systemTemp.path}/shots' : _folder,
      );
    } on FileSystemException {
      saved = save('${Directory.systemTemp.path}/shots');
    }
    debugPrint('@@SHOT $file $saved@@');
  }

  /// Holds a piece halfway to its outline, takes [name], then finishes the
  /// move.
  Future<void> shotHolding(WidgetTester tester, String name) async {
    final piece = nextPiece(tester);
    final (from, to) = path(tester, piece);
    final halfway = Offset.lerp(from, to, 0.45)!;
    final finger = await Finger.down(tester, from);
    await wait(tester, const Duration(milliseconds: 300));
    await glide(finger, from, halfway, const Duration(milliseconds: 400));
    await wait(tester, const Duration(milliseconds: 600));
    await shot(tester, name);
    await glide(finger, halfway, to, const Duration(milliseconds: 300));
    await finger.up();
    await wait(tester, const Duration(milliseconds: 600));
    expect(piece.placed, isTrue, reason: '"${piece.text}" did not snap in');
  }

  testWidgets('every screen, as a picture', (tester) async {
    await startFresh(tester);

    // The intro video, near its end with the name and the characters.
    await waitFor(tester, find.byKey(const Key('video_splash')));
    await wait(tester, const Duration(milliseconds: 4300));
    await shot(tester, 'intro');

    // First launch: the age question. Choose 5.
    await waitFor(tester, find.byType(WelcomeScreen));
    await wait(tester, const Duration(milliseconds: 1000));
    await shot(tester, 'age_question');
    await tapOn(tester, find.byKey(const Key('age_5')));

    // What do you want to learn? Then a look at the sentences card.
    await waitFor(tester, find.byType(CategoryScreen));
    await wait(tester, const Duration(milliseconds: 1400));
    await shot(tester, 'choose_what_to_learn');
    // Age 5 chooses between words, sentences and numbers. Sentences is at
    // the right: tapping it brings it to the middle and Pip says its name.
    expect(find.byKey(const Key('category_2')), findsNothing);
    expect(find.byKey(const Key('category_-2')), findsNothing);
    await tapOn(tester, find.byKey(const Key('category_-1')));
    await wait(tester, const Duration(milliseconds: 1200));
    expect(find.text('Sentences!'), findsOneWidget);
    await shot(tester, 'choose_sentences');

    // Words: the home screen.
    await openCategory(tester, 1);
    await wait(tester, const Duration(milliseconds: 1200));
    await shot(tester, 'home_words');

    // A word round: said, knocked loose by the parade, the helping hand on
    // the first round, a letter held, sounded out, then its picture.
    // Ball is the middle card, so one tap opens it.
    await tapOn(tester, find.byKey(const Key('card_ball')));
    await waitFor(tester, find.byType(PuzzleBoard));
    await wait(tester, const Duration(milliseconds: 500));
    await shot(tester, 'word_said');
    await waitFor(tester, find.byType(StampedeOverlay));
    await wait(tester, const Duration(milliseconds: 250));
    await shot(tester, 'word_parade');
    await waitForScatter(tester, settle: false);
    await waitFor(
      tester,
      find.byKey(const Key('hint_hand')),
      limit: const Duration(seconds: 8),
    );
    // Mid-slide, from the piece towards its outline.
    await wait(tester, const Duration(milliseconds: 450));
    await shot(tester, 'word_helping_hand');
    await waitUntil(
      tester,
      () => find.byKey(const Key('hint_hand')).evaluate().isEmpty,
      'the helping hand to finish',
    );
    await wait(tester, const Duration(milliseconds: 400));
    await shot(tester, 'word_scattered');
    await shotHolding(tester, 'word_letter_held');
    await solve(tester);
    await wait(tester, const Duration(milliseconds: 500));
    await shot(tester, 'word_sounding_out');
    await waitFor(tester, find.byKey(const Key('reward_picture')));
    await wait(tester, const Duration(milliseconds: 1300));
    await shot(tester, 'word_picture');

    // Its sentence: said, scattered with one spare word, a word held, then
    // the scene.
    await waitForSentence(tester);
    await wait(tester, const Duration(milliseconds: 900));
    await shot(tester, 'sentence_said');
    await waitForScatter(tester, settle: false);
    await waitForNoHand(tester);
    await shot(tester, 'sentence_scattered');
    await shotHolding(tester, 'sentence_word_held');
    await solve(tester);
    await waitFor(tester, find.byType(SceneOverlay));
    await wait(tester, const Duration(milliseconds: 1600));
    await shot(tester, 'sentence_scene');
    await waitForHome(tester);
    // Home opens on the next card to play; bring ball, now starred, to the
    // middle.
    await tapOn(tester, find.byKey(const Key('card_ball')));
    await wait(tester, const Duration(milliseconds: 1200));
    await shot(tester, 'home_words_with_a_star');

    // A longer word at age 5: the H flag jumps to happy, whose outlines are
    // plain slots.
    await tapOn(tester, find.byKey(const Key('flag_h')));
    await wait(tester, const Duration(milliseconds: 1300));
    await shot(tester, 'home_longer_words');
    await openCard(tester, find.byKey(const Key('card_happy')));
    await waitForScatter(tester, settle: false);
    await waitForNoHand(tester);
    await shot(tester, 'longer_word_scattered');
    await leaveRound(tester);

    // The sentences at age 5. Then age 4, which also has letters and
    // numbers.
    for (final (level, name) in const [
      (-1, 'home_sentences'),
      (-2, 'home_letters'),
      (0, 'home_numbers'),
    ]) {
      if (level == -2) await setAge(tester, 4);
      // The level watch, bottom right.
      await watchTo(tester, level);
      await wait(tester, const Duration(milliseconds: 1300));
      await shot(tester, name);
    }

    // A letter round: B, its capital and small letter, then "B is for ball".
    await changeTopic(tester, -2);
    await wait(tester, const Duration(milliseconds: 900));
    await openCard(tester, find.byKey(const Key('card_letter_b')));
    await wait(tester, const Duration(milliseconds: 800));
    await shot(tester, 'letter_said');
    await waitForScatter(tester, settle: false);
    await waitForNoHand(tester);
    await shot(tester, 'letter_scattered');
    await shotHolding(tester, 'letter_held');
    await solve(tester);
    await waitFor(tester, find.byType(CheerOverlay));
    await wait(tester, const Duration(milliseconds: 700));
    await shot(tester, 'letter_cheer');
    await waitFor(tester, find.byKey(const Key('reward_picture')));
    await wait(tester, const Duration(milliseconds: 1300));
    await shot(tester, 'letter_b_is_for_ball');
    await waitForHome(tester);

    // A number round: put the 3 back, then count three things.
    await changeTopic(tester, 0);
    await wait(tester, const Duration(milliseconds: 900));
    await openCard(tester, find.byKey(const Key('card_number_3')));
    await waitForScatter(tester, settle: false);
    await waitForNoHand(tester);
    await shot(tester, 'number_scattered');
    await solve(tester);
    await waitFor(tester, find.byType(CheerOverlay));
    await wait(tester, const Duration(milliseconds: 600));
    await shot(tester, 'number_cheer');
    await waitUntil(
      tester,
      () => onBoard && engine(tester).tokens.length == 3,
      'the counting stage',
    );
    await waitForScatter(tester, settle: false);
    await waitForNoHand(tester);
    await shot(tester, 'counting_scattered');
    await place(tester, nextPiece(tester));
    await wait(tester, const Duration(milliseconds: 300));
    await shot(tester, 'counting_one');
    await solve(tester);
    await waitFor(tester, find.byKey(const Key('reward_picture')));
    await wait(tester, const Duration(milliseconds: 1300));
    await shot(tester, 'number_picture');
    await waitForHome(tester);

    // Pip giggles when tapped.
    await tapOn(tester, find.byKey(const Key('pip')));
    await wait(tester, const Duration(milliseconds: 700));
    await shot(tester, 'home_pip_giggle');

    // Grown-ups: the parental gate, the settings, the privacy policy, the
    // reset question, and changing the age to 3.
    await wait(tester, const Duration(milliseconds: 1500));
    // Grown-ups is on the choice of what to learn. The parental gate: a tap
    // is not enough, and Pip says to hold. Then the two-second hold,
    // pictured half way.
    await backToTopics(tester);
    await tapOn(tester, find.byKey(const Key('grownups_start')));
    await wait(tester, const Duration(milliseconds: 500));
    expect(find.text('Grown-ups: hold for 2 seconds'), findsOneWidget);
    expect(find.byType(GrownupsScreen), findsNothing);
    await shot(tester, 'parental_gate_hint');
    final hold = await Finger.down(
      tester,
      tester.getCenter(find.byKey(const Key('grownups_start'))),
    );
    await wait(tester, const Duration(milliseconds: 1000));
    await shot(tester, 'parental_gate');
    await wait(tester, const Duration(milliseconds: 1400));
    await hold.up();
    await waitFor(tester, find.byType(GrownupsScreen));
    await wait(tester, const Duration(milliseconds: 700));
    await shot(tester, 'grownups');
    await tester.scrollUntilVisible(
      find.byKey(const Key('privacy_policy')),
      150,
    );
    await wait(tester, const Duration(milliseconds: 500));
    await shot(tester, 'grownups_more');
    await tapOn(tester, find.byKey(const Key('privacy_policy')));
    await waitFor(tester, find.byKey(const Key('privacy_policy_popup')));
    await wait(tester, const Duration(milliseconds: 700));
    await shot(tester, 'privacy_policy');
    await tapOn(tester, find.byKey(const Key('privacy_policy_close')));
    await wait(tester, const Duration(milliseconds: 600));
    await tapOn(tester, find.text('Reset progress'));
    await wait(tester, const Duration(milliseconds: 700));
    await shot(tester, 'reset_progress');
    await tapOn(tester, find.text('Cancel'));
    await wait(tester, const Duration(milliseconds: 600));
    await tester.ensureVisible(find.byKey(const Key('player_age')));
    await wait(tester, const Duration(milliseconds: 300));
    await tapOn(tester, find.byKey(const Key('player_age')));
    await waitFor(tester, find.byKey(const Key('age_3')));
    await wait(tester, const Duration(milliseconds: 900));
    await shot(tester, 'change_age');
    await tapOn(tester, find.byKey(const Key('age_3')));
    await waitFor(tester, find.byType(GrownupsScreen));
    await wait(tester, const Duration(milliseconds: 700));
    await tapOn(tester, find.byType(BackButton));

    // Age 3: easier levels, in a different order.
    await waitUntil(
      tester,
      () => find.byType(GrownupsScreen).evaluate().isEmpty,
      'the choice of what to learn',
    );
    await wait(tester, const Duration(milliseconds: 1200));
    await shot(tester, 'choose_age_3');
    await openCategory(tester, 1);
    await wait(tester, const Duration(milliseconds: 1200));
    await shot(tester, 'home_age_3');

    // Age 3 letters: the capital only.
    await changeTopic(tester, -2);
    await wait(tester, const Duration(milliseconds: 900));
    await openCard(tester, find.byKey(const Key('card_letter_a')));
    await waitForScatter(tester, settle: false);
    await waitForNoHand(tester);
    await shot(tester, 'letter_age_3');
    expect(engine(tester).pieces.where((p) => !p.decoy), hasLength(1));

    await quiet(tester);
    debugPrint('@@SHOTS DONE $count@@');
  });
}
