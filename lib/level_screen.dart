import 'dart:math';

import 'package:flutter/material.dart';

import 'colors.dart';
import 'game_screen.dart';
import 'lang.dart';
import 'mascot.dart';
import 'progress.dart';
import 'ui.dart';
import 'word_list.dart';

const double _step = 112;

/// Where each level sits across the map, from -1 (left) to 1 (right).
double _sway(int level) => sin((level - 1) * pi / 2.4) * 0.65;

/// A map of one world: level 1 at the bottom, the last at the top.
class LevelScreen extends StatefulWidget {
  const LevelScreen({
    super.key,
    required this.category,
    required this.color,
    required this.mascot,
  });

  final WordCategory category;
  final Color color;
  final MascotKind mascot;

  @override
  State<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends State<LevelScreen> {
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

  Future<void> _play(int level) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          category: widget.category,
          level: level,
          color: widget.color,
          mascot: widget.mascot,
        ),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progress;
    return Scaffold(
      body: Scenery(
        sky: widget.color,
        child: SafeArea(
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
                    Expanded(
                      child: Ribbon(
                        '${widget.category.emoji} '
                        '${themeName(widget.category.id, widget.category.name)}',
                      ),
                    ),
                    const SizedBox(width: 52),
                  ],
                ),
              ),
              Expanded(
                child: progress == null
                    ? const SizedBox()
                    : SingleChildScrollView(
                        // Start at the bottom, where the journey begins.
                        reverse: true,
                        child: _map(progress),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _map(Progress progress) {
    final id = widget.category.id;
    var current = 1;
    for (var l = 1; l <= kLevelCount; l++) {
      if (progress.unlocked(id, l)) current = l;
    }
    const height = kLevelCount * _step + 60;
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = min(constraints.maxWidth, 460.0);
          final left = (constraints.maxWidth - width) / 2;
          Offset spot(int level) => Offset(
            left + width / 2 + _sway(level) * width / 2,
            height - 60 - (level - 1) * _step,
          );
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _Trail([
                    for (var l = 1; l <= kLevelCount; l++) spot(l),
                  ]),
                ),
              ),
              for (var level = 1; level <= kLevelCount; level++)
                Positioned(
                  left: spot(level).dx - 50,
                  top: spot(level).dy - 44,
                  width: 100,
                  child: _node(progress, level),
                ),
              // The mascot waits beside the level to play next.
              Positioned(
                left: spot(current).dx + (_sway(current) > 0 ? -122 : 44),
                top: spot(current).dy - 46,
                child: IgnorePointer(
                  child: Mascot(
                    kind: widget.mascot,
                    mood: Mood.happy,
                    size: 78,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _node(Progress progress, int level) {
    final open = progress.unlocked(widget.category.id, level);
    final stars = progress.stars(widget.category.id, level);
    return Column(
      children: [
        GameButton(
          key: Key('level_$level'),
          color: open ? kCandy[level % kCandy.length] : const Color(0xFF8A93A6),
          radius: 40,
          padding: EdgeInsets.zero,
          onTap: open ? () => _play(level) : null,
          child: SizedBox.square(
            dimension: 66,
            child: Center(
              child: open
                  ? OutlinedText('$level', size: 28)
                  : const Icon(Icons.lock_rounded, size: 30),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 3; i++)
              Icon(
                Icons.star_rounded,
                size: 24,
                color: i < stars ? const Color(0xFFFFC400) : Colors.black26,
              ),
          ],
        ),
      ],
    );
  }
}

/// The dotted footpath joining the levels.
class _Trail extends CustomPainter {
  _Trail(this.points);

  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      final mid = (a.dy + b.dy) / 2;
      path.cubicTo(a.dx, mid, b.dx, mid, b.dx, b.dy);
    }
    final dot = Paint()..color = const Color(0xFFFFF3D6);
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 22) {
        canvas.drawCircle(metric.getTangentForOffset(d)!.position, 7, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_Trail old) => true;
}
