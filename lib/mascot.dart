// Three original characters, drawn in code on a 100 x 100 canvas.
import 'dart:math';

import 'package:flutter/material.dart';

import 'colors.dart';

enum MascotKind {
  parrot('மிட்டு'),
  elephant('கஜா'),
  peacock('மயிலு');

  const MascotKind(this.name_);

  final String name_;
}

enum Mood { idle, happy, oops }

/// A mascot that bobs gently, and hops when happy.
class Mascot extends StatefulWidget {
  const Mascot({
    super.key,
    required this.kind,
    this.mood = Mood.idle,
    this.size = 90,
  });

  final MascotKind kind;
  final Mood mood;
  final double size;

  @override
  State<Mascot> createState() => _MascotState();
}

class _MascotState extends State<Mascot> with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Stay still for players who turn animations off.
    if (MediaQuery.disableAnimationsOf(context)) {
      _bob.stop();
    } else if (!_bob.isAnimating) {
      _bob.repeat();
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _bob,
      builder: (context, child) {
        final wave = sin(_bob.value * 2 * pi);
        final lift = widget.mood == Mood.happy
            ? -wave.abs() * widget.size * 0.14
            : wave * widget.size * 0.025;
        return Transform.translate(offset: Offset(0, lift), child: child);
      },
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _MascotPainter(widget.kind, widget.mood),
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  _MascotPainter(this.kind, this.mood);

  final MascotKind kind;
  final Mood mood;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    switch (kind) {
      case MascotKind.parrot:
        _parrot(canvas);
      case MascotKind.elephant:
        _elephant(canvas);
      case MascotKind.peacock:
        _peacock(canvas);
    }
  }

  Paint _fill(Color c) => Paint()..color = c;

  Paint _stroke(Color c, double width) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  void _oval(Canvas canvas, double x, double y, double w, double h, Color c) =>
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: w, height: h),
        _fill(c),
      );

  void _eye(Canvas canvas, double x, double y) {
    if (mood == Mood.happy) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(x, y + 2), radius: 6),
        pi,
        pi,
        false,
        _stroke(kInk, 3),
      );
      return;
    }
    _oval(canvas, x, y, 15, 17, Colors.white);
    final look = mood == Mood.oops ? 3.0 : 1.0;
    canvas.drawCircle(Offset(x, y + look), 4.6, _fill(kInk));
    canvas.drawCircle(Offset(x + 1.8, y + look - 2), 1.6, _fill(Colors.white));
  }

  void _cheeks(Canvas canvas, double y, double gap) {
    final pink = const Color(0xFFFF6F91).withValues(alpha: 0.6);
    _oval(canvas, 50 - gap, y, 10, 6, pink);
    _oval(canvas, 50 + gap, y, 10, 6, pink);
  }

  void _parrot(Canvas canvas) {
    const green = Color(0xFF2FBF4A);
    // Tail and feet.
    _oval(canvas, 50, 90, 12, 22, const Color(0xFF1E88E5));
    _oval(canvas, 39, 87, 14, 7, const Color(0xFFFF9800));
    _oval(canvas, 61, 87, 14, 7, const Color(0xFFFF9800));
    // Crest.
    for (final (x, y) in [(43.0, 10.0), (51.0, 6.0), (59.0, 11.0)]) {
      _oval(canvas, x, y, 8, 18, const Color(0xFFFFC107));
    }
    _oval(canvas, 50, 50, 70, 76, green);
    _oval(canvas, 50, 66, 42, 40, const Color(0xFFD7F26B));
    _oval(canvas, 17, 58, 18, 34, shade(green));
    _oval(canvas, 83, 58, 18, 34, shade(green));
    _eye(canvas, 37, 37);
    _eye(canvas, 63, 37);
    final beak = Path()
      ..moveTo(40, 46)
      ..quadraticBezierTo(50, 40, 60, 46)
      ..quadraticBezierTo(61, 60, 48, 66)
      ..quadraticBezierTo(53, 56, 40, 46);
    canvas.drawPath(beak, _fill(const Color(0xFFF4433C)));
    _cheeks(canvas, 49, 24);
  }

  void _elephant(Canvas canvas) {
    const skin = Color(0xFF8E9BEF);
    const inner = Color(0xFFF8A5C8);
    _oval(canvas, 18, 45, 36, 52, shade(skin, 0.12));
    _oval(canvas, 82, 45, 36, 52, shade(skin, 0.12));
    _oval(canvas, 17, 46, 21, 34, inner);
    _oval(canvas, 83, 46, 21, 34, inner);
    _oval(canvas, 50, 48, 60, 66, skin);
    // Forehead ornament.
    final cloth = Path()
      ..moveTo(36, 20)
      ..lineTo(64, 20)
      ..lineTo(50, 38)
      ..close();
    canvas.drawPath(cloth, _fill(const Color(0xFFE53950)));
    canvas.drawCircle(const Offset(50, 26), 4, _fill(const Color(0xFFFFD54F)));
    for (final x in [39.0, 61.0]) {
      _oval(canvas, x, 70, 8, 17, Colors.white);
    }
    final trunk = Path()
      ..moveTo(50, 56)
      ..cubicTo(50, 76, 46, 90, 62, 88)
      ..quadraticBezierTo(68, 86, 66, 80);
    canvas.drawPath(trunk, _stroke(shade(skin, 0.06), 13));
    _eye(canvas, 36, 45);
    _eye(canvas, 64, 45);
    _cheeks(canvas, 58, 22);
  }

  void _peacock(Canvas canvas) {
    // Fan of feathers.
    for (var i = 0; i < 9; i++) {
      final a = pi + i * pi / 8;
      final end = Offset(50 + cos(a) * 40, 55 + sin(a) * 40);
      canvas.drawLine(
        const Offset(50, 62),
        end,
        _stroke(const Color(0xFF1FA77A), 13),
      );
      canvas.drawCircle(end, 8, _fill(const Color(0xFF26C6A0)));
      canvas.drawCircle(end, 5, _fill(const Color(0xFFFFC928)));
      canvas.drawCircle(end, 2.6, _fill(const Color(0xFF3F36B8)));
    }
    const blue = Color(0xFF2663E0);
    for (final x in [42.0, 50.0, 58.0]) {
      canvas.drawLine(Offset(50, 36), Offset(x, 17), _stroke(blue, 2));
      canvas.drawCircle(Offset(x, 16), 3.5, _fill(const Color(0xFF26C6A0)));
    }
    _oval(canvas, 40, 93, 12, 6, const Color(0xFFFF9800));
    _oval(canvas, 60, 93, 12, 6, const Color(0xFFFF9800));
    _oval(canvas, 50, 74, 42, 40, blue);
    _oval(canvas, 50, 49, 42, 40, blue);
    _eye(canvas, 42, 46);
    _eye(canvas, 58, 46);
    final beak = Path()
      ..moveTo(44, 56)
      ..lineTo(56, 56)
      ..lineTo(50, 66)
      ..close();
    canvas.drawPath(beak, _fill(const Color(0xFFFFB300)));
    _cheeks(canvas, 57, 16);
  }

  @override
  bool shouldRepaint(_MascotPainter old) =>
      old.kind != kind || old.mood != mood;
}

/// A mascot beside what it is saying.
class MascotSays extends StatelessWidget {
  const MascotSays({
    super.key,
    required this.kind,
    required this.text,
    this.mood = Mood.idle,
    this.size = 90,
  });

  final MascotKind kind;
  final String text;
  final Mood mood;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Mascot(kind: kind, mood: mood, size: size),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomRight: Radius.circular(20),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: kInk,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
