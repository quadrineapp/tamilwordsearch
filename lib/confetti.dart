import 'dart:math';

import 'package:flutter/material.dart';

import 'colors.dart';

/// A single burst of falling paper.
class Confetti extends StatelessWidget {
  const Confetti({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 2600),
        builder: (context, t, _) =>
            CustomPaint(size: Size.infinite, painter: _ConfettiPainter(t)),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1) return;
    final rng = Random(7);
    for (var i = 0; i < 120; i++) {
      final x = rng.nextDouble() * size.width;
      final speed = 0.6 + rng.nextDouble();
      final y =
          -rng.nextDouble() * size.height * 0.5 + t * size.height * speed * 1.5;
      canvas.save();
      canvas.translate(x + sin(t * 10 + i) * 14, y);
      canvas.rotate(t * 8 * speed + i);
      canvas.drawRect(
        const Rect.fromLTWH(-5, -3, 10, 6),
        Paint()..color = kCandy[i % kCandy.length],
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
