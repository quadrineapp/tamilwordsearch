import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'colors.dart';
import 'confetti.dart';
import 'effects.dart';
import 'lang.dart';
import 'mascot.dart';
import 'progress.dart';
import 'puzzle.dart';
import 'sounds.dart';
import 'ui.dart';
import 'word_list.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.category,
    required this.level,
    required this.color,
    required this.mascot,
    this.random,
  });

  final WordCategory category;
  final int level;
  final Color color;
  final MascotKind mascot;

  /// Seeded by tests; ordinary play leaves it null.
  final Random? random;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

const _cheersTamil = ['அருமை!', 'சூப்பர்!', 'கலக்கல்!', 'சபாஷ்!', 'பிரமாதம்!'];
const _cheersEnglish = [
  'Great!',
  'Super!',
  'Awesome!',
  'Well done!',
  'Brilliant!',
];

class _GameScreenState extends State<GameScreen> {
  late Puzzle _puzzle;
  late int _level = widget.level;
  final Map<String, List<Cell>> _found = {};
  List<Cell> _selection = const [];
  List<Cell> _burst = const [];
  Cell? _start;
  int? _pointer;
  Cell? _hint;
  Timer? _timer;
  Timer? _calm;
  int _seconds = 0;
  int _score = 0;
  int _combo = 0;
  int _lastFind = 0;
  int _hints = 0;
  bool _won = false;
  bool _paused = false;

  /// The latest points earned, and a count so each one animates afresh.
  int _gain = 0;
  int _gains = 0;

  /// Boosters left for this round.
  int _hintsLeft = 3;
  int _magicLeft = 1;
  int _freezeLeft = 1;

  /// Seconds the clock stays stopped.
  int _frozen = 0;
  Mood _mood = Mood.idle;
  String _says = '';

  @override
  void initState() {
    super.initState();
    _newGame();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _calm?.cancel();
    super.dispose();
  }

