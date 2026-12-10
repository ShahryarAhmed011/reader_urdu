// A calm tour of the app for recording a video: a child's path through
// Reader at an easy pace, with smooth movements and time to hear every
// sound. It starts from a fresh install, so the intro and the age question
// come first.
//
//   flutter test integration_test/demo_test.dart -d <simulator id>
//
// The app is built first; start recording when it opens. About five
// minutes long. Each step prints a MARK line with the time, which
// tool/record_demo.py saves so the recording can be cut by step.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show BackButton;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:word_parade/features/categories/category_screen.dart';
import 'package:word_parade/features/grownups/grownups_screen.dart';
import 'package:word_parade/features/menu/menu_screen.dart';
import 'package:word_parade/features/play/rewards.dart';
import 'package:word_parade/features/welcome/welcome_screen.dart';

import 'tour.dart';

void main() {
  // Draw every frame the app asks for, not only the ones the test pumps, so
  // the recording is smooth.
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  /// Notes when step [name] starts, for cutting the recording.
  void mark(String name) {
    // ignore: avoid_print
    print('MARK $name ${DateTime.now().millisecondsSinceEpoch}');
  }

  /// A pause for the viewer.
  Future<void> beat(WidgetTester tester, [int ms = 1500]) =>
      wait(tester, Duration(milliseconds: ms));

  /// Puts every piece back like a child: pick it up, listen to its sound,
  /// carry it over, and listen again as it lands.
  Future<void> solveSlowly(WidgetTester tester) => solve(
    tester,
    hold: const Duration(milliseconds: 900),
    move: const Duration(milliseconds: 1100),
    after: const Duration(milliseconds: 1300),
  );

  /// Drags the list under [finder] by [dy] smoothly, like a finger.
  Future<void> scrollSlowly(
    WidgetTester tester,
    Finder finder,
    double dy,
  ) async {
    final from = tester.getCenter(finder);
    final finger = await Finger.down(tester, from);
    // Past the drag threshold straight away, so the list scrolls instead of
    // a long press selecting the text under the finger.
    final started = from + Offset(0, dy.sign * 24);
    finger.moveTo(started);
    await tester.pump();
    await glide(
      finger,
      started,
      from + Offset(0, dy),
      const Duration(milliseconds: 1200),
    );
    await finger.up();
    await beat(tester, 900);
  }

  /// A round from its start: watch it said and knocked loose, let the
  /// helping hand show the way if it comes, then solve it.
  Future<void> playRound(WidgetTester tester, String name) async {
    await waitForScatter(tester, settle: false);
    mark('${name}_scatter');
    await waitForNoHand(tester);
    await beat(tester, 600);
    mark('${name}_solve');
    await solveSlowly(tester);
    mark('${name}_solved');
  }

  testWidgets('a tour of Reader', (tester) async {
    // The video is for Android's store: buttons and page changes look as
    // they do on an Android phone.
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    mark('start');
    await startFresh(tester);

    // The intro plays, then the age question. Choose 4: the age with all
    // four things to learn (letters and numbers stop at 5).
    await waitFor(tester, find.byType(WelcomeScreen));
    mark('age');
    await beat(tester, 2200);
    await tapOn(tester, find.byKey(const Key('age_4')));

    // What do you want to learn? Look at every choice, round to words.
    await waitFor(tester, find.byType(CategoryScreen));
    mark('categories');
    await beat(tester, 3600);
    for (var i = 0; i < 4; i++) {
      mark('category_swipe_$i');
      await swipe(
        tester,
        const Key('category_carousel'),
        -265,
        duration: const Duration(milliseconds: 650),
      );
      await beat(tester, 1900);
    }
    mark('open_words');
    await openCategory(tester, 1);
    mark('home');
    await beat(tester, 2200);

    // The home screen: a look along the cards, the sun and Pip, a flag on
    // the alphabet bunting, then ball.
    mark('home_swipe');
    await swipe(
      tester,
      const Key('carousel'),
      -265,
      duration: const Duration(milliseconds: 650),
    );
    await beat(tester, 1800);
    await swipe(
      tester,
      const Key('carousel'),
      265,
      duration: const Duration(milliseconds: 650),
    );
    await beat(tester, 1800);
    mark('home_sun');
    await tapOn(tester, find.byKey(const Key('toy_sun')));
    await beat(tester, 1600);
    mark('home_pip');
    await tapOn(tester, find.byKey(const Key('pip')));
    await beat(tester, 2400);
    mark('home_flag');
    await tapOn(tester, find.byKey(const Key('flag_f')));
    await beat(tester, 2200);
    await tapOn(tester, find.byKey(const Key('flag_b')));
    await beat(tester, 2200);
    mark('ball');
    await openCard(tester, find.byKey(const Key('card_ball')));
    await playRound(tester, 'ball');
    // Sounded out, then the picture.
    await waitFor(tester, find.byKey(const Key('reward_picture')));
    mark('ball_picture');
    await beat(tester, 3200);

    // Its sentence, then the scene.
    await waitForSentence(tester);
    mark('sentence');
    await playRound(tester, 'sentence');
    await waitFor(tester, find.byType(SceneOverlay));
    mark('scene');
    await beat(tester, 5000);
    await waitForHome(tester);
    mark('home_star');
    await beat(tester, 1800);

    // Back to the choice of what to learn, and on to letters.
    mark('back');
    await tapOn(tester, find.byKey(const Key('home_back')));
    await waitUntil(
      tester,
      () => find.byType(MenuScreen).evaluate().isEmpty,
      'the choice of what to learn',
    );
    mark('categories_again');
    await beat(tester, 2000);
    mark('open_letters');
    await openCategory(tester, -2);
    await beat(tester, 2200);

    // Letters: B, then "B is for ball".
    mark('letter');
    await openCard(tester, find.byKey(const Key('card_letter_b')));
    await playRound(tester, 'letter');
    await waitFor(tester, find.byKey(const Key('reward_picture')));
    mark('letter_picture');
    await beat(tester, 3600);
    await waitForHome(tester);
    await beat(tester, 1500);

    // Numbers: put the 3 back, then count three things aloud.
    mark('tab_numbers');
    await watchTo(tester, 0);
    await beat(tester, 2200);
    mark('number');
    await openCard(tester, find.byKey(const Key('card_number_3')));
    await playRound(tester, 'number');
    await waitUntil(
      tester,
      () => onBoard && engine(tester).tokens.length == 3,
      'the counting stage',
    );
    mark('counting');
    await playRound(tester, 'counting');
    await waitFor(tester, find.byKey(const Key('reward_picture')));
    mark('number_picture');
    await beat(tester, 3600);
    await waitForHome(tester);
    await beat(tester, 1800);

    // Sentences, from the level watch: a look at the cards.
    mark('tab_sentences');
    await watchTo(tester, -1);
    await beat(tester, 2000);
    await swipe(
      tester,
      const Key('carousel'),
      -265,
      duration: const Duration(milliseconds: 650),
    );
    await beat(tester, 2200);

    // Grown-ups, from the choice of what to learn: the parental gate, the
    // settings and the privacy policy.
    await backToTopics(tester);
    await beat(tester, 900);
    mark('grownups_gate');
    await beat(tester, 600);
    await holdGrownups(tester);
    mark('grownups');
    await beat(tester, 2200);
    await scrollSlowly(tester, find.byType(GrownupsScreen), -260);
    await tester.ensureVisible(find.byKey(const Key('privacy_policy')));
    await beat(tester, 900);
    mark('privacy');
    await tapOn(tester, find.byKey(const Key('privacy_policy')));
    await waitFor(tester, find.byKey(const Key('privacy_policy_popup')));
    await beat(tester, 2500);
    await scrollSlowly(
      tester,
      find.byKey(const Key('privacy_policy_popup')),
      -320,
    );
    await beat(tester, 1500);
    await tapOn(tester, find.byKey(const Key('privacy_policy_close')));
    await beat(tester, 1200);

    // The player turns 5: letters and numbers make way for longer words.
    await tester.ensureVisible(find.byKey(const Key('player_age')));
    await beat(tester, 600);
    mark('change_age');
    await tapOn(tester, find.byKey(const Key('player_age')));
    await waitFor(tester, find.byKey(const Key('age_5')));
    await beat(tester, 1500);
    await tapOn(tester, find.byKey(const Key('age_5')));
    await waitFor(tester, find.byType(GrownupsScreen));
    await beat(tester, 1200);
    await tapOn(tester, find.byType(BackButton));
    await waitUntil(
      tester,
      () => find.byType(GrownupsScreen).evaluate().isEmpty,
      'the choice of what to learn',
    );
    await beat(tester, 1800);

    // Longer words at 5: the H flag jumps to happy. Plain slots, so the
    // letters go by sound. Leave by holding the home button.
    mark('tab_more_words');
    await openCategory(tester, 1);
    await beat(tester, 1800);
    await tapOn(tester, find.byKey(const Key('flag_h')));
    await beat(tester, 2200);
    mark('happy');
    await openCard(tester, find.byKey(const Key('card_happy')));
    await playRound(tester, 'happy');
    await waitFor(tester, find.byKey(const Key('reward_picture')));
    mark('happy_picture');
    await beat(tester, 3000);
    await waitForSentence(tester);
    await beat(tester, 1200);
    mark('hold_home');
    await leaveRound(tester);
    await beat(tester, 1200);

    // Home to finish.
    await waitFor(tester, find.byType(MenuScreen));
    mark('end_home');
    await beat(tester, 3000);
    await quiet(tester);
    mark('end');
    debugDefaultTargetPlatformOverride = null;
  });
}
