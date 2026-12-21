import 'dart:math';

import 'package:characters/characters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tamilwordsearch/puzzle.dart';
import 'package:tamilwordsearch/word_list.dart';

void main() {
  test('every category and difficulty yields a full, solvable grid', () {
    for (final category in kCategories) {
      for (final difficulty in Difficulty.values) {
        for (var seed = 0; seed < 200; seed++) {
          final p = Puzzle.generate(
            category.words,
            difficulty,
            random: Random(seed),
          );
          final why = '${category.id} ${difficulty.name} seed $seed';
          expect(p.placements.length, difficulty.wordCount, reason: why);
          expect(p.grid.expand((r) => r).every((l) => l.isNotEmpty), isTrue);
          for (final e in p.placements.entries) {
            expect(e.value.length, e.key.characters.length, reason: why);
            expect(p.match(e.value), e.key, reason: why);
            expect(p.match(e.value.reversed.toList()), e.key, reason: why);
          }
        }
      }
    }
  });

  test('selection snaps to a straight line inside the grid', () {
    const start = (row: 0, col: 0);
    expect(lineBetween(start, start, 7), [start]);
    expect(lineBetween(start, (row: 1, col: 4), 7).last, (row: 0, col: 4));
    expect(lineBetween(start, (row: 3, col: 4), 7).last, (row: 4, col: 4));
    expect(lineBetween((row: 0, col: 5), (row: 5, col: 6), 7).last, (
      row: 5,
      col: 5,
    ));
  });
}
