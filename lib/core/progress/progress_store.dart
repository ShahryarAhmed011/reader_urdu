import 'package:shared_preferences/shared_preferences.dart';

import '../age_plan.dart';

/// Local progress and settings. No account, no personal data.
class ProgressStore {
  ProgressStore(this._prefs);

  final SharedPreferences _prefs;

  static const _completedKey = 'completed_words';
  static const _soundKey = 'sound_enabled';

  Set<String> get completed =>
      (_prefs.getStringList(_completedKey) ?? const []).toSet();

  Future<void> saveCompleted(Set<String> ids) =>
      _prefs.setStringList(_completedKey, ids.toList()..sort());

  bool get soundEnabled => _prefs.getBool(_soundKey) ?? true;

  Future<void> saveSoundEnabled(bool value) => _prefs.setBool(_soundKey, value);

  /// False until a grown-up has answered the first-launch age question.
  bool get ageChosen =>
      _prefs.containsKey('player_age') || _prefs.containsKey('easy_mode');

  /// The player's age, 2 to 6. Before ages were asked one by one, the
  /// choice was "2 to 3" (easy play) or "4 to 5": those become 3 and 5.
  int get playerAge {
    final age = _prefs.getInt('player_age');
    if (age != null) return age.clamp(youngestAge, oldestAge);
    final easy = _prefs.getBool('easy_mode');
    if (easy == null) return defaultAge;
    return easy ? 3 : 5;
  }

  /// Saves the age, and easy play with it.
  Future<void> savePlayerAge(int age) async {
    await _prefs.setInt('player_age', age);
    await _prefs.setBool('easy_mode', easyForAge(age));
  }

  /// Whether the intro has played once already.
  bool get introSeen => _prefs.getBool('intro_seen') ?? false;

  Future<void> saveIntroSeen() => _prefs.setBool('intro_seen', true);

  /// Play the intro at every start (the default), not only the first.
  bool get introEveryTime => _prefs.getBool('intro_every_time') ?? true;

  Future<void> saveIntroEveryTime(bool value) =>
      _prefs.setBool('intro_every_time', value);

  /// The studio voice recordings (default) or the device's own voice.
  bool get studioVoice => _prefs.getBool('studio_voice') ?? true;

  Future<void> saveStudioVoice(bool value) =>
      _prefs.setBool('studio_voice', value);
}