  void _newGame() {
    _puzzle = Puzzle.generate(
      widget.category.words,
      difficultyFor(_level),
      random: widget.random,
    );
    _found.clear();
    _clearSelection();
    _hint = null;
    _seconds = 0;
    _score = 0;
    _combo = 0;
    _lastFind = 0;
    _hints = 0;
    _won = false;
    _paused = false;
    _gains = 0;
    _hintsLeft = 3;
    _magicLeft = 1;
    _freezeLeft = 1;
    _frozen = 0;
    _mood = Mood.idle;
    _says = tr('சொற்களைத் தேடுங்கள்!', 'Find the words!');
    _calm?.cancel();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_paused) return;
      setState(() => _frozen > 0 ? _frozen-- : _seconds++);
    });
  }

  /// Shows a reaction, then settles back.
  void _react(Mood mood, String says) {
    _mood = mood;
    _says = says;
    _calm?.cancel();
    _calm = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _mood = Mood.idle);
    });
  }

  Cell _cellAt(Offset position, double extent) {
    final cell = extent / _puzzle.size;
    int index(double v) => (v / cell).floor().clamp(0, _puzzle.size - 1);
    return (row: index(position.dy), col: index(position.dx));
  }

  void _clearSelection() {
    _selection = const [];
    _start = null;
    _pointer = null;
  }

  void _finishSelection() {
    final word = _puzzle.match(_selection);
    final cells = _selection;
    setState(_clearSelection);
    if (word != null && !_found.containsKey(word)) {
      _collect(word, cells);
    } else if (word == null && cells.length > 1) {
      Sounds.play('error');
      setState(() {
        _combo = 0;
        _react(Mood.oops, tr('அடடா! மீண்டும் முயலுங்கள்.', 'Oops! Try again.'));
      });
    }
  }

  void _collect(String word, List<Cell> cells) {
    setState(() {
      _found[word] = cells;
      if (_hint == _puzzle.placements[word]!.first) _hint = null;
      // Finds in quick succession multiply the points.
      _combo = _combo > 0 && _seconds - _lastFind <= 10
          ? min(_combo + 1, 5)
          : 1;
      _lastFind = _seconds;
      _gain = cells.length * 10 * _combo;
      _score += _gain;
      _gains++;
      _burst = cells;
      _react(
        Mood.happy,
        '${(Lang.english ? _cheersEnglish : _cheersTamil)[_found.length % 5]}'
        '${_combo > 1 ? '  🔥x$_combo' : ''}',
      );
    });
    HapticFeedback.mediumImpact();
    Sounds.play('found');
    if (_found.length == _puzzle.placements.length) _win();
  }

  String? get _nextWord {
    for (final word in _puzzle.placements.keys) {
      if (!_found.containsKey(word)) return word;
    }
    return null;
  }

  /// Marks the first letter of one unfound word, at the cost of a star.
  void _showHint() {
    final word = _nextWord;
    if (word == null || _hintsLeft == 0) return;
    final first = _puzzle.placements[word]!.first;
    if (_hint == first) return;
    Sounds.play('hint');
    setState(() {
      _hint = first;
      _hints++;
      _hintsLeft--;
      _react(
        Mood.idle,
        tr('"$word" இங்கே தொடங்குகிறது!', '"$word" starts here!'),
      );
    });
  }

  /// Finds a whole word for the player, once a round.
  void _useMagic() {
    final word = _nextWord;
    if (word == null || _magicLeft == 0 || _won) return;
    _magicLeft--;
    _hints++;
    _clearSelection();
    _collect(word, _puzzle.placements[word]!);
  }

  /// Stops the clock for a while, once a round.
  void _useFreeze() {
    if (_freezeLeft == 0 || _won) return;
    Sounds.play('hint');
    setState(() {
      _freezeLeft--;
      _frozen = 15;
      _react(
        Mood.happy,
        tr('நேரம் 15 விநாடி நின்றது!', 'Clock stopped for 15s!'),
      );
    });
  }

  Future<void> _win() async {
    _timer?.cancel();
    final stars = starsFor(
      seconds: _seconds,
      words: _puzzle.placements.length,
      hints: _hints,
    );
    setState(() => _won = true);
    Sounds.play('level');
    final progress = await Progress.load();
    await progress.record(widget.category.id, _level, stars, _score);
    if (!mounted) return;

    final next = await showPopup<int>(
      context,
      _WinCard(
        mascot: widget.mascot,
        stars: stars,
        score: _score,
        best: progress.best(widget.category.id, _level),
        level: _level,
      ),
    );
    if (!mounted) return;
    if (next == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _level = next;
        _newGame();
      });
    }
  }

  Future<void> _pause() async {
    if (_won) return;
    setState(() {
      _paused = true;
      _clearSelection();
    });
    final choice = await showPopup<String>(context, const _PauseCard());
    if (!mounted) return;
    switch (choice) {
      case 'restart':
        setState(_newGame);
      case 'quit':
        Navigator.of(context).pop();
      default:
        setState(() => _paused = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // The system back gesture opens the menu instead of losing the round.
      canPop: _won,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _pause();
      },
      child: Scaffold(
        body: Stack(
          children: [
            Scenery(
              sky: widget.color,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
                  child: Column(
                    children: [
                      _hud(),
                      const SizedBox(height: 8),
                      _targets(),
                      const SizedBox(height: 4),
                      _stage(),
                      Expanded(
                        child: Center(
                          child: AspectRatio(aspectRatio: 1, child: _board()),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _boosters(),
                    ],
                  ),
                ),
              ),
            ),
            if (_won) const Positioned.fill(child: Confetti()),
          ],
        ),
      ),
    );
  }

  /// Pause, level, the star track and the score.
  Widget _hud() {
    final time =
        '${_seconds ~/ 60}:${(_seconds % 60).toString().padLeft(2, '0')}';
    final words = _puzzle.placements.length;
    return Row(
      spacing: 8,
      children: [
        RoundButton(
          key: const Key('pause'),
          label: tr('இடைநிறுத்தம்', 'Pause'),
          icon: Icons.pause_rounded,
          size: 40,
          onTap: _pause,
        ),
        Expanded(
          child: Column(
            spacing: 3,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  spacing: 6,
                  children: [
                    Capsule(
                      icon: '🚩',
                      text: tr('நிலை $_level', 'Level $_level'),
                    ),
                    Capsule(icon: _frozen > 0 ? '❄️' : '⏱', text: time),
                  ],
                ),
              ),
              StarTrack(
                left: (1 - _seconds / (words * 40)).clamp(0.0, 1.0),
                stars: starsFor(seconds: _seconds, words: words, hints: _hints),
              ),
            ],
          ),
        ),
        ScoreMedal(score: _score),
      ],
    );
  }

  /// The words still to be caught.
  Widget _targets() {
    final order = _found.keys.toList();
    return Container(
      height: 86,
      width: double.infinity,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: kInk.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white70, width: 2),
      ),
      child: LayoutBuilder(
        builder: (context, box) => FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: box.maxWidth,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                for (final word in _puzzle.placements.keys)
                  WordCard(
                    word: word,
                    color: _found.containsKey(word)
                        ? kCandy[order.indexOf(word) % kCandy.length]
                        : null,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The mascot, and beside it the word being traced or what it has to say.
  Widget _stage() {
    final traced = [for (final c in _selection) _puzzle.grid[c.row][c.col]]
        .join();
    return SizedBox(
      height: 70,
      child: Row(
        children: [
          Mascot(kind: widget.mascot, mood: _mood, size: 66),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: traced.isEmpty
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _says,
                          style: const TextStyle(
                            color: kInk,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    : OutlinedText(
                        traced,
                        size: 34,
                        color: const Color(0xFFFFE14D),
                      ),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
    );
  }

  Widget _board() {
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: const Color(0xFFD9B98A),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFA86326), width: 5),
        boxShadow: const [
          BoxShadow(color: Color(0xFF6E3B12), offset: Offset(0, 6)),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _grid(),
          if (_gains > 0) ...[
            Burst(
              key: ValueKey('burst$_gains'),
              cells: _burst,
              size: _puzzle.size,
            ),
            _floatingPoints(),
          ],
        ],
      ),
    );
  }

  Widget _floatingPoints() {
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        key: ValueKey(_gains),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1000),
        builder: (context, t, child) => t >= 1
            ? const SizedBox()
            : Align(
                alignment: Alignment(0, 0.2 - t * 0.9),
                child: Opacity(
                  opacity: (2 - 2 * t).clamp(0.0, 1.0),
                  child: Transform.scale(scale: 0.6 + t * 0.6, child: child),
                ),
              ),
        child: OutlinedText(
          '+$_gain',
          size: 54,
          color: const Color(0xFFFFD93D),
        ),
      ),
    );
  }

  Widget _boosters() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Booster(
          key: const Key('hint'),
          icon: Icons.lightbulb_rounded,
          name: tr('குறிப்பு', 'Hint'),
          color: const Color(0xFFF2A900),
          left: _hintsLeft,
          onTap: _showHint,
        ),
        Booster(
          key: const Key('magic'),
          icon: Icons.auto_fix_high_rounded,
          name: tr('மந்திரம்', 'Magic'),
          color: const Color(0xFF9B5DE5),
          left: _magicLeft,
          onTap: _useMagic,
        ),
        Booster(
          key: const Key('freeze'),
          icon: Icons.ac_unit_rounded,
          name: tr('உறைவு', 'Freeze'),
          color: const Color(0xFF2F9BFF),
          left: _freezeLeft,
          onTap: _useFreeze,
        ),
      ],
    );
  }

  Widget _grid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final extent = constraints.maxWidth;
        final size = _puzzle.size;
        final cell = extent / size;
        final found = {for (final cells in _found.values) ...cells};
        final selected = _selection.toSet();

        return Listener(
          key: const Key('grid'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) {
            // Ignore extra fingers while one is already dragging.
            if (_pointer != null || _won) return;
            _pointer = e.pointer;
            Sounds.play('tap');
            setState(() {
              _start = _cellAt(e.localPosition, extent);
              _selection = [_start!];
            });
          },
          onPointerMove: (e) {
            if (e.pointer != _pointer) return;
            final line = lineBetween(
              _start!,
              _cellAt(e.localPosition, extent),
              size,
            );
            setState(() => _selection = line);
          },
          onPointerUp: (e) {
            if (e.pointer == _pointer) _finishSelection();
          },
          onPointerCancel: (e) {
            if (e.pointer == _pointer) setState(_clearSelection);
          },
          child: CustomPaint(
            foregroundPainter: TrailPainter(_selection, size),
            child: Column(
              children: [
                for (var row = 0; row < size; row++)
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var col = 0; col < size; col++)
                          Expanded(
                            child: _DropIn(
                              key: ValueKey((_puzzle, row, col)),
                              order: row + col,
                              child: Jewel(
                                letter: _puzzle.grid[row][col],
                                cell: cell,
                                selected: selected.contains((
                                  row: row,
                                  col: col,
                                )),
                                found: found.contains((row: row, col: col)),
                                hinted: _hint == (row: row, col: col),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Lets a tile fall into place, a little after the ones before it.
class _DropIn extends StatelessWidget {
  const _DropIn({super.key, required this.order, required this.child});

  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final total = 300 + order * 35;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(order * 35 / total, 1, curve: Curves.easeOutBack),
      builder: (context, v, child) => Transform.scale(scale: v, child: child),
      child: child,
    );
  }
}

class _PauseCard extends StatelessWidget {
  const _PauseCard();

  @override
  Widget build(BuildContext context) {
    Widget choice(String value, String text, Color color) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: GameButton(
        color: color,
        onTap: () => Navigator.pop(context, value),
        child: SizedBox(
          width: 180,
          child: Text(text, style: const TextStyle(fontSize: 18)),
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Ribbon(tr('இடைநிறுத்தம்', 'Paused')),
        const SizedBox(height: 14),
        choice('resume', tr('தொடரு', 'Resume'), const Color(0xFF22B573)),
        choice(
          'restart',
          tr('மீண்டும் தொடங்கு', 'Restart'),
          const Color(0xFFFF8A00),
        ),
        choice('quit', tr('வெளியேறு', 'Quit'), const Color(0xFFFF4D6D)),
      ],
    );
  }
}

/// Pops with the next level to play, or null to go back to the map.
class _WinCard extends StatelessWidget {
  const _WinCard({
    required this.mascot,
    required this.stars,
    required this.score,
    required this.best,
    required this.level,
  });

  final MascotKind mascot;
  final int stars;
  final int score;
  final int best;
  final int level;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Ribbon(tr('வாழ்த்துகள்!', 'You win!'), size: 26),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 3; i++)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 500 + i * 300),
                curve: Curves.elasticOut,
                builder: (context, v, child) =>
                    Transform.scale(scale: v, child: child),
                child: Icon(
                  Icons.star_rounded,
                  size: i == 1 ? 90 : 68,
                  color: i < stars ? const Color(0xFFFFB400) : Colors.black12,
                ),
              ),
          ],
        ),
        Mascot(kind: mascot, mood: Mood.happy, size: 104),
        const SizedBox(height: 6),
        Capsule(icon: '💰', text: '$score'),
        const SizedBox(height: 4),
        Text(
          tr('சிறந்தது: $best', 'Best: $best'),
          style: const TextStyle(color: kInk, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        if (level < kLevelCount)
          GameButton(
            key: const Key('next'),
            color: const Color(0xFF22B573),
            onTap: () => Navigator.pop(context, level + 1),
            child: Text(
              tr('அடுத்த நிலை ▶', 'Next level ▶'),
              style: const TextStyle(fontSize: 20),
            ),
          ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            GameButton(
              color: const Color(0xFFFF8A00),
              onTap: () => Navigator.pop(context, level),
              child: Text(tr('மீண்டும்', 'Replay')),
            ),
            GameButton(
              color: const Color(0xFF2F9BFF),
              onTap: () => Navigator.pop(context),
              child: Text(tr('வரைபடம்', 'Map')),
            ),
          ],
        ),
      ],
    );
  }
}
