import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import 'package:flutter_tts/flutter_tts.dart';

import '../assets.dart';
import '../phonemes.dart';

/// Everything the game plays goes through this interface, so the engine
/// (text-to-speech today, recorded clips later) can be swapped in one place.
abstract class AudioService {
  bool enabled = true;

  /// Use the studio voice recordings (`assets/voice_studio/`) for words,
  /// sentences and instructions. Off: the device's own voice.
  bool studioVoice = true;

  /// Speaks a word or sentence. Completes when speech has finished.
  /// [clip] names the recording to use when it is not simply [text] (see
  /// [voiceKey]), for example `letter_b` for the letter name "B".
  Future<void> speak(String text, {String? clip});

  /// Plays the sound for a phoneme key such as "b" or "sh". [short] plays
  /// just its start, a pip to repeat quickly while a letter is dragged.
  ///
  /// [variant] (1, 2, 3) picks the same pip a little higher or lower, for
  /// variety while a letter is dragged; 0 is the pip itself.
  Future<void> letterSound(String key, {bool short = false, int variant = 0});

  /// How long [key]'s recorded sound lasts, or null when it has no
  /// recording (the device's voice says it) or the length is unknown.
  Duration? letterSoundLength(String key) => null;

  /// Plays a sound effect from the asset pack, for example "snap".
  Future<void> sfx(String name, {double volume = 0.6});

  /// Stops the sound effect [name] if it is playing.
  Future<void> stopSfx(String name);

  Future<void> stop();

  void dispose() {}
}

/// The file name (without extension) of the recording for [text], under
/// `assets/voice/`: lower case, words joined by `_`, punctuation dropped.
/// "The dog can kick the red ball far!" is
/// `the_dog_can_kick_the_red_ball_far`.
String voiceKey(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r"[^a-z0-9\s]"), '')
    .trim()
    .split(RegExp(r'\s+'))
    .join('_');

class SilentAudioService extends AudioService {
  /// Speech is logged as text, letter sounds as "/b/", effects as "#snap".
  final List<String> log = [];

  @override
  Future<void> speak(String text, {String? clip}) async => log.add(text);

  @override
  Future<void> letterSound(
    String key, {
    bool short = false,
    int variant = 0,
  }) async => log.add('/$key/');

  @override
  Future<void> sfx(String name, {double volume = 0.6}) async =>
      log.add('#$name');

  @override
  Future<void> stopSfx(String name) async {}

  @override
  Future<void> stop() async {}
}

/// Sound effects from the asset pack, recorded clips for the 26 single-letter
/// sounds, and the device's text-to-speech for everything else (words,
/// sentences, and sounds that have no clip yet).
class GameAudioService extends AudioService {
  GameAudioService() {
    _ready = _init();
    _setUpDeviceVoice();
  }

  /// Completes when the clip list is read and the shared audio settings are
  /// in place. Nothing plays before then, so every player is made with
  /// those settings (on Android a player made earlier takes audio focus and
  /// can silence the others).
  late final Future<void> _ready;

  final FlutterTts _tts = FlutterTts();
  final Map<String, AudioPlayer> _players = {};
  AudioPlayer? _voicePlayer;

  /// Recorded voice clips found in the app bundle: what is said (see
  /// [voiceKey]) to the clip's path relative to `assets/`. [_voiceClips] are
  /// recordings of a real voice actor, used whenever present;
  /// [_studioClips] are the generated studio voice, used when [studioVoice]
  /// is on and there is no actor recording.
  final Map<String, String> _voiceClips = {};
  final Map<String, String> _studioClips = {};

  /// Recorded letter-sound clips: sound key to path relative to `assets/`.
  final Map<String, String> _phonemeFiles = {
    for (final k in phonemeClips) k: phonemeClipSource(k),
  };

  /// The short pips of the same sounds (assets/phonemes/short/).
  final Map<String, String> _phonemeShortFiles = {};

