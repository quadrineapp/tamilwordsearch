import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Short effects. Silent until [init] runs, so tests need no audio plugin.
class Sounds {
  static final Map<String, AudioPlayer> _players = {};
  static bool _ready = false;
  static bool muted = false;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    muted = prefs.getBool('muted') ?? false;
    // Ambient mixes with the player's own music and obeys the silent switch.
    await AudioPlayer.global.setAudioContext(
      AudioContext(
        iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
        android: const AudioContextAndroid(audioFocus: AndroidAudioFocus.none),
      ),
    );
    _ready = true;
  }

  static Future<void> toggle() async {
    muted = !muted;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('muted', muted);
  }

  static Future<void> play(String name) async {
    if (!_ready || muted) return;
    final player = _players.putIfAbsent(name, AudioPlayer.new);
    await player.stop();
    await player.play(AssetSource('sounds/$name.wav'));
  }
}
