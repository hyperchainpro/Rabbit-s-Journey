import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'app_state.dart';

const Map<String, String> _en = <String, String>{
  'appTitle': "Rabbit's Journey",
  'tagline': 'A cozy climb home through five worlds',
  'play': 'Play',
  'levelSelect': 'Levels',
  'settings': 'Settings',
  'back': 'Back',
  'level': 'Level',
  'secretLevel': 'Secret',
  'locked': 'Locked',
  'bestScore': 'Best',
  'totalStars': 'Stars',
  'score': 'Score',
  'time': 'Time',
  'carrots': 'Carrots',
  'crystals': 'Crystals',
  'hearts': 'Hearts',
  'pause': 'Pause',
  'paused': 'Paused',
  'resume': 'Resume',
  'restart': 'Restart',
  'quit': 'Main menu',
  'levelComplete': 'Home at last!',
  'gameOver': 'Out of hearts',
  'victory': 'All paths home found!',
  'yourScore': 'Your score',
  'timeBonus': 'Time bonus',
  'collectBonus': 'Collect bonus',
  'comboBonus': 'Combo bonus',
  'nextLevel': 'Next level',
  'retry': 'Try again',
  'backToLevels': 'Level map',
  'sound': 'Sound effects',
  'music': 'Music',
  'vibration': 'Vibration',
  'howToPlay': 'How to play',
  'howMove': 'Left thumbstick — slide to walk, push further to run.',
  'howJump': 'Right jump button — tap to hop, hold to jump higher.',
  'howDoubleJump': 'Tap jump again in mid-air for a double jump.',
  'howDash': 'Amber bolt — a quick dash that smashes wooden crates.',
  'howGoal': 'Collect carrots until the RUMAH gate glows, then walk in.',
  'howStars': 'One star for finishing, two at 60% carrots, three at 90%.',
  'howCheckpoint': 'Touch a checkpoint flag to restart from there after a fall.',
  'language': 'Language',
  'languageSystem': 'Follow device',
  'languageId': 'Bahasa Indonesia',
  'languageEn': 'English',
  'highContrast': 'High contrast colours',
  'reduceMotion': 'Reduce motion',
  'uiScale': 'UI size',
  'accessibility': 'Accessibility',
  'audioAndFeedback': 'Audio & feedback',
  'resetProgress': 'Reset progress',
  'resetConfirm': 'Erase every star and best score?',
  'cancel': 'Cancel',
  'erase': 'Erase',
  'needMoreCarrots': 'The gate needs more carrots',
  'bonusLocked': 'Finish all five worlds to open the secret nest',
  'levelLockedHint': 'Earn a star in the previous level first',
  'needCarrotsShort': 'Need',
  'moveHint': 'Move',
  'jumpHint': 'Jump',
  'dashHint': 'Dash',
  'doubleJumpUnlocked': 'Double jump unlocked',
  'dashUnlocked': 'Dash unlocked',
  'checkpointReached': 'Checkpoint saved',
  'powerSpeed': 'Speed boost',
  'powerShield': 'Shield',
  'powerMagnet': 'Magnet',
  'starGoal1': 'Reach the gate',
  'starGoal2': 'Collect 60% of carrots',
  'starGoal3': 'Collect 90% of carrots',
  'tapToStart': 'Tap to start',
  'newBest': 'New best score!',
  'world0': 'Misty Forest',
  'world1': 'Sunset Hills',
  'world2': 'Frost Hollow',
  'world3': 'Moon Valley',
  'world4': 'Star Nest',
  'challengeProgress': 'Adventure progress',
  'stage': 'Stage',
  'world': 'World',
  'continueAdventure': 'Continue',
};