  /// How long each letter-sound clip lasts, read from its file.
  final Map<String, Duration> _phonemeLengths = {};

  @override
  Duration? letterSoundLength(String key) => _phonemeLengths[key];

  /// The length of a WAV file: its data size over its bytes per second.
  static Duration? _wavLength(ByteData bytes) {
    String id(int at) =>
        String.fromCharCodes(Uint8List.sublistView(bytes, at, at + 4));
    if (bytes.lengthInBytes < 12 || id(0) != 'RIFF') return null;
    int? rate;
    var at = 12;
    while (at + 8 <= bytes.lengthInBytes) {
      final chunk = id(at);
      final size = bytes.getUint32(at + 4, Endian.little);
      if (chunk == 'fmt ' && at + 20 <= bytes.lengthInBytes) {
        rate = bytes.getUint32(at + 16, Endian.little);
      }
      if (chunk == 'data' && rate != null && rate > 0) {
        // Never more than the bytes actually there: a file written as a
        // stream can carry a placeholder size.
        final available = bytes.lengthInBytes - at - 8;
        final data = size > available ? available : size;
        return Duration(microseconds: data * 1000000 ~/ rate);
      }
      at += 8 + size + (size.isOdd ? 1 : 0);
    }
    return null;
  }

  Future<void> _readLengths() async {
    for (final entry in _phonemeFiles.entries) {
      if (!entry.value.endsWith('.wav')) continue;
      try {
        final length = _wavLength(
          await rootBundle.load('assets/${entry.value}'),
        );
        if (length != null) _phonemeLengths[entry.key] = length;
      } catch (_) {}
    }
  }

