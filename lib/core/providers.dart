import 'dart:ui' as ui;

import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'age_plan.dart';
import 'art_index.dart';
import 'audio/audio_service.dart';
import 'content/content_repository.dart';
import 'content/models.dart';
import 'patterns.dart';
import 'progress/progress_store.dart';

/// Overridden in main() with the loaded instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider not overridden'),
);

final contentRepositoryProvider = Provider<ContentRepository>(
  (ref) => const BundledContentRepository(),
);

final catalogProvider = FutureProvider<Catalog>(
  (ref) => ref.watch(contentRepositoryProvider).load(),
);

/// Delivered artwork, found by scanning the bundled assets.
final artIndexProvider = FutureProvider<ArtIndex>((ref) async {
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  return ArtIndex(manifest.listAssets());
});

/// Pattern tiles for the letters. Empty until loaded.
final patternsProvider = FutureProvider<List<ui.Image>>(
  (ref) => loadPatterns(),
);

final progressStoreProvider = Provider<ProgressStore>(
  (ref) => ProgressStore(ref.watch(sharedPreferencesProvider)),
);

class CompletedWords extends Notifier<Set<String>> {
  @override
  Set<String> build() => ref.watch(progressStoreProvider).completed;

  void markComplete(String id) {
    state = {...state, id};
    ref.read(progressStoreProvider).saveCompleted(state);
  }

  void reset() {
    state = {};
    ref.read(progressStoreProvider).saveCompleted(state);
  }
}

final completedWordsProvider = NotifierProvider<CompletedWords, Set<String>>(
  CompletedWords.new,
);

class SoundEnabled extends Notifier<bool> {
  @override
  bool build() => ref.watch(progressStoreProvider).soundEnabled;

  void set(bool value) {
    state = value;
    ref.read(progressStoreProvider).saveSoundEnabled(value);
  }
}

class IntroEveryTime extends Notifier<bool> {
  @override
  bool build() => ref.watch(progressStoreProvider).introEveryTime;

  void set(bool value) {
    state = value;
    ref.read(progressStoreProvider).saveIntroEveryTime(value);
  }
}

/// Play the intro at every start (the default); otherwise only on the first
/// launch.
final introEveryTimeProvider = NotifierProvider<IntroEveryTime, bool>(
  IntroEveryTime.new,
);

class StudioVoice extends Notifier<bool> {
  @override
  bool build() => ref.watch(progressStoreProvider).studioVoice;

  void set(bool value) {
    state = value;
    ref.read(progressStoreProvider).saveStudioVoice(value);
  }
}

/// The clear studio voice (default) or the device's own voice.
final studioVoiceProvider = NotifierProvider<StudioVoice, bool>(
  StudioVoice.new,
);

final soundEnabledProvider = NotifierProvider<SoundEnabled, bool>(
  SoundEnabled.new,
);

/// The player's age, 2 to 6, which sets the levels on the home screen (see
/// `age_plan.dart`).
class PlayerAge extends Notifier<int> {
  @override
  int build() => ref.watch(progressStoreProvider).playerAge;

  void set(int age) {
    state = age;
    ref.read(progressStoreProvider).savePlayerAge(age);
  }
}

final playerAgeProvider = NotifierProvider<PlayerAge, int>(PlayerAge.new);

/// Easy play (ages 3 and under): pieces snap in from much further away, and
/// there are no sentences: a word round ends after the word, and the menu has
/// no sentence cards.
final easyModeProvider = Provider<bool>(
  (ref) => easyForAge(ref.watch(playerAgeProvider)),
);

/// How long the player's sentences are: they grow with age.
final sentenceSizeProvider = Provider<SentenceSize>(
  (ref) => sentenceSizeForAge(ref.watch(playerAgeProvider)),
);

/// Snap reach for the current difficulty (see [PuzzleEngine.snapFactor]).
final snapFactorProvider = Provider<double>(
  (ref) => ref.watch(easyModeProvider) ? 1.8 : 0.9,
);

final audioServiceProvider = Provider<AudioService>((ref) {
  final service = GameAudioService();
  ref.listen(
    soundEnabledProvider,
    (_, on) => service.enabled = on,
    fireImmediately: true,
  );
  ref.listen(
    studioVoiceProvider,
    (_, on) => service.studioVoice = on,
    fireImmediately: true,
  );
  ref.onDispose(service.dispose);
  return service;
});
