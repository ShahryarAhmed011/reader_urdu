import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/age_plan.dart';
import '../../core/palette.dart';
import '../../core/providers.dart';
import '../play/effects.dart';

/// The player's age, 2 to 6, which sets the levels on the home screen and
/// how forgiving play is (see `age_plan.dart`). Shown once on first launch,
/// and again from the Grown-ups area ([changing]) to change it.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key, this.changing = false});

  /// Opened from Grown-ups: marks the current age, offers a back button, and
  /// returns to Grown-ups after a choice.
  final bool changing;

  /// A different friend on each age card.
  static const _friends = [
    'snail', 'rabbit', 'turtle', 'penguin', 'fox', 'owl', 'bear', //
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(playerAgeProvider);

    void choose(int age) {
      ref.read(audioServiceProvider).sfx('button');
      ref.read(playerAgeProvider.notifier).set(age);
      if (changing && context.canPop()) {
        context.pop();
      } else {
        context.go('/categories');
      }
    }

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const PaperBackground(),
          if (changing)
            SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: IconButton.filledTonal(
                    key: const Key('age_back'),
                    tooltip: 'Back',
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                ),
              ),
            ),
          SafeArea(
            child: Center(
              child: FittedBox(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'How old is the player?',
                        style: TextStyle(
                          fontSize: 44,
                          fontVariations: fontWeightAxis(700),
                          color: inkColor,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var age = youngestAge; age <= oldestAge; age++)
                            Padding(
                              padding: EdgeInsets.only(
                                left: age == youngestAge ? 0 : 18,
                              ),
                              child: _AgeCard(
                                key: Key('age_$age'),
                                age: age,
                                character:
                                    _friends[(age - youngestAge) %
                                        _friends.length],
                                color:
                                    pieceColors[(age - 1) % pieceColors.length],
                                selected: changing && age == current,
                                onTap: () => choose(age),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        changing
                            ? 'Tap an age to change it. The levels change with it.'
                            : 'For grown-ups. The levels are set to the age; '
                                  'you can change it later under Grown-ups.',
                        style: TextStyle(
                          fontSize: 18,
                          color: inkColor.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AgeCard extends StatelessWidget {
  const _AgeCard({
    super.key,
    required this.age,
    required this.character,
    required this.color,
    required this.onTap,
    this.selected = false,
  });

  final int age;
  final String character;
  final Color color;
  final VoidCallback onTap;

  /// The current choice: drawn with a thicker border and a tick.
  final bool selected;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Semantics(
        button: true,
        selected: selected,
        label: ageLabel(age),
        child: Material(
          color: Colors.white,
          elevation: 4,
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              width: 150,
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 18),
              decoration: BoxDecoration(
                border: Border.all(color: color, width: selected ? 10 : 5),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Character(character, size: 96, pose: CharacterPose.cheer),
                  const SizedBox(height: 4),
                  Text(
                    '$age',
                    style: TextStyle(
                      fontSize: 72,
                      height: 1.0,
                      fontVariations: fontWeightAxis(700),
                      color: color,
                    ),
                  ),
                  Text(
                    age == 1 ? 'year' : 'years',
                    style: TextStyle(fontSize: 22, color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      if (selected)
        Positioned(
          right: -12,
          top: -12,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 5),
            ),
            child: const Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
        ),
    ],
  );
}