  Future<void> _init() async {
    try {
      // Recordings dropped into assets/voice/ and assets/phonemes/ replace
      // the device voice automatically.
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      for (final path in manifest.listAssets()) {
        final file = path.split('/').last;
        final dot = file.lastIndexOf('.');
        if (dot < 0) continue;
        final name = file.substring(0, dot);
        final ext = file.substring(dot + 1);
        if (ext != 'mp3' && ext != 'wav' && ext != 'm4a') continue;
        final relative = path.substring('assets/'.length);
        if (path.startsWith('assets/voice/')) _voiceClips[name] = relative;
        if (path.startsWith('assets/voice_studio/')) {
          _studioClips[name] = relative;
        }
        if (path.startsWith('assets/phonemes/short/')) {
          _phonemeShortFiles[name] = relative;
        } else if (path.startsWith('assets/phonemes/') &&
            !path.substring('assets/phonemes/'.length).contains('/')) {
          // Only the letter sounds themselves, never a file in another
          // folder under phonemes/ (an old 5-second "a a a a a" once
          // replaced the plain sound that way).
          _phonemeFiles[name] = relative;
        }
      }
      await _readLengths();
    } catch (_) {}
    try {
      // Effects must not cut the voice off, and the other way round.
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(
          focus: AudioContextConfigFocus.mixWithOthers,
        ).build(),
      );
    } catch (_) {}
  }

  Future<void> _setUpDeviceVoice() async {
    try {
      await _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [
        IosTextToSpeechAudioCategoryOptions.mixWithOthers,
      ]);
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.42);
      await _tts.setPitch(1.15);
      await _tts.awaitSpeakCompletion(true);
    } catch (_) {
      // No speech engine available. The game still works without a voice.
    }
  }

  /// Bumped by every new line of speech: an older line that has not started
  /// yet sees the change and stays silent.
  int _line = 0;

  /// Lines start one at a time, in the order they were asked for. Each start
  /// (stop the last line, then play) finishes before the next begins, so a
  /// slow start can never land on top of a newer line or be cut by a stale
  /// stop.
  Future<void> _turn = Future<void>.value();

  Future<T> _inTurn<T>(Future<T> Function() step) {
    final result = _turn
        .then((_) => step())
        .timeout(const Duration(seconds: 5));
    // A start that hangs must not hold up every line after it.
    _turn = result.then((_) {}, onError: (_) {});
    return result;
  }

  /// Completes when the line being said ends or is cut off.
  Completer<void>? _ending;
  StreamSubscription<void>? _clipDone;

  /// Stops whatever is being said, recorded or spoken by the device.
  Future<void> _hushNow() async {
    await _clipDone?.cancel();
    _clipDone = null;
    final ending = _ending;
    _ending = null;
    if (ending != null && !ending.isCompleted) ending.complete();
    try {
      await _voicePlayer?.stop();
    } catch (_) {}
    try {
      await _tts.stop();
    } catch (_) {}
  }

  @override
  Future<void> speak(String text, {String? clip}) async {
    if (!enabled) return;
    final line = ++_line;
    await _ready;
    final key = clip ?? voiceKey(text);
    final source = _voiceClips[key] ?? (studioVoice ? _studioClips[key] : null);
    if (source != null && await _playClip(source, line)) return;
    await _speakWithDevice(text, line);
  }

  @override
  Future<void> letterSound(
    String key, {
    bool short = false,
    int variant = 0,
  }) async {
    if (key.isEmpty || !enabled) return;
    final line = ++_line;
    await _ready;
    final k = key.toLowerCase();
    final clip =
        (short
            ? (variant > 0 ? _phonemeShortFiles['${k}_$variant'] : null) ??
                  _phonemeShortFiles[k]
            : null) ??
        _phonemeFiles[k];
    // Completes when the clip ends, so the caller can repeat it in rhythm.
    // A letter sound is only ever its recording: the device's voice would
    // say "buh" or "thuh", so if a clip cannot play there is silence.
    if (clip != null) await _playClip(clip, line);
  }

  /// One voice at a time: everything said (words, sentences, letter sounds,
  /// instructions) goes through this one player, after stopping whatever was
  /// being said before. Completes when the clip ends or is cut off by the
  /// next line. False if it could not play.
  Future<bool> _playClip(String source, int line) async {
    Completer<void>? ending;
    try {
      ending = await _inTurn(() async {
        if (line != _line) return null; // a newer line took over
        await _hushNow();
        final player = _voicePlayer ??= AudioPlayer();
        final ended = _ending = Completer<void>();
        _clipDone = player.onPlayerComplete.listen((_) {
          if (!ended.isCompleted) ended.complete();
        });
        await player.play(AssetSource(source));
        return ended;
      });
    } catch (_) {
      return false;
    }
    await ending?.future.timeout(const Duration(seconds: 12), onTimeout: () {});
    return true;
  }

  Future<void> _speakWithDevice(String text, int line) async {
    try {
      final ending = await _inTurn(() async {
        if (line != _line) return null;
        await _hushNow();
        final ended = _ending = Completer<void>();
        unawaited(
          _tts.speak(text).then((_) {}, onError: (_) {}).whenComplete(() {
            if (!ended.isCompleted) ended.complete();
          }),
        );
        return ended;
      });
      await ending?.future.timeout(
        const Duration(seconds: 12),
        onTimeout: () {},
      );
    } catch (_) {}
  }

  @override
  Future<void> sfx(String name, {double volume = 0.6}) async {
    if (!enabled) return;
    await _ready;
    try {
      final player = _players[name] ??= AudioPlayer();
      await player.stop();
      await player.play(AssetSource(sfxSource(name)), volume: volume);
    } catch (_) {}
  }

  @override
  Future<void> stopSfx(String name) async {
    try {
      await _players[name]?.stop();
    } catch (_) {}
  }

  @override
  Future<void> stop() async {
    _line++;
    try {
      await _inTurn(_hushNow);
    } catch (_) {}
  }

  @override
  void dispose() {
    stop();
    _voicePlayer?.dispose();
    for (final p in _players.values) {
      p.dispose();
    }
  }
}