const Map<String, String> _id = <String, String>{
  'appTitle': 'Petualangan Kelinci',
  'tagline': 'Perjalanan pulang melewati lima dunia',
  'play': 'Main',
  'levelSelect': 'Level',
  'settings': 'Pengaturan',
  'back': 'Kembali',
  'level': 'Level',
  'secretLevel': 'Rahasia',
  'locked': 'Terkunci',
  'bestScore': 'Terbaik',
  'totalStars': 'Bintang',
  'score': 'Skor',
  'time': 'Waktu',
  'carrots': 'Wortel',
  'crystals': 'Kristal',
  'hearts': 'Nyawa',
  'pause': 'Jeda',
  'paused': 'Jeda',
  'resume': 'Lanjut',
  'restart': 'Ulangi',
  'quit': 'Menu utama',
  'levelComplete': 'Akhirnya sampai rumah!',
  'gameOver': 'Nyawa habis',
  'victory': 'Semua jalan pulang ditemukan!',
  'yourScore': 'Skormu',
  'timeBonus': 'Bonus waktu',
  'collectBonus': 'Bonus koleksi',
  'comboBonus': 'Bonus kombo',
  'nextLevel': 'Level berikutnya',
  'retry': 'Coba lagi',
  'backToLevels': 'Peta level',
  'sound': 'Efek suara',
  'music': 'Musik',
  'vibration': 'Getar',
  'howToPlay': 'Cara bermain',
  'howMove': 'Joystick kiri — geser untuk berjalan, dorong lebih jauh untuk berlari.',
  'howJump': 'Tombol lompat kanan — ketuk untuk melompat, tahan agar lebih tinggi.',
  'howDoubleJump': 'Ketuk lompat sekali lagi di udara untuk lompat ganda.',
  'howDash': 'Bolt kuning — dash cepat yang juga menghancurkan peti kayu.',
  'howGoal': 'Kumpulkan wortel sampai gerbang RUMAH menyala, lalu masuk.',
  'howStars': 'Satu bintang cukup sampai gerbang, dua di 60% wortel, tiga di 90%.',
  'howCheckpoint': 'Sentuh bendera checkpoint agar bisa mulai dari sana setelah jatuh.',
  'language': 'Bahasa',
  'languageSystem': 'Ikuti perangkat',
  'languageId': 'Bahasa Indonesia',
  'languageEn': 'English',
  'highContrast': 'Warna kontras tinggi',
  'reduceMotion': 'Kurangi gerakan',
  'uiScale': 'Ukuran UI',
  'accessibility': 'Aksesibilitas',
  'audioAndFeedback': 'Audio & umpan balik',
  'resetProgress': 'Hapus progres',
  'resetConfirm': 'Hapus semua bintang dan skor terbaik?',
  'cancel': 'Batal',
  'erase': 'Hapus',
  'needMoreCarrots': 'Gerbang butuh lebih banyak wortel',
  'bonusLocked': 'Selesaikan kelima dunia untuk membuka sarang rahasia',
  'levelLockedHint': 'Dapatkan bintang di level sebelumnya dulu',
  'needCarrotsShort': 'Butuh',
  'moveHint': 'Gerak',
  'jumpHint': 'Lompat',
  'dashHint': 'Dash',
  'doubleJumpUnlocked': 'Lompat ganda terbuka',
  'dashUnlocked': 'Dash terbuka',
  'checkpointReached': 'Checkpoint tersimpan',
  'powerSpeed': 'Kecepatan',
  'powerShield': 'Perisai',
  'powerMagnet': 'Magnet',
  'starGoal1': 'Capai gerbang',
  'starGoal2': 'Kumpulkan 60% wortel',
  'starGoal3': 'Kumpulkan 90% wortel',
  'tapToStart': 'Ketuk untuk mulai',
  'newBest': 'Skor terbaik baru!',
  'world0': 'Hutan Embun',
  'world1': 'Bukit Senja',
  'world2': 'Lembah Salju',
  'world3': 'Lembah Bulan',
  'world4': 'Sarang Bintang',
  'challengeProgress': 'Progres petualangan',
  'stage': 'Tahap',
  'world': 'Dunia',
  'continueAdventure': 'Lanjutkan',
};

/// All player-facing text, resolved for the active locale.
class AppStrings {
  const AppStrings._(this.locale, this._values);

  final Locale locale;
  final Map<String, String> _values;

  static AppStrings forLocale(Locale locale) {
    if (locale.languageCode == 'id') {
      return const AppStrings._(Locale('id'), _id);
    }
    return const AppStrings._(Locale('en'), _en);
  }

  static const LocalizationsDelegate<AppStrings> delegate =
      _AppStringsDelegate();

  static AppStrings of(BuildContext context) {
    final strings = Localizations.of<AppStrings>(context, AppStrings);
    if (strings != null) return strings;
    final locale = Localizations.maybeLocaleOf(context) ?? const Locale('en');
    return AppStrings.forLocale(locale);
  }

