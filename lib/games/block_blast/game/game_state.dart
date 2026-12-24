import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';

import '../services/feedback.dart';
import '../services/storage.dart';
import 'modes.dart';
import 'progress.dart';
import 'seeded_random.dart';
import 'shapes.dart';

/// Grid side length (8x8 with maximized cell sizing and low-complexity 1-4 block shapes).
const int kGridSize = 8;
const int kGridCells = kGridSize * kGridSize;

int basePoints(int lines) {
  if (lines <= 0) return 0;
  if (lines == 1) return 10;
  if (lines == 2) return 30;
  if (lines == 3) return 60;
  return 100 + 40 * (lines - 4);
}

/// Block ids for special cells (1-7 are gem colours).
const int kStone = 8;
const int kBomb = 9;
const int kLucky = 10;

/// Power-up prices in coins when the free ones and the stock run out.
const Map<String, int> kPowerPrice = {'undo': 20, 'bomb': 40, 'shuf': 30, 'hint': 15};

enum GameEventType { fx, toast, banner, rescue, burst, shake, timeUp }

enum EventKind { none, bombMode, bomb, gold, lucky }

class GameEvent {
  final GameEventType type;
  final String text;
  final Color color;
  final double size;

  /// For [GameEventType.burst]: cleared cell index -> block colour id.
  final Map<int, int> cells;

  const GameEvent(this.type,
      {this.text = '', this.color = const Color(0xFFFF6FB5), this.size = 34, this.cells = const {}});
}

/// Where a dragged piece would land and which lines it would clear.
class Preview {
  final Set<int> cells;
  final Set<int> glow;
  final bool ok;
  final int k;
  final int r;
  final int c;
  const Preview(this.cells, this.glow, this.ok, this.k, this.r, this.c);
}

/// The best move found by the Hint button.
class HintMove {
  final int slot; // 0-2 tray, -1 hold
  final Preview preview;
  const HintMove(this.slot, this.preview);
}

class GameResult {
  final bool record;
  final int prevBest;
  final int coinsEarned;
  final bool dailyBonus;
  const GameResult(this.record, this.prevBest, this.coinsEarned, this.dailyBonus);
}

class GameState extends ChangeNotifier {
  final GameMode mode;
  final int seed;
  late final SeededRandom pieceRng;
  late final SeededRandom eventRng;
  final Random miscRng = Random();

  /// Best score when this game started, for the mid-game NEW BEST! moment.
  late final int bestAtStart = bestFor(mode);
  bool newBestShown = false;

  /// Coins when the game started, to show (and double) what this game earned.
  final int coinsAtStart = Store.coins;

  GameState({this.mode = GameMode.classic, int? seed})
      : seed = seed ?? (mode == GameMode.daily ? dailySeed : Random().nextInt(0x7fffffff)) {
    pieceRng = SeededRandom(this.seed);
    eventRng = SeededRandom(this.seed ^ 0x2545F491);
    if (mode == GameMode.rush) timeLeft = kRushStart;
  }

  String get modeId => kModes[mode]!.id;

  List<int> g = List.filled(kGridCells, 0);
  List<Piece?> tray = [null, null, null];
  Piece? hold;
  int score = 0;
  int combo = 0;
  int grace = 0;
  int nextEv = 400;
  int round = 0;

  // Free power-ups for this game (the shop stock is used after these).
  int undo = 3;
  int bombs = 1;
  int shuf = 1;
  int hints = 2;
  int ad = 1;

  // Time Rush
  double timeLeft = 0;

  // Surprise events
  int? bombI;
  int bombN = 0;
  int? goldR;
  int goldN = 0;

  // Stats for this game
  int linesTotal = 0;
  int maxCombo = 0;
  int perfectCount = 0;

  Map<int, int> popping = {};
  int popId = 0;
  int lastPlaced = -1;
  Set<int> placedCells = {};
  List<String> hist = [];
  bool bombMode = false;
  bool ended = false;
  bool tutorial = false;

  final StreamController<GameEvent> _ev = StreamController<GameEvent>.broadcast();
  Stream<GameEvent> get events => _ev.stream;
  Timer? _popT;
  Timer? _chkT;

  int get coins => Store.coins;
  set coins(int v) => Store.coins = v;

