import 'package:flutter/material.dart';

import 'colors.dart';
import 'level_screen.dart';
import 'lang.dart';
import 'mascot.dart';
import 'progress.dart';
import 'ui.dart';
import 'word_list.dart';

/// Each theme is a world to travel through.
class ThemeScreen extends StatefulWidget {
  const ThemeScreen({super.key});

  @override
  State<ThemeScreen> createState() => _ThemeScreenState();
}

class _ThemeScreenState extends State<ThemeScreen> {
  Progress? _progress;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final progress = await Progress.load();
    if (mounted) setState(() => _progress = progress);
  }

  Future<void> _open(int index) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LevelScreen(
          category: kCategories[index],
          color: kCandy[index % kCandy.length],
          mascot: MascotKind.values[index % MascotKind.values.length],
        ),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Scenery(
        sky: const Color(0xFF7B4DFF),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Row(
                  spacing: 10,
                  children: [
                    RoundButton(
                      label: tr('பின்', 'Back'),
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.pop(context),
                    ),
                    Expanded(child: Ribbon(tr('உலகங்கள்', 'Worlds'))),
                    const SizedBox(width: 52),
                  ],
                ),
              ),
              Expanded(
                child: GridView.extent(
                  padding: const EdgeInsets.all(16),
                  maxCrossAxisExtent: 210,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  children: [
                    for (final (i, category) in kCategories.indexed)
                      GameButton(
                        color: kCandy[i % kCandy.length],
                        radius: 28,
                        padding: const EdgeInsets.all(8),
                        onTap: () => _open(i),
                        child: Column(
                          children: [
                            Expanded(
                              child: FittedBox(
                                child: Text(
                                  category.emoji,
                                  style: const TextStyle(shadows: []),
                                ),
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: OutlinedText(
                                themeName(category.id, category.name),
                                size: 19,
                              ),
                            ),
                            Text(
                              '⭐ ${_progress?.themeStars(category.id) ?? 0} / ${kLevelCount * 3}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
