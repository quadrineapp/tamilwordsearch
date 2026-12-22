// The game playing itself, for recording the store trailer.
// Run with: tool/make_trailer.sh <simulator-udid>. It never counts an app open, and it overwrites the
// saved progress of whatever device it runs on, so use a simulator.
import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tamilwordsearch/colors.dart';
import 'package:tamilwordsearch/effects.dart';
import 'package:tamilwordsearch/main.dart';
import 'package:tamilwordsearch/puzzle.dart';
import 'package:tamilwordsearch/ui.dart';

/// Tamil line, English line, and where on the screen (-1 top to 1 bottom).
final _caption = ValueNotifier<(String, String, double)?>(null);
final _finger = ValueNotifier<Offset?>(null);

/// Magenta until recording is under way; the editor cuts from where it ends.
final _slate = ValueNotifier<bool>(true);

final _clock = Stopwatch();
int _pointer = 0;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final prefs = await SharedPreferences.getInstance();
  await prefs.clear();
  // A world already under way, so the map has something to show.
  for (var level = 1; level <= 3; level++) {
    await prefs.setInt('stars_fruits_$level', level == 2 ? 2 : 3);
  }
  runApp(
    const Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(children: [WordSearchApp(), _Overlay()]),
    ),
  );
  await _play();
}