  void _emit(GameEvent e) {
    if (!_ev.isClosed) _ev.add(e);
  }

  void _toast(String t) => _emit(GameEvent(GameEventType.toast, text: t));
  void _fx(String t, Color c, [double size = 34]) => _emit(GameEvent(GameEventType.fx, text: t, color: c, size: size));
  void _news(List<String> items) {
    for (final n in items) {
      _emit(GameEvent(GameEventType.banner, text: n));
    }
  }

  // ---------------- power-up counts ----------------

  /// Shown on the button: free ones left in this game + shop stock.
  int countOf(String kind) {
    switch (kind) {
      case 'undo':
        return undo + Store.inv('undo');
      case 'bomb':
        return bombs + Store.inv('bomb');
      case 'shuf':
        return shuf + Store.inv('shuf');
      default:
        return hints + Store.inv('hint');
    }
  }

  int _free(String kind) => kind == 'undo' ? undo : kind == 'bomb' ? bombs : kind == 'shuf' ? shuf : hints;

  void _setFree(String kind, int v) {
    if (kind == 'undo') {
      undo = v;
    } else if (kind == 'bomb') {
      bombs = v;
    } else if (kind == 'shuf') {
      shuf = v;
    } else {
      hints = v;
    }
  }

  /// Uses one power-up: free first, then shop stock, then coins. False if none and too few coins.
  bool _spend(String kind) {
    if (_free(kind) > 0) {
      _setFree(kind, _free(kind) - 1);
    } else if (Store.useInv(kind)) {
      // used one from the shop stock
    } else {
      final price = kPowerPrice[kind]!;
      if (coins < price) {
        _toast('Not enough coins. You need $price');
        return false;
      }
      coins = coins - price;
      _toast('Bought for $price coins');
    }
    _news(Progress.onPower());
    return true;
  }

  // ---------------- checks ----------------

  bool fits(Piece p, int r, int c) {
    for (final cell in p.shape.cells) {
      final rr = r + cell[0];
      final cc = c + cell[1];
      if (rr < 0 || cc < 0 || rr >= kGridSize || cc >= kGridSize || g[rr * kGridSize + cc] != 0) return false;
    }
    return true;
  }

  bool fitsAny(Piece? p) {
    if (p == null) return false;
    for (var r = 0; r < kGridSize; r++) {
      for (var c = 0; c < kGridSize; c++) {
        if (fits(p, r, c)) return true;
      }
    }
    return false;
  }

  bool anyMove() => tray.any(fitsAny) || fitsAny(hold);

  bool get danger {
    if (mode == GameMode.zen) return false;
    final filled = g.where((v) => v != 0).length / kGridCells;
    final fitN = tray.where(fitsAny).length + (fitsAny(hold) ? 1 : 0);
    final live = tray.where((x) => x != null).length;
    return filled > 0.62 || (live > 0 && fitN <= 1 && filled > 0.4);
  }

  (List<int>, List<int>) lineScan(List<int> grid) {
    final rows = <int>[];
    final cols = <int>[];
    for (var r = 0; r < kGridSize; r++) {
      var full = true;
      for (var c = 0; c < kGridSize; c++) {
        if (grid[r * kGridSize + c] == 0) {
          full = false;
          break;
        }
      }
      if (full) rows.add(r);
    }
    for (var c = 0; c < kGridSize; c++) {
      var full = true;
      for (var r = 0; r < kGridSize; r++) {
        if (grid[r * kGridSize + c] == 0) {
          full = false;
          break;
        }
      }
      if (full) cols.add(c);
    }
    return (rows, cols);
  }

  // ---------------- pieces ----------------

  /// Deals a new set of 3. The same amount of random numbers is used every round,
  /// so the same seed always gives the same pieces (Daily challenge).
  void genSet() {
    round++;
    final ks = [1, 2, 3, 4, 5, 6, 7]..shuffle(pieceRng);
    final deal = List<Piece?>.generate(3, (i) => Piece(pickShape(pieceRng), ks[i]));
    final backup = List<Piece>.generate(3, (i) => Piece(smallShapes[pieceRng.nextInt(smallShapes.length)], ks[i + 3]));

    final empty = g.every((v) => v == 0);
    final fitN = deal.where(fitsAny).length;
    if (!empty && fitN == 0) {
      tray = List<Piece?>.from(backup);
      return;
    }
    // Quiet help after 3 lost games in a row (not in the Daily, to keep it equal for everyone).
    if (mode != GameMode.daily && Store.loss >= 3 && fitN < 2) {
      for (var i = 0; i < 3; i++) {
        if (!fitsAny(deal[i]) && fitsAny(backup[i])) {
          deal[i] = backup[i];
          break;
        }
      }
    }
    tray = deal;
  }

