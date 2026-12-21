import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tamilwordsearch/game_screen.dart';
import 'package:tamilwordsearch/lang.dart';
import 'package:tamilwordsearch/main.dart';
import 'package:tamilwordsearch/mascot.dart';
import 'package:tamilwordsearch/progress.dart';
import 'package:tamilwordsearch/puzzle.dart';
import 'package:tamilwordsearch/word_list.dart';

/// A phone-sized screen with the looping mascot animation turned off.
void usePhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(375, 667);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Lang.english = false;
  });

  testWidgets('theme leads to levels, with only the first open', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(const WordSearchApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('play')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(kCategories.first.name).last);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.lock_rounded), findsWidgets);
    await tester.tap(find.byKey(const Key('level_1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('grid')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('finding every word scores, awards stars and unlocks', (
    tester,
  ) async {
    usePhone(tester);
    final category = kCategories.first;
    // The same seed reproduces the grid the screen will build.
    final puzzle = Puzzle.generate(
      category.words,
      Difficulty.easy,
      random: Random(1),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(
          category: category,
          level: 1,
          color: Colors.purple,
          mascot: MascotKind.parrot,
          random: Random(1),
        ),
      ),
    );

    final rect = tester.getRect(find.byKey(const Key('grid')));
    final side = rect.width / puzzle.size;
    Offset center(Cell c) =>
        rect.topLeft + Offset((c.col + 0.5) * side, (c.row + 0.5) * side);

    for (final cells in puzzle.placements.values) {
      await tester.dragFrom(
        center(cells.first),
        center(cells.last) - center(cells.first),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.text('வாழ்த்துகள்!'), findsWidgets);
    final progress = await Progress.load();
    expect(progress.stars(category.id, 1), 3);
    expect(progress.best(category.id, 1), greaterThan(0));
    expect(progress.unlocked(category.id, 2), isTrue);

    await tester.tap(find.byKey(const Key('next')));
    await tester.pumpAndSettle();
    expect(find.text('நிலை 2'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('pausing stops the clock', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(
          category: kCategories.first,
          level: 1,
          color: Colors.purple,
          mascot: MascotKind.parrot,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pause')));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.text('தொடரு'));
    await tester.pumpAndSettle();
    expect(find.text('0:00'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('boosters find a word and freeze the clock', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(
          category: kCategories.first,
          level: 1,
          color: Colors.purple,
          mascot: MascotKind.parrot,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('magic')));
    await tester.pumpAndSettle();
    expect(find.textContaining('✓'), findsOneWidget);

    final clock = find.textContaining(RegExp(r'^\d:\d\d$'));
    final before = tester.widget<Text>(clock).data;
    await tester.tap(find.byKey(const Key('freeze')));
    await tester.pump(const Duration(seconds: 10));
    expect(tester.widget<Text>(clock).data, before);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('English switches the interface but not the words', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(const WordSearchApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('language')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings_close')));
    await tester.pumpAndSettle();
    expect(find.text('Play'), findsOneWidget);
    await tester.tap(find.byKey(const Key('play')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fruits').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('level_1')));
    await tester.pumpAndSettle();
    expect(find.text('Level 1'), findsOneWidget);
    expect(find.text('Find the words!'), findsOneWidget);
    expect(find.textContaining(RegExp('[\u0B80-\u0BFF]')), findsWidgets);
    await tester.pumpWidget(const SizedBox());

    Lang.english = false;
    await Lang.load();
    expect(Lang.english, isTrue, reason: 'the choice is remembered');
  });

  testWidgets('the privacy policy opens and closes from Settings', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(const WordSearchApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('privacy')));
    await tester.pumpAndSettle();
    expect(find.textContaining('quadrinecorporation@gmail.com'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('privacy_close')));
    await tester.tap(find.byKey(const Key('privacy_close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('privacy_close')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  test('a hint costs a star and slow play earns fewer', () {
    expect(starsFor(seconds: 60, words: 6, hints: 0), 3);
    expect(starsFor(seconds: 60, words: 6, hints: 1), 2);
    expect(starsFor(seconds: 999, words: 6, hints: 3), 1);
  });
}
