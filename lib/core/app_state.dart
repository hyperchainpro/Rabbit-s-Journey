import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How many challenges exist across the five worlds.
const int kLevelCount = 50;

/// Challenges in each world. Five worlds of ten levels each.
const int kLevelsPerWorld = 10;

/// Number of worlds (seasons) in the adventure.
const int kWorldCount = kLevelCount ~/ kLevelsPerWorld;

/// Index of the final, secret challenge.
const int kBonusLevelIndex = kLevelCount - 1;

enum GameLanguage {
  system,
  indonesian,
  english;

  Locale? get locale => switch (this) {
        GameLanguage.system => null,
        GameLanguage.indonesian => const Locale('id'),
        GameLanguage.english => const Locale('en'),
      };
}

@immutable
class GameSettings {
  const GameSettings({
    this.soundOn = true,
    this.musicOn = true,
    this.vibrationOn = true,
    this.highContrast = false,
    this.reduceMotion = false,
    this.uiScale = 1.0,
    this.language = GameLanguage.system,
  });

  final bool soundOn;
  final bool musicOn;
  final bool vibrationOn;
  final bool highContrast;
  final bool reduceMotion;
  final double uiScale;
  final GameLanguage language;

  GameSettings copyWith({
    bool? soundOn,
    bool? musicOn,
    bool? vibrationOn,
    bool? highContrast,
    bool? reduceMotion,
    double? uiScale,
    GameLanguage? language,
  }) {
    return GameSettings(
      soundOn: soundOn ?? this.soundOn,
      musicOn: musicOn ?? this.musicOn,
      vibrationOn: vibrationOn ?? this.vibrationOn,
      highContrast: highContrast ?? this.highContrast,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      uiScale: uiScale ?? this.uiScale,
      language: language ?? this.language,
    );
  }
}

/// App-wide state: user settings plus the saved single-player progress.
class AppState extends ChangeNotifier {
  AppState._(this._prefs, this._settings, this._bestScores, this._stars);

  final SharedPreferences _prefs;
  GameSettings _settings;
  final List<int> _bestScores;
  final List<int> _stars;

  static Future<AppState> load() async {
    final prefs = await SharedPreferences.getInstance();
    final best = List<int>.generate(
      kLevelCount,
      (i) => prefs.getInt('progress.best.$i') ?? 0,
    );
    final stars = List<int>.generate(
      kLevelCount,
      (i) => prefs.getInt('progress.stars.$i') ?? 0,
    );
    final rawLanguage = prefs.getInt('setting.language') ?? 0;
    final settings = GameSettings(
      soundOn: prefs.getBool('setting.sound') ?? true,
      musicOn: prefs.getBool('setting.music') ?? true,
      vibrationOn: prefs.getBool('setting.vibration') ?? true,
      highContrast: prefs.getBool('setting.contrast') ?? false,
      reduceMotion: prefs.getBool('setting.motion') ?? false,
      uiScale: prefs.getDouble('setting.uiScale') ?? 1.0,
      language: rawLanguage >= 0 && rawLanguage < GameLanguage.values.length
          ? GameLanguage.values[rawLanguage]
          : GameLanguage.system,
    );
    return AppState._(prefs, settings, best, stars);
  }

  GameSettings get settings => _settings;
  bool get soundOn => _settings.soundOn;
  bool get musicOn => _settings.musicOn;
  bool get vibrationOn => _settings.vibrationOn;
  bool get highContrast => _settings.highContrast;
  bool get reduceMotion => _settings.reduceMotion;

  int bestScore(int levelIndex) => _bestScores[levelIndex];
  int starsFor(int levelIndex) => _stars[levelIndex];

  int get totalStars => _stars.fold(0, (a, b) => a + b);

  int get completedLevels => _stars.where((s) => s > 0).length;

  /// Level 0 is always open and every later level unlocks once the previous
  /// one has been finished, world after world.
  bool isUnlocked(int levelIndex) {
    if (levelIndex <= 0) return true;
    return starsFor(levelIndex - 1) > 0;
  }

  /// Stars collected inside one world, used by the world selector.
  int starsInWorld(int world) {
    var total = 0;
    for (var i = world * kLevelsPerWorld;
        i < (world + 1) * kLevelsPerWorld;
        i++) {
      total += _stars[i];
    }
    return total;
  }

  /// The first level that still has no stars, used by the "Play" button.
  int get nextLevelIndex {
    for (var i = 0; i < kLevelCount; i++) {
      if (isUnlocked(i) && starsFor(i) == 0) return i;
    }
    return 0;
  }

  Future<void> updateSettings(GameSettings next) async {
    _settings = next;
    await Future.wait([
      _prefs.setBool('setting.sound', next.soundOn),
      _prefs.setBool('setting.music', next.musicOn),
      _prefs.setBool('setting.vibration', next.vibrationOn),
      _prefs.setBool('setting.contrast', next.highContrast),
      _prefs.setBool('setting.motion', next.reduceMotion),
      _prefs.setDouble('setting.uiScale', next.uiScale),
      _prefs.setInt('setting.language', next.language.index),
    ]);
    notifyListeners();
  }

  Future<void> recordResult({
    required int levelIndex,
    required int score,
    required int stars,
  }) async {
    if (score > _bestScores[levelIndex]) {
      _bestScores[levelIndex] = score;
      await _prefs.setInt('progress.best.$levelIndex', score);
    }
    if (stars > _stars[levelIndex]) {
      _stars[levelIndex] = stars;
      await _prefs.setInt('progress.stars.$levelIndex', stars);
    }
    notifyListeners();
  }

  Future<void> resetProgress() async {
    for (var i = 0; i < kLevelCount; i++) {
      _bestScores[i] = 0;
      _stars[i] = 0;
      await _prefs.remove('progress.best.$i');
      await _prefs.remove('progress.stars.$i');
    }
    notifyListeners();
  }
}

/// Makes [AppState] available anywhere below it in the widget tree.
class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'AppStateScope is missing from the widget tree.');
    return scope!.notifier!;
  }
}
