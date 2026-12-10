import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/palette.dart';
import 'features/categories/category_screen.dart';
import 'features/grownups/grownups_screen.dart';
import 'features/letters/letter_screen.dart';
import 'features/menu/menu_screen.dart';
import 'features/numbers/number_screen.dart';
import 'features/play/face_gallery.dart';
import 'features/play/play_screen.dart';
import 'features/splash/splash_screen.dart';
import 'features/welcome/welcome_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    // Development: `--dart-define=START_ROUTE=/play/ball` opens a screen directly.
    initialLocation: const String.fromEnvironment(
      'START_ROUTE',
      defaultValue: '/',
    ),
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      // Changing the age later, from Grown-ups.
      GoRoute(
        path: '/age',
        builder: (context, state) => const WelcomeScreen(changing: true),
      ),
      // What to learn: shown after the intro every time the app opens.
      GoRoute(
        path: '/categories',
        builder: (context, state) => const CategoryScreen(),
      ),
      GoRoute(
        path: '/menu',
        builder: (context, state) => MenuScreen(
          level: int.tryParse(state.uri.queryParameters['level'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/play/:id',
        builder: (context, state) => PlayScreen(
          wordId: state.pathParameters['id']!,
          sentenceOnly: state.uri.queryParameters['mode'] == 'sentence',
        ),
      ),
      GoRoute(
        path: '/number/:n',
        builder: (context, state) => NumberScreen(
          number: int.tryParse(state.pathParameters['n']!) ?? 0,
          startAtCount: state.uri.queryParameters['stage'] == 'count',
        ),
      ),
      GoRoute(
        path: '/letter/:l',
        builder: (context, state) =>
            LetterScreen(letter: state.pathParameters['l']!),
      ),
      if (kDebugMode)
        GoRoute(
          path: '/debug/faces',
          builder: (context, state) => const FaceGallery(),
        ),
      if (kDebugMode)
        GoRoute(
          path: '/debug/reward/:word',
          builder: (context, state) => RewardPreview(
            wordId: state.pathParameters['word']!,
            showScene: state.uri.queryParameters['show'] != 'picture',
          ),
        ),
      GoRoute(
        path: '/grownups',
        builder: (context, state) => const GrownupsScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class WordParadeApp extends ConsumerWidget {
  const WordParadeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'Reader Urdu',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: pieceColors[1]),
      scaffoldBackgroundColor: paperColor,
      fontFamily: appFont,
    ),
    routerConfig: ref.watch(routerProvider),
  );
}