  void newGame({required bool tut}) {
    if (tut && mode == GameMode.classic) {
      tutorial = true;
      const ks = [1, 5, 4, 6];
      const bottomRowStart = (kGridSize - 1) * kGridSize;
      for (var c = 0; c < kGridSize - 2; c++) {
        g[bottomRowStart + c] = ks[c % ks.length];
      }
      genSet();
      final two = shapes.indexWhere((s) => s.h == 1 && s.w == 2);
      if (two >= 0) tray[0] = Piece(two, 3);
    } else {
      genSet();
    }
  }

  Preview? previewFor(Piece p, int r, int c) {
    final cells = <int>{};
    var inside = 0;
    for (final cell in p.shape.cells) {
      final rr = r + cell[0];
      final cc = c + cell[1];
      if (rr >= 0 && rr < kGridSize && cc >= 0 && cc < kGridSize) {
        cells.add(rr * kGridSize + cc);
        inside++;
      }
    }
    if (inside == 0 || inside < p.shape.size / 2) return null;
    final ok = fits(p, r, c);
    final glow = <int>{};
    if (ok) {
      final copy = List<int>.from(g);
      for (final cell in p.shape.cells) {
        copy[(r + cell[0]) * kGridSize + c + cell[1]] = p.k;
      }
      final (rows, cols) = lineScan(copy);
      for (final rr in rows) {
        for (var x = 0; x < kGridSize; x++) {
          glow.add(rr * kGridSize + x);
        }
      }
      for (final cc in cols) {
        for (var x = 0; x < kGridSize; x++) {
          glow.add(x * kGridSize + cc);
        }
      }
      if (p.lucky) {
        for (var x = 0; x < kGridSize; x++) {
          glow.add(r * kGridSize + x);
          glow.add(x * kGridSize + c);
        }
      }
    }
    return Preview(cells, glow, ok, p.k, r, c);
  }

  // ---------------- hint ----------------

