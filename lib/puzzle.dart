// Pure puzzle logic: grid generation and straight-line selection.
//
// A cell holds one Tamil grapheme cluster ("கு" is one cell), so lengths are
// always measured with `characters`, never `String.length`.
import 'dart:math';

import 'package:characters/characters.dart';

typedef Cell = ({int row, int col});

enum Difficulty {
  easy('எளிது', 7, 6, [(0, 1), (1, 0)]),
  medium('நடுத்தரம்', 8, 8, [(0, 1), (1, 0), (1, 1), (-1, 1)]),
  hard('கடினம்', 9, 10, [
    (0, 1),
    (1, 0),
    (1, 1),
    (-1, 1),
    (0, -1),
    (-1, 0),
    (-1, -1),
    (1, -1),
  ]);

  const Difficulty(this.label, this.size, this.wordCount, this.directions);

  final String label;

  final int size;

  final int wordCount;

  /// (row step, column step) pairs a word may run in.
  final List<(int, int)> directions;
}

class Puzzle {
  Puzzle._(this.size, this.grid, this.placements);

  final int size;
  final List<List<String>> grid;

  /// Each hidden word and the cells it was written into, first letter first.
  final Map<String, List<Cell>> placements;

  factory Puzzle.generate(
    List<String> pool,
    Difficulty difficulty, {
    Random? random,
  }) {
    final rng = random ?? Random();
    // Long words can occasionally box each other out, so lay the grid again.
    var puzzle = Puzzle._attempt(pool, difficulty, rng);
    for (
      var i = 0;
      i < 20 && puzzle.placements.length < difficulty.wordCount;
      i++
    ) {
      puzzle = Puzzle._attempt(pool, difficulty, rng);
    }
    return puzzle;
  }

  factory Puzzle._attempt(
    List<String> pool,
    Difficulty difficulty,
    Random rng,
  ) {
    final size = difficulty.size;
    final candidates = pool.toSet().where((w) {
      final n = w.characters.length;
      return n >= 2 && n <= size && !w.contains(' ');
    }).toList()..shuffle(rng);

    final grid = List.generate(size, (_) => List.filled(size, ''));
    final placements = <String, List<Cell>>{};

    for (final word in candidates) {
      if (placements.length == difficulty.wordCount) break;
      // A word inside another would make the answer ambiguous.
      if (placements.keys.any((p) => p.contains(word) || word.contains(p))) {
        continue;
      }
      final cells = _place(grid, word.characters.toList(), difficulty, rng);
      if (cells != null) placements[word] = cells;
    }

    // Filler letters come from the same words so they don't stand out.
    final letters = candidates.expand((w) => w.characters).toList();
    for (final row in grid) {
      for (var c = 0; c < size; c++) {
        if (row[c].isEmpty && letters.isNotEmpty) {
          row[c] = letters[rng.nextInt(letters.length)];
        }
      }
    }
    return Puzzle._(size, grid, placements);
  }

  static List<Cell>? _place(
    List<List<String>> grid,
    List<String> letters,
    Difficulty difficulty,
    Random rng,
  ) {
    final size = difficulty.size;
    final starts = <(int, int, int, int)>[
      for (var r = 0; r < size; r++)
        for (var c = 0; c < size; c++)
          for (final (dr, dc) in difficulty.directions) (r, c, dr, dc),
    ]..shuffle(rng);

    for (final (r, c, dr, dc) in starts) {
      final endRow = r + dr * (letters.length - 1);
      final endCol = c + dc * (letters.length - 1);
      if (endRow < 0 || endRow >= size || endCol < 0 || endCol >= size) {
        continue;
      }
      final cells = <Cell>[
        for (var i = 0; i < letters.length; i++)
          (row: r + dr * i, col: c + dc * i),
      ];
      var fits = true;
      for (var i = 0; i < cells.length; i++) {
        final existing = grid[cells[i].row][cells[i].col];
        if (existing.isNotEmpty && existing != letters[i]) {
          fits = false;
          break;
        }
      }
      if (!fits) continue;
      for (var i = 0; i < cells.length; i++) {
        grid[cells[i].row][cells[i].col] = letters[i];
      }
      return cells;
    }
    return null;
  }

  /// The word spelled by [cells], read forwards or backwards, or null.
  String? match(List<Cell> cells) {
    final letters = [for (final c in cells) grid[c.row][c.col]];
    final forward = letters.join();
    if (placements.containsKey(forward)) return forward;
    final backward = letters.reversed.join();
    return placements.containsKey(backward) ? backward : null;
  }
}

/// Cells from [start] towards [end], snapped to the nearest of the eight
/// straight directions and clipped to the grid.
List<Cell> lineBetween(Cell start, Cell end, int size) {
  final dRow = end.row - start.row;
  final dCol = end.col - start.col;
  if (dRow == 0 && dCol == 0) return [start];

  final octant = (atan2(dRow, dCol) / (pi / 4)).round();
  final stepRow = sin(octant * pi / 4).round();
  final stepCol = cos(octant * pi / 4).round();
  final length = max(dRow.abs(), dCol.abs());

  final cells = <Cell>[];
  for (var i = 0; i <= length; i++) {
    final row = start.row + stepRow * i;
    final col = start.col + stepCol * i;
    if (row < 0 || row >= size || col < 0 || col >= size) break;
    cells.add((row: row, col: col));
  }
  return cells;
}
