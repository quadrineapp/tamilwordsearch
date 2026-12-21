// Levels, stars and best scores, kept on the device.
import 'package:shared_preferences/shared_preferences.dart';

import 'puzzle.dart';

const int kLevelCount = 10;

/// Levels get harder: 1-3 easy, 4-7 medium, 8-10 hard.
Difficulty difficultyFor(int level) => level <= 3
    ? Difficulty.easy
    : level <= 7
    ? Difficulty.medium
    : Difficulty.hard;

/// Three stars for a quick solve; a hint costs one. Finishing always earns one.
int starsFor({required int seconds, required int words, required int hints}) {
  final base = seconds <= words * 20
      ? 3
      : seconds <= words * 40
      ? 2
      : 1;
  return (base - (hints > 0 ? 1 : 0)).clamp(1, 3);
}

class Progress {
  Progress(this._prefs);

  final SharedPreferences _prefs;

  static Future<Progress> load() async =>
      Progress(await SharedPreferences.getInstance());

  int stars(String theme, int level) =>
      _prefs.getInt('stars_${theme}_$level') ?? 0;

  int best(String theme, int level) =>
      _prefs.getInt('score_${theme}_$level') ?? 0;

  bool unlocked(String theme, int level) =>
      level == 1 || stars(theme, level - 1) > 0;

  int themeStars(String theme) =>
      [for (var l = 1; l <= kLevelCount; l++) stars(theme, l)]
          .fold(0, (a, b) => a + b);

  /// Keeps the better of this result and any earlier one.
  Future<void> record(String theme, int level, int stars_, int score) async {
    if (stars_ > stars(theme, level)) {
      await _prefs.setInt('stars_${theme}_$level', stars_);
    }
    if (score > best(theme, level)) {
      await _prefs.setInt('score_${theme}_$level', score);
    }
  }
}
