// Pieces that only the play screen uses.
import 'dart:math';

import 'package:flutter/material.dart';

import 'colors.dart';
import 'puzzle.dart';
import 'ui.dart';

/// One letter on the board: plain cream, dark while being traced and gold once
/// it belongs to a found word.
class Jewel extends StatelessWidget {
  const Jewel({
    super.key,
    required this.letter,
    required this.cell,
    required this.selected,
    required this.found,
    required this.hinted,
  });

  final String letter;
  final double cell;
  final bool selected;
  final bool found;
  final bool hinted;

  @override
  Widget build(BuildContext context) {
    final base = selected
        ? kInk
        : found
        ? const Color(0xFFFFC21C)
        : const Color(0xFFFFF4DC);

    Widget gem = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: EdgeInsets.all(cell * 0.04),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(cell * 0.3),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.45, 1],
          colors: [tint(base, selected ? 0.15 : 0.45), base, shade(base, 0.06)],
        ),
        border: hinted
            ? Border.all(color: const Color(0xFFFF8A00), width: cell * 0.09)
            : null,
        boxShadow: [
          if (selected || hinted)
            BoxShadow(color: const Color(0xFFFF8A00), blurRadius: cell * 0.3),
          BoxShadow(color: shade(base, 0.45), offset: Offset(0, cell * 0.06)),
        ],
      ),
      child: Center(
        // One size for all; only very wide letters shrink.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            letter,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: cell * 0.42,
              fontWeight: FontWeight.bold,
              color: selected ? Colors.white : kInk,
            ),
          ),
        ),
      ),
    );

    if (hinted) {
      gem = Looping(
        period: const Duration(milliseconds: 900),
        builder: (context, t, child) =>
            Transform.scale(scale: 1 + 0.1 * sin(t * pi), child: child),
        child: gem,
      );
    }
    return AnimatedScale(
      scale: selected ? 1.1 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutBack,
      child: gem,
    );
  }
}

/// The glowing line drawn over the letters being traced.
class TrailPainter extends CustomPainter {
  TrailPainter(this.cells, this.size);

  final List<Cell> cells;
  final int size;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    if (cells.length < 2) return;
    final side = canvasSize.width / size;
    Offset center(Cell c) => Offset((c.col + 0.5) * side, (c.row + 0.5) * side);
    // Thin and faint, so the letters underneath stay readable.
    canvas.drawLine(
      center(cells.first),
      center(cells.last),
      Paint()
        ..color = const Color(0xFFFF8A00).withValues(alpha: 0.35)
        ..strokeWidth = side * 0.14
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(TrailPainter old) => old.cells != cells;
}

/// Sparks flying from each letter of a word just found.
class Burst extends StatelessWidget {
  const Burst({super.key, required this.cells, required this.size});

  final List<Cell> cells;
  final int size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOut,
        builder: (context, t, _) =>
            CustomPaint(painter: _Sparks(cells, size, t)),
      ),
    );
  }
}

class _Sparks extends CustomPainter {
  _Sparks(this.cells, this.size, this.t);

  final List<Cell> cells;
  final int size;
  final double t;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    if (t >= 1) return;
    final side = canvasSize.width / size;
    for (final (n, c) in cells.indexed) {
      final center = Offset((c.col + 0.5) * side, (c.row + 0.5) * side);
      for (var i = 0; i < 8; i++) {
        final angle = i * pi / 4 + n;
        canvas.drawCircle(
          center + Offset(cos(angle), sin(angle)) * side * (0.3 + t * 0.8),
          side * 0.09 * (1 - t),
          Paint()..color = i.isEven ? Colors.white : const Color(0xFFFFE14D),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Sparks old) => old.t != t;
}

/// A bar that drains with time, with the stars still on offer above it.
class StarTrack extends StatelessWidget {
  const StarTrack({super.key, required this.left, required this.stars});

  final double left;
  final int stars;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 4,
      children: [
        Expanded(
          child: Container(
            height: 14,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: kInk.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: left,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFFFE14D), Color(0xFF7CF25B)],
                  ),
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                ),
              ),
            ),
          ),
        ),
        for (var i = 0; i < 3; i++)
          Icon(
            Icons.star_rounded,
            size: 22,
            color: i < stars ? const Color(0xFFFFE14D) : Colors.black26,
          ),
      ],
    );
  }
}

/// A gold coin that counts the score up.
class ScoreMedal extends StatelessWidget {
  const ScoreMedal({super.key, required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 62,
      height: 62,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFEE88), Color(0xFFF2A900)],
        ),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(color: Color(0xFF8A5A10), offset: Offset(0, 4)),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: score.toDouble()),
          duration: const Duration(milliseconds: 600),
          builder: (context, value, _) =>
              OutlinedText('${value.round()}', size: 22),
        ),
      ),
    );
  }
}

/// A word to find. [color] is set once it has been found.
class WordCard extends StatelessWidget {
  const WordCard({super.key, required this.word, this.color});

  final String word;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final done = color != null;
    return AnimatedScale(
      scale: done ? 0.94 : 1,
      duration: const Duration(milliseconds: 400),
      curve: Curves.elasticOut,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(
          color: color ?? const Color(0xFFFFF3D6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [
            BoxShadow(color: Colors.black38, offset: Offset(0, 2)),
          ],
        ),
        child: Text(
          done ? '✓ $word' : word,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: done ? Colors.white : kInk,
          ),
        ),
      ),
    );
  }
}

/// A round power-up with the number of uses left on its corner.
class Booster extends StatelessWidget {
  const Booster({
    super.key,
    required this.icon,
    required this.name,
    required this.color,
    required this.left,
    required this.onTap,
  });

  final IconData icon;
  final String name;
  final Color color;
  final int left;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final spent = left == 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            RoundButton(
              label: name,
              icon: icon,
              color: spent ? const Color(0xFF8A93A6) : color,
              size: 52,
              onTap: spent ? null : onTap,
            ),
            Positioned(
              right: -6,
              top: -4,
              child: Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8334F),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Text(
                  '$left',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    height: 1,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        OutlinedText(name, size: 13),
      ],
    );
  }
}
