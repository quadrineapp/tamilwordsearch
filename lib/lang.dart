// The interface language. The board and the words to find are always Tamil.
import 'package:shared_preferences/shared_preferences.dart';

class Lang {
  static bool english = false;

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    english = prefs.getBool('english') ?? false;
  }

  static Future<void> toggle() async {
    english = !english;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('english', english);
  }
}

/// Picks the wording for the current language.
String tr(String ta, String en) => Lang.english ? en : ta;

const _themesInEnglish = {
  'fruits': 'Fruits',
  'nature': 'Nature',
  'animals': 'Animals',
  'food': 'Food',
  'body': 'Body',
  'colors': 'Colours',
  'family': 'Family',
  'general': 'General',
  'vegetables': 'Vegetables',
  'vehicles': 'Vehicles',
  'school': 'School',
  'places': 'Places',
  'work': 'Jobs',
  'festivals': 'Festivals',
  'time': 'Time',
  'actions': 'Actions',
};

String themeName(String id, String tamil) =>
    tr(tamil, _themesInEnglish[id] ?? tamil);
