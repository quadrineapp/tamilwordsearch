// Renders the app icon (a small word search) and the feature graphic (the
// game's mascots).
// Run with: flutter test tool/render_store_art_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tamilwordsearch/colors.dart';
import 'package:tamilwordsearch/mascot.dart';

const _sky = BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF4593E3), Color(0xFF4DA8FF), Color(0xFF9CCEFF)],
  ),
);

/// Text with a dark outline, like the game's title.
Widget _outlined(
  String text,
  double size,
  Color color, {
  String family = 'NotoSansTamil',
}) {
  TextStyle style(Paint? paint) => TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.bold,
    fontSize: size,
    height: 1.2,
    foreground: paint,
    color: paint == null ? color : null,
  );
  return Stack(
    children: [
      Text(
        text,
        style: style(
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = size * 0.18
            ..strokeJoin = StrokeJoin.round
            ..color = kInk,
        ),
      ),
      Text(text, style: style(null)),
    ],
  );
}

Widget _tile(String letter, double size, {required bool found}) => Container(
  width: size,
  height: size,
  alignment: Alignment.center,
  decoration: BoxDecoration(
    color: found ? const Color(0xFFFFC21F) : const Color(0xFFFFF4DC),
    borderRadius: BorderRadius.circular(size * 0.22),
    boxShadow: [
      BoxShadow(
        color: found ? const Color(0xFF8F6A10) : const Color(0xFF8A8377),
        offset: Offset(0, size * 0.08),
      ),
    ],
  ),
  child: Text(
    letter,
    style: TextStyle(
      fontFamily: 'NotoSansTamil',
      fontWeight: FontWeight.bold,
      fontSize: size * 0.6,
      height: 1.1,
      color: kInk,
    ),
  ),
);

/// A small word search: the top-left to bottom-right diagonal spells தமிழ்.
const _letters = [
  ['த', 'க', 'ப'],
  ['ம', 'மி', 'ர'],
  ['ன', 'வ', 'ழ்'],
];

Widget _grid(double cell) => Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var r = 0; r < 3; r++)
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var c = 0; c < 3; c++)
            Padding(
              padding: EdgeInsets.all(cell * 0.055),
              child: _tile(_letters[r][c], cell, found: r == c),
            ),
        ],
      ),
  ],
);

final _icon = Container(
  decoration: _sky,
  alignment: Alignment.center,
  child: _grid(136),
);

/// The Android adaptive icon's front layer: the same grid, kept inside the
/// central area that no launcher mask cuts off.
final _foreground = Center(child: _grid(78));

final _feature = Container(
  decoration: _sky,
  child: Stack(
    children: [
      Positioned(
        left: -200,
        right: -200,
        bottom: -260,
        height: 360,
        child: const DecoratedBox(
          decoration: ShapeDecoration(
            color: Color(0xFF4FB844),
            shape: OvalBorder(),
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        top: 30,
        child: Column(
          children: [
            _outlined(
              'Tamil Word Search',
              84,
              const Color(0xFFFFD93D),
              family: 'Roboto',
            ),
            _outlined('தமிழ் சொல் தேடல்', 46, Colors.white),
          ],
        ),
      ),
      const Positioned(
        left: 150,
        bottom: 34,
        child: Mascot(kind: MascotKind.parrot, size: 200),
      ),
      const Positioned(
        left: 386,
        bottom: 30,
        child: Mascot(kind: MascotKind.elephant, mood: Mood.happy, size: 250),
      ),
      const Positioned(
        right: 150,
        bottom: 34,
        child: Mascot(kind: MascotKind.peacock, size: 200),
      ),
    ],
  ),
);

Future<void> _render(
  WidgetTester tester,
  Widget art,
  Size size,
  String path,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final key = GlobalKey();
  await tester.pumpWidget(
    MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(key: key, child: art),
      ),
    ),
  );
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    final font = FontLoader('NotoSansTamil')
      ..addFont(rootBundle.load('assets/fonts/NotoSansTamil-Bold.ttf'));
    await font.load();
    // The Tamil font has no Latin letters; use the Roboto bundled with Flutter.
    final roboto = File(
      '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts/Roboto-Bold.ttf',
    ).readAsBytesSync();
    await (FontLoader('Roboto')
          ..addFont(Future.value(ByteData.sublistView(roboto))))
        .load();
  });

  testWidgets('icon', (tester) async {
    await _render(tester, _icon, const Size(512, 512), 'store/icon-512.png');
  });

  testWidgets('launcher foreground', (tester) async {
    await _render(
      tester,
      _foreground,
      const Size(432, 432),
      'android/app/src/main/res/drawable-xxxhdpi/ic_launcher_foreground.png',
    );
  });

  testWidgets('feature graphic', (tester) async {
    await _render(
      tester,
      _feature,
      const Size(1024, 500),
      'store/feature-1024x500.png', // converted to JPEG before upload
    );
  });
}
