import 'package:flutter/material.dart';

import 'lang.dart';
import 'mascot.dart';
import 'progress.dart';
import 'settings.dart';
import 'theme_screen.dart';
import 'ui.dart';
import 'word_list.dart';

/// The title screen.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _stars = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await Lang.load();
    final progress = await Progress.load();
    if (!mounted) return;
    setState(() {
      _stars = kCategories.fold(0, (n, c) => n + progress.themeStars(c.id));
    });
  }

  Future<void> _play() async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ThemeScreen()));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Scenery(
        sky: const Color(0xFF4FA8FF),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Capsule(icon: '⭐', text: '$_stars'),
                    const Spacer(),
                    RoundButton(
                      key: const Key('settings'),
                      label: tr('அமைப்புகள்', 'Settings'),
                      color: const Color(0xFF9B5DE5),
                      icon: Icons.settings,
                      onTap: () => showSettings(context, () {
                        if (mounted) setState(() {});
                      }),
                    ),
                  ],
                ),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(width: 370, child: _title()),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _title() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        OutlinedText(tr('தமிழ்', 'Tamil'), size: 46),
        OutlinedText(
          tr('சொல் தேடல்', 'Word Search'),
          size: 54,
          color: const Color(0xFFFFD93D),
        ),
        const SizedBox(height: 30),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Mascot(kind: MascotKind.parrot, size: 112),
            Mascot(kind: MascotKind.elephant, size: 140, mood: Mood.happy),
            Mascot(kind: MascotKind.peacock, size: 112),
          ],
        ),
        const SizedBox(height: 36),
        Looping(
          period: const Duration(milliseconds: 1200),
          builder: (context, t, child) => Transform.scale(
            scale: 1 + 0.05 * (1 - (2 * t - 1).abs()),
            child: child,
          ),
          child: GameButton(
            key: const Key('play'),
            color: const Color(0xFF22B573),
            radius: 50,
            padding: const EdgeInsets.symmetric(horizontal: 46, vertical: 12),
            onTap: _play,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                const Icon(Icons.play_arrow_rounded, size: 44),
                Text(
                  tr('விளையாடு', 'Play'),
                  style: const TextStyle(fontSize: 28),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