class _Overlay extends StatelessWidget {
  const _Overlay();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          children: [
            ValueListenableBuilder(
              valueListenable: _caption,
              builder: (context, caption, _) => AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: ScaleTransition(
                    scale: Tween(begin: 0.85, end: 1.0).animate(a),
                    child: child,
                  ),
                ),
                child: caption == null
                    ? const SizedBox.expand()
                    : _banner(caption),
              ),
            ),
            ValueListenableBuilder(
              valueListenable: _finger,
              builder: (context, at, _) => at == null
                  ? const SizedBox()
                  : Positioned(
                      left: at.dx - 24,
                      top: at.dy - 24,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.45),
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                      ),
                    ),
            ),
            ValueListenableBuilder(
              valueListenable: _slate,
              builder: (context, on, _) => on
                  ? const SizedBox.expand(
                      child: ColoredBox(color: Color(0xFFFF00FF)),
                    )
                  : const SizedBox(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _banner((String, String, double) caption) {
    final (tamil, english, y) = caption;
    TextStyle style(double size, Color color) => TextStyle(
      fontFamily: 'NotoSansTamil',
      fontWeight: FontWeight.bold,
      fontSize: size,
      height: 1.35,
      color: color,
      decoration: TextDecoration.none,
    );
    return SizedBox.expand(
      key: ValueKey(english),
      child: Align(
        alignment: Alignment(0, y),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 14),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
          decoration: BoxDecoration(
            color: kInk.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFFFD93D), width: 3),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(tamil, style: style(25, const Color(0xFFFFD93D))),
              ),
              Text(english, style: style(17, Colors.white)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Read by the editor, which puts the sounds back at these times.
final _log = File('${Directory.systemTemp.path}/trailer.log');

void _note(String line) => _log.writeAsStringSync(
  '$line ${_clock.elapsedMilliseconds}\n',
  mode: FileMode.append,
);

void _sound(String name) => _note(name);

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

List<Element> _all(bool Function(Widget) test) {
  final out = <Element>[];
  void visit(Element e) {
    if (test(e.widget)) out.add(e);
    // Skips screens hidden underneath the one on top.
    e.debugVisitOnstageChildren(visit);
  }

  WidgetsBinding.instance.rootElement!.debugVisitOnstageChildren(visit);
  return out;
}

Element _keyed(String key) => _all((w) => w.key == Key(key)).last;

Offset _centre(Element e) {
  final box = e.renderObject! as RenderBox;
  return box.localToGlobal(box.size.center(Offset.zero));
}

/// Puts a finger down at [from], slides it to [to] and lifts it.
Future<void> _touch(Offset from, [Offset? to, int ms = 130]) async {
  final id = ++_pointer;
  final binding = GestureBinding.instance;
  binding.handlePointerEvent(PointerDownEvent(pointer: id, position: from));
  _finger.value = from;
  var last = from;
  final steps = (ms / 16).ceil();
  for (var i = 1; i <= steps; i++) {
    await _wait(16);
    if (to == null) continue;
    final at = Offset.lerp(from, to, Curves.easeInOut.transform(i / steps))!;
    binding.handlePointerEvent(
      PointerMoveEvent(pointer: id, position: at, delta: at - last),
    );
    _finger.value = last = at;
  }
  binding.handlePointerEvent(PointerUpEvent(pointer: id, position: last));
  _finger.value = null;
}

/// Where each listed word starts and ends on the board, in screen positions.
List<(Offset, Offset)> _solve() {
  final tiles = _all((w) => w is Jewel);
  final letters = [for (final t in tiles) (t.widget as Jewel).letter];
  var size = 1;
  while (size * size < letters.length) {
    size++;
  }
  final answers = <(Offset, Offset)>[];
  for (final card in _all((w) => w is WordCard)) {
    final word = (card.widget as WordCard).word;
    search:
    for (var a = 0; a < letters.length; a++) {
      for (var b = 0; b < letters.length; b++) {
        final Cell start = (row: a ~/ size, col: a % size);
        final Cell end = (row: b ~/ size, col: b % size);
        final line = lineBetween(start, end, size);
        if (line.last != end) continue;
        if ([for (final c in line) letters[c.row * size + c.col]].join() ==
            word) {
          answers.add((_centre(tiles[a]), _centre(tiles[b])));
          break search;
        }
      }
    }
  }
  return answers;
}

Future<void> _swipe((Offset, Offset) word, {bool last = false}) async {
  _sound('tap');
  await _touch(word.$1, word.$2, 520);
  _sound('found');
  if (last) _sound('level');
}

Future<void> _play() async {
  if (_log.existsSync()) _log.deleteSync();
  await _wait(3000);
  _caption.value = (
    'தமிழ் சொற்களைத் தேடுங்கள்!',
    'Find hidden Tamil words',
    0.9,
  );
  _slate.value = false;
  _clock.start();
  await _wait(2800);

  _sound('tap');
  await _touch(_centre(_keyed('play')));
  _caption.value = ('16 உலகங்கள்', '16 themes to explore', 0.92);
  await _wait(1100);
  final screen = _centre(_all((w) => w is Scaffold).last);
  await _touch(
    screen + const Offset(0, 230),
    screen - const Offset(0, 190),
    700,
  );
  await _wait(900);
  await _touch(
    screen - const Offset(0, 230),
    screen + const Offset(0, 300),
    450,
  );
  await _wait(800);

  _sound('tap');
  await _touch(_centre(_all((w) => w is GameButton && w.radius == 28).first));
  _caption.value = (
    'ஒவ்வொரு உலகிலும் 10 நிலைகள்',
    '10 levels in every theme',
    -0.68,
  );
  await _wait(2400);

  _sound('tap');
  await _touch(_centre(_keyed('level_4')));
  _caption.value = (
    'விரலை இழுத்துச் சொல்லைப் பிடியுங்கள்',
    'Swipe to catch each word',
    0.98,
  );
  await _wait(1800);

  final words = _solve();
  for (var i = 0; i < words.length - 3; i++) {
    await _swipe(words[i]);
    await _wait(480);
  }

  _caption.value = ('மந்திர உதவி!', 'Stuck? Use a little magic', -0.36);
  await _wait(700);
  await _touch(_centre(_keyed('magic')));
  _sound('found');
  await _wait(1200);
  _caption.value = null;
  await _swipe(words[words.length - 2]);
  await _wait(500);
  await _swipe(words.last, last: true);
  await _wait(1300);
  _caption.value = ('நட்சத்திரங்களை வெல்லுங்கள்!', 'Earn your stars', -0.84);
  await _wait(3200);
  _note('end');
}