  /// Finds a good move: most lines cleared, then the spot that touches the most blocks and walls.
  HintMove? bestMove() {
    HintMove? best;
    var bestScore = -1.0;
    for (var slot = 0; slot < 3; slot++) {
      final p = tray[slot];
      if (p == null) continue;
      for (var r = 0; r < kGridSize; r++) {
        for (var c = 0; c < kGridSize; c++) {
          if (!fits(p, r, c)) continue;
          final pv = previewFor(p, r, c)!;
          final lines = pv.glow.length ~/ kGridSize;
          var touch = 0;
          for (final cell in p.shape.cells) {
            final rr = r + cell[0], cc = c + cell[1];
            for (final d in const [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
              final nr = rr + d.$1, nc = cc + d.$2;
              if (nr < 0 || nr >= kGridSize || nc < 0 || nc >= kGridSize || g[nr * kGridSize + nc] != 0) touch++;
            }
          }
          final s = lines * 100.0 + touch + p.shape.size * 0.5;
          if (s > bestScore) {
            bestScore = s;
            best = HintMove(slot, pv);
          }
        }
      }
    }
    return best;
  }

  HintMove? useHint() {
    final m = bestMove();
    if (m == null) {
      _toast('No move fits. Try a power-up!');
      return null;
    }
    if (!_spend('hint')) return null;
    Fb.sfx('event', vol: 0.4);
    notifyListeners();
    return m;
  }

  // ---------------- save / undo ----------------

  Map<String, dynamic> _core() => {
        'g': g,
        'tray': tray.map((p) => p?.toJson()).toList(),
        'hold': hold?.toJson(),
        'score': score,
        'combo': combo,
        'grace': grace,
        'bombI': bombI,
        'bombN': bombN,
        'goldR': goldR,
        'goldN': goldN,
        'nextEv': nextEv,
        'lines': linesTotal,
        'maxCombo': maxCombo,
        'perfects': perfectCount,
        'newBest': newBestShown,
      };

  void _load(Map<String, dynamic> m) {
    g = List<int>.from(m['g'] as List);
    tray = (m['tray'] as List).map((j) => Piece.fromJson(j)).toList();
    hold = null; // Hold was removed in v1.2; an old saved hold piece is dropped.
    score = m['score'] as int;
    combo = m['combo'] as int;
    grace = m['grace'] as int;
    bombI = m['bombI'] as int?;
    bombN = m['bombN'] as int;
    goldR = m['goldR'] as int?;
    goldN = m['goldN'] as int;
    nextEv = m['nextEv'] as int;
    linesTotal = (m['lines'] as int?) ?? 0;
    maxCombo = (m['maxCombo'] as int?) ?? 0;
    perfectCount = (m['perfects'] as int?) ?? 0;
    newBestShown = (m['newBest'] as bool?) ?? false;
  }

  String snap() => jsonEncode(_core());

  void _pushHist() {
    hist.add(snap());
    if (hist.length > 10) hist.removeAt(0);
  }

  /// Only Classic games can be continued later.
  void save() {
    if (ended || mode != GameMode.classic) return;
    final m = _core();
    m['undo'] = undo;
    m['bombs'] = bombs;
    m['shuf'] = shuf;
    m['hints'] = hints;
    m['ad'] = ad;
    m['hist'] = hist.length > 3 ? hist.sublist(hist.length - 3) : hist;
    Store.save = jsonEncode(m);
  }

  static GameState? fromSave() {
    final s = Store.save;
    if (s == null) return null;
    try {
      final m = jsonDecode(s) as Map<String, dynamic>;
      final loadedGrid = List<int>.from(m['g'] as List);
      if (loadedGrid.length != kGridCells) return null;
      final st = GameState();
      st._load(m);
      for (final p in st.tray) {
        if (p != null && p.s >= shapes.length) return null;
      }
      st.undo = m['undo'] as int;
      st.bombs = m['bombs'] as int;
      st.shuf = m['shuf'] as int;
      st.hints = (m['hints'] as int?) ?? 2;
      st.ad = m['ad'] as int;
      st.hist = List<String>.from(m['hist'] as List);
      return st;
    } catch (_) {
      return null;
    }
  }

  // ---------------- main move ----------------

  /// slot: 0-2 tray, -1 hold.
  bool place(int slot, int r, int c) {
    final p = slot < 0 ? hold : tray[slot];
    if (p == null || ended || !fits(p, r, c)) return false;
    _pushHist();

    placedCells = {};
    for (final cell in p.shape.cells) {
      final i = (r + cell[0]) * kGridSize + c + cell[1];
      g[i] = p.k;
      placedCells.add(i);
    }
    lastPlaced++;
    score += p.shape.size;
    if (slot < 0) {
      hold = null;
    } else {
      tray[slot] = null;
    }

    final (rows, cols) = lineScan(g);
    final clear = <int>{};
    for (final rr in rows) {
      for (var x = 0; x < kGridSize; x++) {
        clear.add(rr * kGridSize + x);
      }
    }
    for (final cc in cols) {
      for (var x = 0; x < kGridSize; x++) {
        clear.add(x * kGridSize + cc);
      }
    }
    var lines = rows.length + cols.length;
    if (p.lucky) {
      for (var x = 0; x < kGridSize; x++) {
        clear.add(r * kGridSize + x);
        clear.add(x * kGridSize + c);
      }
      if (!rows.contains(r)) lines++;
      if (!cols.contains(c)) lines++;
    }

    final defused = bombI != null && clear.contains(bombI);
    final goldHit = goldR != null && (rows.contains(goldR) || (p.lucky && r == goldR));

    var gained = 0;
    if (lines > 0) {
      combo++;
      grace = 3; // the combo lives on while a line is cleared at least every 3 moves
      maxCombo = max(maxCombo, combo);
      linesTotal += lines;
      gained = basePoints(lines) * max(1, combo);
      score += gained;
      coins = coins + lines;
      if (mode == GameMode.rush) timeLeft += kRushPerLine * lines;
    } else {
      grace--;
      if (grace <= 0) combo = 0;
    }

    popping = {};
    popId++;
    for (final i in clear) {
      if (g[i] != 0) {
        popping[i] = g[i];
        g[i] = 0;
      }
    }
    if (popping.isNotEmpty) _emit(GameEvent(GameEventType.burst, cells: Map<int, int>.from(popping)));

    final perfect = lines > 0 && g.every((v) => v == 0);
    if (perfect) {
      score += 300;
      perfectCount++;
    }
    if (defused) {
      bombI = null;
      bombN = 0;
      score += 100;
    }
    if (goldHit) {
      goldR = null;
      goldN = 0;
      score += 150;
      coins = coins + 20;
    }

    // Feedback
    if (lines > 0) {
      Fb.sfx('clear${min(combo, 5)}');
      if (lines >= 3) {
        Fb.heavy();
      } else {
        Fb.medium();
      }
      _emit(GameEvent(GameEventType.shake, size: min(18.0, 4.0 + lines * 3 + combo)));
      if (perfect) {
        // PERFECT! is shown below
      } else if (lines >= 3 || combo >= 5) {
        _fx(lines >= 4 ? 'UNSTOPPABLE!' : 'KING!', const Color(0xFFFFD43B), 54);
        Fb.sfx('king');
      } else if (lines == 2) {
        _fx('GREAT!', const Color(0xFFFFD43B), 50);
      } else if (combo >= 3) {
        _fx('NICE!', const Color(0xFFFFD43B), 50);
      } else {
        _fx('+$gained', const Color(0xFFFFFFFF), 46);
      }
    } else {
      Fb.sfx('place', vol: 0.5);
      Fb.light();
    }
    if (perfect) _fx('PERFECT!', const Color(0xFFFF6FB5), 54);
    if (defused) _fx('DEFUSED!', const Color(0xFFFFFFFF), 46);
    if (goldHit) _fx('+20 COINS', const Color(0xFFFFD43B), 46);

    // Progress: streak goal, missions, achievements
    _news(Progress.onPlace());
    if (lines > 0) {
      Store.addi('st_lines', lines);
      if (maxCombo > Store.bestCombo) Store.seti('st_combo', maxCombo);
      if (perfect) Store.addi('st_perfect', 1);
      _news(Progress.onLines(lines, combo));
    }
    if (defused) _news(Progress.onEvent('defuse'));
    if (goldHit) _news(Progress.onEvent('gold'));
    if (p.lucky) _news(Progress.onEvent('lucky'));
    _news(Progress.onScore(score, modeId));

    // Run the event timers
    if (bombI != null) {
      bombN--;
      if (bombN <= 0) _explode();
    }
    if (goldR != null && !goldHit) {
      goldN--;
      if (goldN <= 0) {
        goldR = null;
        _toast('The golden line faded away');
      }
    }

    if (!newBestShown && bestAtStart > 0 && score > bestAtStart) {
      newBestShown = true;
      Future.delayed(const Duration(milliseconds: 650), () => _fx('NEW BEST!', const Color(0xFFFF6FB5), 50));
      Fb.sfx('record');
    }

    if (tray.every((x) => x == null)) genSet();
    if (score >= nextEv) {
      nextEv += 500;
      startEvent();
    }

    if (tutorial) {
      tutorial = false;
      Store.tutDone = true;
      _toast('Nice! Fill full rows or columns to build combos');
    }

    notifyListeners();
    _schedulePop();
    save();
    checkSoon();
    return true;
  }

  void _explode() {
    final bi = bombI!;
    final br = bi ~/ kGridSize;
    final bc = bi % kGridSize;
    for (var y = -1; y <= 1; y++) {
      for (var x = -1; x <= 1; x++) {
        final rr = br + y;
        final cc = bc + x;
        if (rr >= 0 && rr < kGridSize && cc >= 0 && cc < kGridSize && g[rr * kGridSize + cc] == 0) {
          g[rr * kGridSize + cc] = kStone;
          placedCells.add(rr * kGridSize + cc);
        }
      }
    }
    g[bi] = kStone;
    bombI = null;
    bombN = 0;
    Fb.heavy();
    Fb.sfx('bomb');
    _emit(const GameEvent(GameEventType.shake, size: 18));
    _toast('The bomb went off! Stone blocks dropped in');
  }

  /// Surprise events: time bomb, golden line, lucky star.
  /// Always draws exactly two numbers so the Daily stays the same for everyone.
  void startEvent() {
    final a = eventRng.nextInt(1 << 20);
    final b = eventRng.nextInt(1 << 20);
    final empties = <int>[
      for (var i = 0; i < kGridCells; i++)
        if (g[i] == 0) i
    ];
    final goldRows = <int>[];
    for (var r = 0; r < kGridSize; r++) {
      var n = 0;
      for (var c = 0; c < kGridSize; c++) {
        if (g[r * kGridSize + c] != 0) n++;
      }
      if (n >= 2 && n <= kGridSize - 1) goldRows.add(r);
    }
    final opts = <String>['lucky'];
    if (empties.length >= 8 && bombI == null && mode != GameMode.zen) opts.addAll(['bomb', 'bomb']);
    if (goldRows.isNotEmpty && goldR == null) opts.addAll(['gold', 'gold']);
    final e = opts[a % opts.length];

    if (e == 'bomb') {
      final i = empties[b % empties.length];
      bombI = i;
      bombN = 5;
      g[i] = kBomb;
      _fx('TIME BOMB!', const Color(0xFFFF6FB5), 48);
      Fb.medium();
    } else if (e == 'gold') {
      goldR = goldRows[b % goldRows.length];
      goldN = 3;
      _fx('GOLDEN LINE!', const Color(0xFFFFD43B), 46);
    } else {
      final idx = <int>[
        for (var i = 0; i < 3; i++)
          if (tray[i] != null) i
      ];
      final i = idx.isEmpty ? 0 : idx[b % idx.length];
      tray[i] = const Piece(-1, kLucky);
      _fx('LUCKY STAR!', const Color(0xFFFFD43B), 46);
    }
    Fb.sfx('event');
  }

  EventKind get eventKind {
    if (bombMode) return EventKind.bombMode;
    if (bombI != null) return EventKind.bomb;
    if (goldR != null) return EventKind.gold;
    if (tray.any((p) => p != null && p.lucky)) return EventKind.lucky;
    return EventKind.none;
  }

  String eventText() {
    switch (eventKind) {
      case EventKind.bombMode:
        return 'Tap the board where you want the bomb';
      case EventKind.bomb:
        return 'Clear its line in $bombN ${bombN == 1 ? 'move' : 'moves'}!';
      case EventKind.gold:
        return 'Clear the golden line in $goldN for +20 coins';
      case EventKind.lucky:
        return 'Lucky star clears its row and column';
      case EventKind.none:
        return '';
    }
  }

  // ---------------- Zen and Time Rush ----------------

  /// Zen / Rush never end on a full board: the two fullest rows are cleared instead.
  void _refreshBoard() {
    final rowsByFill = List<int>.generate(kGridSize, (r) => r)
      ..sort((a, b) {
        int f(int r) => [for (var c = 0; c < kGridSize; c++) g[r * kGridSize + c]].where((v) => v != 0).length;
        return f(b).compareTo(f(a));
      });
    popping = {};
    popId++;
    for (final r in rowsByFill.take(2)) {
      for (var c = 0; c < kGridSize; c++) {
        final i = r * kGridSize + c;
        if (g[i] != 0) {
          popping[i] = g[i];
          g[i] = 0;
        }
        if (bombI == i) {
          bombI = null;
          bombN = 0;
        }
      }
    }
    if (popping.isNotEmpty) _emit(GameEvent(GameEventType.burst, cells: Map<int, int>.from(popping)));
    if (!anyMove()) genSet();
    Fb.sfx('shuffle');
    _toast('Board refreshed. Keep going!');
    notifyListeners();
    _schedulePop();
  }

  /// Called by the screen every frame in Time Rush.
  void tick(double dt) {
    if (mode != GameMode.rush || ended) return;
    final before = timeLeft;
    timeLeft = max(0.0, timeLeft - dt);
    if (before > 10 && timeLeft <= 10) Fb.sfx('danger', vol: 0.5);
    if (timeLeft <= 0) _emit(const GameEvent(GameEventType.timeUp));
  }

  // ---------------- power-ups ----------------

  bool doUndo() {
    if (hist.isEmpty) {
      _toast('Nothing to undo yet');
      return false;
    }
    if (!_spend('undo')) return false;
    _load(jsonDecode(hist.removeLast()) as Map<String, dynamic>);
    popping = {};
    placedCells = {};
    Fb.sfx('undo');
    notifyListeners();
    save();
    return true;
  }

  void shuffle() {
    if (!_spend('shuf')) return;
    _dealSmall();
  }

  void _dealSmall() {
    _pushHist();
    final ks = [1, 2, 3, 4, 5, 6, 7]..shuffle(miscRng);
    for (var t = 0; t < 60; t++) {
      tray = List<Piece?>.generate(3, (i) => Piece(smallShapes[miscRng.nextInt(smallShapes.length)], ks[i]));
      if (tray.any(fitsAny)) break;
    }
    if (!tray.any(fitsAny)) tray[0] = Piece(0, ks[0]);
    Fb.sfx('shuffle');
    notifyListeners();
    save();
    checkSoon();
  }

  /// Rescue "Free chance" after a rewarded ad: new small pieces, no cost.
  void freeChance() {
    ad--;
    _dealSmall();
  }

  bool get canBuyShuffle => coins >= kPowerPrice['shuf']!;

  void buyShuffle() {
    if (!canBuyShuffle) return;
    coins = coins - kPowerPrice['shuf']!;
    _news(Progress.onPower());
    _dealSmall();
  }

  void toggleBombMode() {
    if (bombMode) {
      bombMode = false;
      notifyListeners();
      return;
    }
    if (countOf('bomb') <= 0 && coins < kPowerPrice['bomb']!) {
      _toast('No Bombs left. You need ${kPowerPrice['bomb']} coins');
      return;
    }
    bombMode = true;
    notifyListeners();
  }

  void armBomb() {
    bombMode = true;
    notifyListeners();
  }

  void useBomb(int i) {
    bombMode = false;
    if (!_spend('bomb')) {
      notifyListeners();
      return;
    }
    _pushHist();
    final br = i ~/ kGridSize;
    final bc = i % kGridSize;
    popping = {};
    popId++;
    for (var y = -1; y <= 1; y++) {
      for (var x = -1; x <= 1; x++) {
        final rr = br + y;
        final cc = bc + x;
        if (rr >= 0 && rr < kGridSize && cc >= 0 && cc < kGridSize) {
          final j = rr * kGridSize + cc;
          if (g[j] != 0) {
            popping[j] = g[j];
            g[j] = 0;
          }
          if (bombI == j) {
            bombI = null;
            bombN = 0;
          }
        }
      }
    }
    if (popping.isNotEmpty) _emit(GameEvent(GameEventType.burst, cells: Map<int, int>.from(popping)));
    Fb.sfx('bomb');
    Fb.heavy();
    _fx('BOOM!', const Color(0xFFFF6FB5), 56);
    _emit(const GameEvent(GameEventType.shake, size: 20));
    notifyListeners();
    _schedulePop();
    save();
    checkSoon();
  }

  // ---------------- end ----------------

  GameResult finish() {
    ended = true;
    final b = bestFor(mode);
    final rec = score > b;
    if (rec) setBestFor(mode, score);
    if (mode == GameMode.classic) {
      Store.loss = score >= b * 0.6 ? 0 : Store.loss + 1;
      Store.save = null;
    }
    var dailyBonus = false;
    if (mode == GameMode.daily && score >= kDailyTarget && !dailyBonusClaimed) {
      Store.seti('daily_bonus_day', today);
      coins = coins + kDailyBonus;
      dailyBonus = true;
    }
    Store.addi('st_games', 1);
    _news(Progress.onGameEnd(modeId));
    return GameResult(rec, b, max(0, coins - coinsAtStart), dailyBonus);
  }

  void _schedulePop() {
    _popT?.cancel();
    _popT = Timer(const Duration(milliseconds: 340), () {
      popping = {};
      placedCells = {};
      notifyListeners();
    });
  }

  void checkSoon() {
    _chkT?.cancel();
    _chkT = Timer(const Duration(milliseconds: 420), () {
      if (ended || anyMove()) return;
      if (mode == GameMode.zen || mode == GameMode.rush) {
        _refreshBoard();
      } else {
        _emit(const GameEvent(GameEventType.rescue));
      }
    });
  }

  @override
  void dispose() {
    _popT?.cancel();
    _chkT?.cancel();
    _ev.close();
    super.dispose();
  }
}