  String _get(String key) => _values[key] ?? _en[key] ?? key;

  String get appTitle => _get('appTitle');
  String get tagline => _get('tagline');
  String get play => _get('play');
  String get levelSelect => _get('levelSelect');
  String get settings => _get('settings');
  String get back => _get('back');
  String get level => _get('level');
  String get secretLevel => _get('secretLevel');
  String get locked => _get('locked');
  String get bestScore => _get('bestScore');
  String get totalStars => _get('totalStars');
  String get score => _get('score');
  String get time => _get('time');
  String get carrots => _get('carrots');
  String get crystals => _get('crystals');
  String get hearts => _get('hearts');
  String get pause => _get('pause');
  String get paused => _get('paused');
  String get resume => _get('resume');
  String get restart => _get('restart');
  String get quit => _get('quit');
  String get levelComplete => _get('levelComplete');
  String get gameOver => _get('gameOver');
  String get victory => _get('victory');
  String get yourScore => _get('yourScore');
  String get timeBonus => _get('timeBonus');
  String get collectBonus => _get('collectBonus');
  String get comboBonus => _get('comboBonus');
  String get nextLevel => _get('nextLevel');
  String get retry => _get('retry');
  String get backToLevels => _get('backToLevels');
  String get sound => _get('sound');
  String get music => _get('music');
  String get vibration => _get('vibration');
  String get howToPlay => _get('howToPlay');
  String get howMove => _get('howMove');
  String get howJump => _get('howJump');
  String get howDoubleJump => _get('howDoubleJump');
  String get howDash => _get('howDash');
  String get howGoal => _get('howGoal');
  String get howStars => _get('howStars');
  String get howCheckpoint => _get('howCheckpoint');
  String get language => _get('language');
  String get languageSystem => _get('languageSystem');
  String get languageId => _get('languageId');
  String get languageEn => _get('languageEn');
  String get highContrast => _get('highContrast');
  String get reduceMotion => _get('reduceMotion');
  String get uiScale => _get('uiScale');
  String get accessibility => _get('accessibility');
  String get audioAndFeedback => _get('audioAndFeedback');
  String get resetProgress => _get('resetProgress');
  String get resetConfirm => _get('resetConfirm');
  String get cancel => _get('cancel');
  String get erase => _get('erase');
  String get needMoreCarrots => _get('needMoreCarrots');
  String get bonusLocked => _get('bonusLocked');
  String get levelLockedHint => _get('levelLockedHint');
  String get needCarrotsShort => _get('needCarrotsShort');
  String get moveHint => _get('moveHint');
  String get jumpHint => _get('jumpHint');
  String get dashHint => _get('dashHint');
  String get doubleJumpUnlocked => _get('doubleJumpUnlocked');
  String get dashUnlocked => _get('dashUnlocked');
  String get checkpointReached => _get('checkpointReached');
  String get powerSpeed => _get('powerSpeed');
  String get powerShield => _get('powerShield');
  String get powerMagnet => _get('powerMagnet');
  String get starGoal1 => _get('starGoal1');
  String get starGoal2 => _get('starGoal2');
  String get starGoal3 => _get('starGoal3');
  String get tapToStart => _get('tapToStart');
  String get newBest => _get('newBest');

  String get doubleJumpUnlockedLabel => _get('doubleJumpUnlocked');

  /// Localised name of one of the five worlds.
  String worldName(int world) => _get('world${world.clamp(0, 4)}');

  /// "Misty Forest 3" — the world name plus the stage inside that world.
  String levelName(int levelIndex) {
    final world = levelIndex ~/ kLevelsPerWorld;
    return '${worldName(world)} ${levelIndex % kLevelsPerWorld + 1}';
  }

  String get challengeProgress => _get('challengeProgress');
  String get stage => _get('stage');
  String get world => _get('world');
  String get continueAdventure => _get('continueAdventure');
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'en' || locale.languageCode == 'id';

  @override
  Future<AppStrings> load(Locale locale) =>
      SynchronousFuture<AppStrings>(AppStrings.forLocale(locale));

  @override
  bool shouldReload(_AppStringsDelegate old) => false;
}
