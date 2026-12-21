// The game's own interface pieces: scenery, buttons, panels and lettering.
import 'dart:math';

import 'package:flutter/material.dart';

import 'colors.dart';
import 'sounds.dart';

/// Repeats forever, unless the player has turned animations off.
class Looping extends StatefulWidget {
  const Looping({
    super.key,
    required this.period,
    required this.builder,
    this.child,
  });

  final Duration period;
  final Widget? child;

  /// [t] runs from 0 to 1 over each period.
  final Widget Function(BuildContext context, double t, Widget? child) builder;

  @override
  State<Looping> createState() => _LoopingState();
}

class _LoopingState extends State<Looping> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) =>
        widget.builder(context, _controller.value, child),
    child: widget.child,
  );
}

/// Sky, sun, drifting clouds and rolling hills behind every screen.
class Scenery extends StatelessWidget {
  const Scenery({super.key, required this.sky, required this.child});

  final Color sky;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Looping(
          period: const Duration(seconds: 60),
          builder: (context, t, _) => CustomPaint(painter: _Land(sky, t)),
        ),
        child,
      ],
    );
  }
}

class _Land extends CustomPainter {
  _Land(this.sky, this.t);

  final Color sky;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [shade(sky, 0.12), sky, tint(sky, 0.7)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawCircle(
      Offset(w * 0.84, h * 0.13),
      34,
      Paint()..color = const Color(0xFFFFF1A8).withValues(alpha: 0.8),
    );

    final cloud = Paint()..color = Colors.white.withValues(alpha: 0.55);
    for (final (start, y, s) in const [
      (0.05, 0.09, 1.0),
      (0.55, 0.22, 0.7),
      (0.85, 0.40, 0.85),
    ]) {
      final x = ((start + t) % 1) * (w + 160) - 80;
      for (final (dx, dy, r) in const [
        (-26.0, 6.0, 17.0),
        (0.0, -4.0, 26.0),
        (27.0, 6.0, 19.0),
      ]) {
        canvas.drawCircle(Offset(x + dx * s, h * y + dy * s), r * s, cloud);
      }
    }

    void hill(double top, double swell, Color color) {
      final path = Path()
        ..moveTo(0, h * top)
        ..quadraticBezierTo(w * 0.25, h * (top - swell), w * 0.55, h * top)
        ..quadraticBezierTo(w * 0.8, h * (top + swell), w, h * (top - 0.02))
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }

    hill(0.80, 0.07, const Color(0xFF7DD35B));
    hill(0.87, -0.05, const Color(0xFF4FB845));
  }

  @override
  bool shouldRepaint(_Land old) => old.t != t || old.sky != sky;
}

/// Lettering with a dark outline, as on a game logo.
class OutlinedText extends StatelessWidget {
  const OutlinedText(
    this.text, {
    super.key,
    this.size = 24,
    this.color = Colors.white,
    this.outline = kInk,
  });

  final String text;
  final double size;
  final Color color;
  final Color outline;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: 'NotoSansTamil',
      fontSize: size,
      fontWeight: FontWeight.bold,
      height: 1.3,
    );
    return Stack(
      children: [
        ExcludeSemantics(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: style.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = size * 0.18
                ..strokeJoin = StrokeJoin.round
                ..color = outline,
            ),
          ),
        ),
        Text(
          text,
          textAlign: TextAlign.center,
          style: style.copyWith(color: color),
        ),
      ],
    );
  }
}

/// A glossy button that sinks while pressed.
class GameButton extends StatefulWidget {
  const GameButton({
    super.key,
    required this.color,
    required this.onTap,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
    this.radius = 22,
  });

  final Color color;
  final VoidCallback? onTap;
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> {
  bool _down = false;

  void _press(bool down) {
    if (widget.onTap != null) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final round = BorderRadius.circular(widget.radius);
    const depth = 6.0;
    final sink = _down ? depth - 2 : 0.0;
    return Semantics(
      button: true,
      enabled: widget.onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _press(true),
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        onTap: widget.onTap == null
            ? null
            : () {
                Sounds.play('tap');
                widget.onTap!();
              },
        child: Padding(
          padding: EdgeInsets.only(top: sink, bottom: depth - sink),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: round,
              border: Border.all(color: Colors.white, width: 3),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.48, 0.5, 1],
                colors: [
                  tint(widget.color, 0.45),
                  tint(widget.color, 0.2),
                  widget.color,
                  shade(widget.color, 0.08),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: shade(widget.color, 0.4),
                  offset: Offset(0, depth - sink),
                ),
              ],
            ),
            child: Padding(
              padding: widget.padding,
              child: DefaultTextStyle.merge(
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  shadows: [
                    Shadow(color: Colors.black38, offset: Offset(0, 2)),
                  ],
                ),
                child: IconTheme(
                  data: const IconThemeData(color: Colors.white),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RoundButton extends StatelessWidget {
  const RoundButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.label,
    this.color = const Color(0xFFFF8A00),
    this.size = 46,
  });

  final IconData icon;
  final VoidCallback? onTap;

  /// Read out by screen readers.
  final String label;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: GameButton(
        color: color,
        radius: size,
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: SizedBox.square(
          dimension: size,
          child: Icon(icon, size: size * 0.6),
        ),
      ),
    );
  }
}

/// A cream board in a wooden frame.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(10),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE0A15A), Color(0xFFA86326)],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0xFF6E3B12), offset: Offset(0, 6)),
          BoxShadow(
            color: Colors.black26,
            blurRadius: 12,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3D6),
          borderRadius: BorderRadius.circular(22),
        ),
        child: child,
      ),
    );
  }
}

/// A dark capsule for a number on the heads-up display.
class Capsule extends StatelessWidget {
  const Capsule({super.key, required this.icon, required this.text});

  final String icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 3, 14, 3),
      decoration: BoxDecoration(
        color: kInk.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Text(icon, style: const TextStyle(fontSize: 18)),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// A title on a red ribbon with notched ends.
class Ribbon extends StatelessWidget {
  const Ribbon(this.text, {super.key, this.size = 22});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _RibbonPainter(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 6),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: OutlinedText(text, size: size),
        ),
      ),
    );
  }
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w - 16, h / 2)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..lineTo(16, h / 2)
      ..close();
    canvas.drawPath(
      path.shift(const Offset(0, 5)),
      Paint()..color = const Color(0xFF8E1330),
    );
    canvas.drawPath(path, Paint()..color = const Color(0xFFE8334F));
    canvas.drawRect(
      Rect.fromLTWH(14, 3, w - 28, max(2, h * 0.18)),
      Paint()..color = Colors.white24,
    );
  }

  @override
  bool shouldRepaint(_RibbonPainter old) => false;
}

/// Shows [child] as a game pop-up that springs into view.
Future<T?> showPopup<T>(BuildContext context, Widget child) {
  return showGeneralDialog<T>(
    context: context,
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 350),
    transitionBuilder: (context, animation, _, child) => ScaleTransition(
      scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
      child: child,
    ),
    pageBuilder: (context, _, _) => SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Material(
            type: MaterialType.transparency,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Panel(
                padding: const EdgeInsets.all(18),
                child: SingleChildScrollView(child: child),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
