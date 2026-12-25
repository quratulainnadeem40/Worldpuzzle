import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../game/game_state.dart';
import '../game/modes.dart';
import '../services/ads.dart';
import '../game/shapes.dart';
import '../services/feedback.dart';
import '../services/storage.dart';
import '../theme.dart';
import '../widgets/block_painter.dart';
import '../widgets/confetti.dart';
import '../widgets/sheets.dart';
import '../util.dart';
import '../widgets/ui.dart';
import 'shop_screen.dart';

class GameScreen extends StatefulWidget {
  final bool resume;
  final GameMode mode;
  const GameScreen({super.key, this.resume = false, this.mode = GameMode.classic});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

// ---------------- scene data ----------------

class _Slot {
  final double x, y, w, h;
  final int key; // 0-2 tray
  const _Slot(this.x, this.y, this.w, this.h, this.key);
  bool hit(Offset p) => p.dx >= x && p.dx <= x + w && p.dy >= y - 10 && p.dy <= y + h;
}

class _Pop {
  final int i, k;
  final double t;
  _Pop(this.i, this.k, this.t);
}

class _Part {
  double x, y, vx, vy, life, rot;
  final double maxLife, size, vr;
  final int k; // 0 = white star
  _Part(this.x, this.y, this.vx, this.vy, this.life, this.size, this.k, this.rot, this.vr) : maxLife = life;
}

class _Word {
  final int id;
  final String text;
  final double size;
  final Color hint;
  _Word(this.id, this.text, this.size, this.hint);
}

/// Everything the canvas needs: layout, animations and drag state.
class _Scene {
  double w = 360, bs = 340, pad = 10, gap = 2, cs = 32, tc = 22, trayY = 354, trayH = 130, boardX = 0;
  List<_Slot> slots = [];

  final List<_Pop> pops = [];
  final Map<int, double> drops = {};
  final List<_Part> parts = [];
  double shakeT = 0, shakeM = 0, trayAnim = -1e9, lastT = 0;
  bool danger = false;

  Piece? dragPiece;
  int? dragKey;

  // Hint: the suggested move glows for a few seconds
  Preview? hint;
  int? hintSlot;
  double hintT = -1e9;
  bool hintOn(double t) => hint != null && t - hintT < 3200;
  Offset dragPos = Offset.zero;
  Preview? preview;
  int? sel;

  double get height => trayY + trayH;
  double get step => cs + gap;

  Offset cellXY(int i) => Offset(boardX + pad + (i % kGridSize) * step, pad + (i ~/ kGridSize) * step);

  void layout(double width, double freeHeight) {
    bs = max(220.0, min(width, (freeHeight - 10) / 1.28)).floorToDouble();
    w = max(width, bs);
    pad = 5.0;
    gap = 1.8;
    cs = (bs - pad * 2 - gap * (kGridSize - 1)) / kGridSize;
    tc = (cs * 0.72).floorToDouble();
    trayY = bs + 12;
    trayH = min(180.0, max(106.0, bs * 0.34)).roundToDouble();
    boardX = (w - bs) / 2;
    // Three pieces, all the same size.
    const g = 8.0;
    final sw = (w - g * 2) / 3;
    slots = [
      for (var i = 0; i < 3; i++) _Slot((sw + g) * i, trayY, sw, trayH, i),
    ];
  }

  void burst(int i, int k, {int n = 6}) {
    final rng = Random();
    final p = cellXY(i);
    final cx = p.dx + cs / 2, cy = p.dy + cs / 2;
    for (var j = 0; j < n; j++) {
      final a = rng.nextDouble() * pi * 2;
      final sp = 120 + rng.nextDouble() * 260;
      parts.add(_Part(cx, cy, cos(a) * sp, sin(a) * sp - 180, 0.7 + rng.nextDouble() * 0.4, cs * (0.16 + rng.nextDouble() * 0.18),
          j % 4 == 0 ? 0 : k, rng.nextDouble() * 6, (rng.nextDouble() - 0.5) * 12));
    }
    if (parts.length > 700) parts.removeRange(0, parts.length - 700);
  }
}

// ---------------- canvas painter ----------------

class _GamePainter extends CustomPainter {
  final _Scene s;
  final GameState st;
  final double Function() now;
  final bool bombMode;
  _GamePainter(this.s, this.st, this.now, this.bombMode, {required Listenable repaint}) : super(repaint: repaint);

  RRect _rr(double x, double y, double w, double h, double r) => RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r));

  @override
  void paint(Canvas canvas, Size size) {
    final t = now();
    final dt = s.lastT == 0 ? 0.016 : min(0.05, (t - s.lastT) / 1000);
    s.lastT = t;

    canvas.save();
    if (s.shakeM > 0) {
      final e = (t - s.shakeT) / 400;
      if (e < 1) {
        final m = s.shakeM * (1 - e);
        final r = Random();
        canvas.translate((r.nextDouble() - 0.5) * m, (r.nextDouble() - 0.5) * m);
      } else {
        s.shakeM = 0;
      }
    }
    _board(canvas, t);
    _tray(canvas, t);
    _particles(canvas, dt);
    _drag(canvas);
    canvas.restore();
  }

  void _board(Canvas c, double t) {
    final x = s.boardX, bs = s.bs, pad = s.pad, cs = s.cs;
    final outer = _rr(x, 0, bs, bs, 10);
    // crisp drop shadow
    c.drawRRect(outer.shift(const Offset(0, 6)), Paint()
      ..color = const Color(0x66000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
    // dark navy outer frame matching Hungry Studio Block Blast
    c.drawRRect(
        outer,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [P.frameTop, P.frameBottom])
              .createShader(outer.outerRect));
    // sunken grid well
    final inner = _rr(x + pad * 0.55, pad * 0.55, bs - pad * 1.1, bs - pad * 1.1, 8);
    c.drawRRect(
        inner,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [P.wellTop, P.wellBottom])
              .createShader(inner.outerRect));

    if (s.danger) {
      final a = 0.45 + 0.35 * sin(t / 180);
      c.drawRRect(
          _rr(x + 2, 2, bs - 4, bs - 4, 10),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5
            ..color = P.danger.withAlpha((a * 255).round())
            ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 5));
    }

    // sockets
    final sockPaint = Paint();
    final r = cs * 0.08;
    for (var i = 0; i < kGridCells; i++) {
      final p = s.cellXY(i);
      final gold = st.goldR != null && i ~/ kGridSize == st.goldR;
      sockPaint.color = gold ? const Color(0x38FFD43B) : const Color(0x16000000);
      c.drawRRect(_rr(p.dx, p.dy, cs, cs, r), sockPaint);
      sockPaint.color = gold ? const Color(0x28FFD43B) : const Color(0x12FFFFFF);
      c.drawRRect(_rr(p.dx + 0.8, p.dy + 0.8, cs - 1.6, cs - 1.6, r), sockPaint);
      if (gold) {
        final a = 0.6 + 0.4 * sin(t / 200 + i);
        c.drawRRect(
            _rr(p.dx + 1, p.dy + 1, cs - 2, cs - 2, r),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = P.gold.withAlpha((a * 255).round()));
      }
    }

    // blocks
    final pv = s.preview;
    final glow = (pv != null && pv.ok) ? pv.glow : null;
    for (var i = 0; i < kGridCells; i++) {
      final v = st.g[i];
      if (v == 0) continue;
      final p = s.cellXY(i);
      var size = cs, ox = 0.0, oy = 0.0;
      final d = s.drops[i];
      if (d != null) {
        final e = min(1.0, (t - d) / 320);
        final sc = 1 - 0.28 * exp(-6 * e) * cos(e * 14);
        size = cs * sc;
        ox = (cs - size) / 2;
        oy = (cs - size) / 2;
        if (e >= 1) s.drops.remove(i);
      }
      final lit = glow != null && glow.contains(i);
      final k = lit ? pv!.k : v;
      if (v == 9) {
        paintSpecial(c, p.dx + ox, p.dy + oy, size, 9, label: '${st.bombN}');
      } else if (v == 10) {
        paintSpecial(c, p.dx + ox, p.dy + oy, size, 10);
      } else {
        paintBlock(c, p.dx + ox, p.dy + oy, size, k);
      }
      if (lit) {
        final a = 0.25 + 0.2 * sin(t / 90);
        c.drawRRect(_rr(p.dx, p.dy, cs, cs, cs * 0.14), Paint()..color = Colors.white.withAlpha((a * 255).round()));
      }
    }

    // ghost preview
    if (pv != null) {
      for (final i in pv.cells) {
        if (st.g[i] != 0) continue;
        final p = s.cellXY(i);
        if (pv.ok) {
          paintBlock(c, p.dx, p.dy, cs, pv.k, alpha: 0.42);
          if (glow != null && glow.contains(i)) c.drawRRect(_rr(p.dx, p.dy, cs, cs, cs * 0.14), Paint()..color = const Color(0x59FFFFFF));
        } else {
          c.drawRRect(_rr(p.dx, p.dy, cs, cs, cs * 0.14), Paint()..color = const Color(0x4DFF4D6D));
        }
      }
    }

    // hint ghost
    if (s.hintOn(t) && pv == null) {
      final h = s.hint!;
      final a = 0.3 + 0.3 * (0.5 + 0.5 * sin(t / 140));
      for (final i in h.cells) {
        if (st.g[i] != 0) continue;
        final p = s.cellXY(i);
        paintBlock(c, p.dx, p.dy, cs, h.k, alpha: a);
        c.drawRRect(
            _rr(p.dx + 1, p.dy + 1, cs - 2, cs - 2, cs * 0.14),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5
              ..color = P.gold.withAlpha((a * 255).round()));
      }
    }

    if (bombMode) {
      final a = 0.18 + 0.1 * sin(t / 150);
      c.drawRRect(outer, Paint()..color = P.danger.withAlpha((a * 255).round()));
    }

    // clearing blocks: flash white, swell, then shrink away
    s.pops.removeWhere((pp) => (t - pp.t) / 380 >= 1);
    for (final pp in s.pops) {
      final e = (t - pp.t) / 380;
      final p = s.cellXY(pp.i);
      final sc = e < 0.25 ? 1 + e * 0.6 : 1.15 * (1 - (e - 0.25) / 0.75);
      final size = cs * max(0.0, sc);
      paintBlock(c, p.dx + (cs - size) / 2, p.dy + (cs - size) / 2, size, pp.k, alpha: 1 - e * 0.3);
      if (e < 0.3) {
        c.drawRRect(_rr(p.dx, p.dy, cs, cs, cs * 0.14), Paint()..color = Colors.white.withAlpha(((0.3 - e) / 0.3 * 0.8 * 255).round()));
      }
    }
  }

  void _tray(Canvas c, double t) {
    final age = min(1.0, (t - s.trayAnim) / 350);
    for (final sl in s.slots) {
      final p = st.tray[sl.key];
      if (s.sel == sl.key) {
        final box = _rr(sl.x + 2, sl.y + 2, sl.w - 4, sl.h - 4, 16);
        c.drawRRect(box, Paint()..color = const Color(0x26FFD43B));
        c.drawRRect(
            box,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = P.gold);
      }
      if (s.hintOn(t) && s.hintSlot == sl.key && s.dragPiece == null) {
        final a = 0.5 + 0.5 * sin(t / 140);
        c.drawRRect(
            _rr(sl.x + 2, sl.y + 2, sl.w - 4, sl.h - 4, 16),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = P.gold.withAlpha((80 + a * 175).round()));
      }
      if (p == null || s.dragKey == sl.key) continue;
      final sh = p.shape;
      final fit = st.fitsAny(p);
      final tc = min(s.tc, min((sl.w - 12) / sh.w - 2, (sl.h - 14) / sh.h - 2));
      final g = max(1.5, tc * 0.06);
      final sc = 1 - pow(1 - age, 3).toDouble();
      final pw = sh.w * tc + (sh.w - 1) * g, ph = sh.h * tc + (sh.h - 1) * g;
      final bx = sl.x + (sl.w - pw * sc) / 2, by = sl.y + (sl.h - ph * sc) / 2;
      c.save();
      c.translate(bx, by);
      c.scale(max(0.001, sc));
      for (final cell in sh.cells) {
        final px = cell[1] * (tc + g), py = cell[0] * (tc + g);
        if (p.k == 10) {
          paintSpecial(c, px, py, tc, 10, alpha: fit ? 1 : 0.35);
        } else {
          paintBlock(c, px, py, tc, p.k, alpha: fit ? 1 : 0.35);
        }
      }
      c.restore();
    }
  }

  void _drag(Canvas c) {
    final p = s.dragPiece;
    if (p == null) return;
    final shadow = Paint()
      ..color = const Color(0x73000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    for (final cell in p.shape.cells) {
      final x = s.dragPos.dx + cell[1] * s.step, y = s.dragPos.dy + cell[0] * s.step;
      c.drawRRect(_rr(x, y + 10, s.cs, s.cs, s.cs * 0.14), shadow);
    }
    for (final cell in p.shape.cells) {
      final x = s.dragPos.dx + cell[1] * s.step, y = s.dragPos.dy + cell[0] * s.step;
      if (p.k == 10) {
        paintSpecial(c, x, y, s.cs, 10);
      } else {
        paintBlock(c, x, y, s.cs, p.k);
      }
    }
  }

  void _particles(Canvas c, double dt) {
    s.parts.removeWhere((p) => p.life <= 0);
    final star = Paint()..color = Colors.white;
    for (final p in s.parts) {
      p.vy += 900 * dt;
      p.vx *= 0.99;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.life -= dt;
      p.rot += p.vr * dt;
      if (p.life <= 0) continue;
      final a = min(1.0, p.life / p.maxLife * 1.5);
      c.save();
      c.translate(p.x, p.y);
      c.rotate(p.rot);
      if (p.k == 0) {
        star.color = Colors.white.withAlpha((a * 255).round());
        final path = Path();
        final r = p.size * 0.6;
        for (var i = 0; i < 8; i++) {
          final rad = i.isOdd ? r * 0.4 : r;
          final an = i * pi / 4;
          if (i == 0) {
            path.moveTo(cos(an) * rad, sin(an) * rad);
          } else {
            path.lineTo(cos(an) * rad, sin(an) * rad);
          }
        }
        path.close();
        c.drawPath(path, star);
      } else {
        paintBlock(c, -p.size / 2, -p.size / 2, p.size, p.k, alpha: a, symbols: false);
      }
      c.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _GamePainter old) => true;
}

class _Down {
  final int key;
  final Piece piece;
  final Offset start;
  final bool touch;
  bool moved = false;
  _Down(this.key, this.piece, this.start, this.touch);
}

// ---------------- screen ----------------

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late GameState st;
  StreamSubscription<GameEvent>? sub;
  late final Ticker _ticker;
  final ValueNotifier<int> _frame = ValueNotifier(0);
  final Stopwatch _clock = Stopwatch()..start();
  final _Scene sc = _Scene();

  double now() => _clock.elapsedMicroseconds / 1000.0;

  int _seenPlaced = -1;
  int _seenRound = -1;
  _Down? _down;

  final List<_Word> words = [];
  int wordId = 0;
  String? toast;
  Timer? toastT;
  bool showRescue = false;
  bool showPause = false;
  GameResult? result;
  bool doubled = false;

  // Achievement / mission / streak messages shown one after another at the top
  final List<String> _bannerQueue = [];
  String? banner;
  int bannerId = 0;

  Timer? _rushT;
  double _lastActive = 0;

  @override
  void initState() {
    super.initState();
    GameState? loaded;
    if (widget.resume && widget.mode == GameMode.classic) loaded = GameState.fromSave();
    if (loaded == null) {
      loaded = GameState(mode: widget.mode);
      loaded.newGame(tut: !Store.tutDone && widget.mode == GameMode.classic);
    }
    st = loaded;
    _seenPlaced = st.lastPlaced;
    _seenRound = st.round;
    sc.trayAnim = now();
    st.addListener(_onState);
    sub = st.events.listen(_onEvent);
    sc.danger = st.danger;
    st.save();
    st.checkSoon();
    if (st.tutorial) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _toast('Drag the yellow piece into the gap at the bottom'));
    }
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_onTick)..start();
    _lastActive = now();
    if (st.mode == GameMode.rush) {
      _rushT = Timer.periodic(const Duration(milliseconds: 100), (_) {
        if (!mounted || showPause || showRescue || result != null) return;
        st.tick(0.1);
        setState(() {});
      });
    }
  }

  // ---------------- battery saving ----------------

  /// True while anything on the canvas is moving. When nothing moves for a moment the
  /// frame ticker stops, so an idle game uses almost no battery.
  bool _animating() {
    final t = now();
    return sc.dragPiece != null ||
        sc.pops.isNotEmpty ||
        sc.parts.isNotEmpty ||
        sc.drops.isNotEmpty ||
        sc.shakeM > 0 ||
        t - sc.trayAnim < 450 ||
        sc.danger ||
        sc.preview != null ||
        sc.hintOn(t) ||
        st.goldR != null ||
        st.bombMode ||
        st.tutorial;
  }

  void _onTick(Duration _) {
    _frame.value++;
    if (_animating()) {
      _lastActive = now();
    } else if (now() - _lastActive > 1200) {
      _ticker.stop();
    }
  }

  void _wake() {
    _lastActive = now();
    if (!_ticker.isActive && mounted) _ticker.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _wake();
    } else {
      if (_ticker.isActive) _ticker.stop();
      st.save();
      if (state == AppLifecycleState.paused && result == null && !showRescue) {
        setState(() => showPause = true);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _rushT?.cancel();
    _ticker.dispose();
    _frame.dispose();
    toastT?.cancel();
    sub?.cancel();
    st.removeListener(_onState);
    st.dispose();
    super.dispose();
  }

  void _onState() {
    if (!mounted) return;
    _wake();
    final t = now();
    if (st.lastPlaced != _seenPlaced) {
      _seenPlaced = st.lastPlaced;
      sc.hint = null;
      for (final i in st.placedCells) {
        sc.drops[i] = t;
      }
    }
    if (st.round != _seenRound) {
      _seenRound = st.round;
      sc.trayAnim = t;
    }
    final d = st.danger;
    if (d && !sc.danger) {
      Fb.medium();
      Fb.sfx('danger', vol: 0.5);
    }
    sc.danger = d;
    setState(() {});
  }

  void _onEvent(GameEvent e) {
    if (!mounted) return;
    _wake();
    switch (e.type) {
      case GameEventType.banner:
        _bannerQueue.add(e.text);
        if (banner == null) _nextBanner();
        break;
      case GameEventType.timeUp:
        if (result == null) _endGame();
        break;
      case GameEventType.fx:
        final w = _Word(wordId++, e.text, e.size, e.color);
        setState(() => words.add(w));
        Timer(const Duration(milliseconds: 1150), () {
          if (mounted) setState(() => words.remove(w));
        });
        break;
      case GameEventType.toast:
        _toast(e.text);
        break;
      case GameEventType.rescue:
        Fb.sfx('danger');
        Fb.heavy();
        setState(() => showRescue = true);
        break;
      case GameEventType.burst:
        final t = now();
        final many = e.cells.length > 20;
        e.cells.forEach((i, k) {
          sc.pops.add(_Pop(i, k, t));
          sc.drops.remove(i);
          sc.burst(i, k, n: many ? 4 : 6);
        });
        break;
      case GameEventType.shake:
        sc.shakeT = now();
        sc.shakeM = e.size;
        break;
    }
  }

  void _nextBanner() {
    if (!mounted) return;
    if (_bannerQueue.isEmpty) {
      setState(() => banner = null);
      return;
    }
    final text = _bannerQueue.removeAt(0);
    Fb.sfx('event', vol: 0.4);
    setState(() {
      banner = text;
      bannerId++;
    });
    Timer(const Duration(milliseconds: 2300), _nextBanner);
  }

  void _toast(String t) {
    toastT?.cancel();
    setState(() => toast = t);
    toastT = Timer(const Duration(milliseconds: 2000), () {
      if (mounted) setState(() => toast = null);
    });
  }

  // ---------------- input ----------------

  Piece? _pieceAt(int key) => st.tray[key];

  void _pointerDown(PointerDownEvent e) {
    _wake();
    if (st.ended) return;
    final p = e.localPosition;
    if (p.dy < sc.bs) {
      final c = ((p.dx - sc.boardX - sc.pad) / sc.step).floor();
      final r = ((p.dy - sc.pad) / sc.step).floor();
      if (r < 0 || r >= kGridSize || c < 0 || c >= kGridSize) return;
      final i = r * kGridSize + c;
      if (st.bombMode) {
        st.useBomb(i);
        return;
      }
      final key = sc.sel;
      if (key == null) return;
      final piece = _pieceAt(key);
      if (piece == null) return;
      final rr = min(r, kGridSize - piece.shape.h);
      final cc = min(c, kGridSize - piece.shape.w);
      sc.sel = null;
      if (!st.place(key, rr, cc)) {
        Fb.medium();
        Fb.sfx('place', vol: 0.25);
        _toast('It doesn\'t fit there');
      }
      setState(() {});
      return;
    }
    _Slot? hit;
    for (final sl in sc.slots) {
      if (sl.hit(p)) {
        hit = sl;
        break;
      }
    }
    if (hit == null) return;
    final piece = _pieceAt(hit.key);
    if (piece == null) return;
    if (st.bombMode) st.toggleBombMode();
    _down = _Down(hit.key, piece, p, e.kind != PointerDeviceKind.mouse);
    Fb.sfx('pick', vol: 0.5);
    Fb.light();
  }

  void _pointerMove(PointerMoveEvent e) {
    final d = _down;
    if (d == null) return;
    final p = e.localPosition;
    if (!d.moved && (p - d.start).distance > 6) {
      d.moved = true;
      sc.sel = null;
      sc.dragPiece = d.piece;
      sc.dragKey = d.key;
    }
    if (!d.moved) return;
    final shp = d.piece.shape;
    final pw = shp.w * sc.step - sc.gap, ph = shp.h * sc.step - sc.gap;
    final x = p.dx - pw / 2;
    final y = d.touch ? p.dy - ph - sc.cs * 1.5 : p.dy - ph / 2;
    sc.dragPos = Offset(x, y);
    final prev = sc.preview;
    final next = _snap(d.piece, (x - sc.boardX - sc.pad) / sc.step, (y - sc.pad) / sc.step);
    if (next != null && next.ok && (prev == null || prev.r != next.r || prev.c != next.c)) Fb.light();
    sc.preview = next;
  }

  /// Finds where a dragged piece should land. fc/fr are the piece's top-left
  /// position in cells (fractional). The piece is pulled inside the board, then
  /// the nearest spot where it fits (up to about 1.5 cells away) is used, so an
  /// almost-right drop still lands instead of bouncing back.
  Preview? _snap(Piece piece, double fc, double fr) {
    final shp = piece.shape;
    final maxC = kGridSize - shp.w, maxR = kGridSize - shp.h;
    // Too far off the board: no preview.
    if (fc < -1.6 || fr < -1.6 || fc > maxC + 1.6 || fr > maxR + 1.6) return null;
    final cc = fc.clamp(0.0, maxC.toDouble()), cr = fr.clamp(0.0, maxR.toDouble());
    Preview? best;
    var bestD = 2.3; // squared distance limit, about 1.5 cells
    for (var r = cr.floor() - 1; r <= cr.ceil() + 1; r++) {
      for (var c = cc.floor() - 1; c <= cc.ceil() + 1; c++) {
        if (r < 0 || c < 0 || r > maxR || c > maxC) continue;
        final dd = (r - cr) * (r - cr) + (c - cc) * (c - cc);
        if (dd >= bestD || !st.fits(piece, r, c)) continue;
        final pv = st.previewFor(piece, r, c);
        if (pv == null || !pv.ok) continue;
        best = pv;
        bestD = dd;
      }
    }
    // Nothing fits nearby: show the red ghost where it is.
    return best ?? st.previewFor(piece, cr.round(), cc.round());
  }

  void _pointerUp(Offset p) {
    final d = _down;
    _down = null;
    if (d == null) return;
    if (!d.moved) {
      setState(() => sc.sel = sc.sel == d.key ? null : d.key);
      if (sc.sel != null) _toast('Now tap the board to place it');
      return;
    }
    final pv = sc.preview;
    sc.preview = null;
    sc.dragPiece = null;
    sc.dragKey = null;
    if (pv != null && pv.ok) {
      st.place(d.key, pv.r, pv.c);
    } else {
      Fb.sfx('place', vol: 0.25);
      setState(() {});
    }
  }

  // ---------------- end, share, navigation ----------------

  void _endGame() {
    final res = st.finish();
    Fb.sfx(res.record ? 'record' : 'over');
    setState(() {
      showRescue = false;
      result = res;
    });
  }

  void _restart() {
    if (widget.mode == GameMode.classic) Store.save = null;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (_, __, ___) => GameScreen(mode: widget.mode),
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    ));
  }

  void _home() {
    st.save();
    Navigator.of(context).pop();
  }

  void _hint() {
    final m = st.useHint();
    if (m == null) return;
    sc.hint = m.preview;
    sc.hintSlot = m.slot;
    sc.hintT = now();
    _wake();
    setState(() {});
  }

  /// Plays a rewarded ad. Shows a message if none is available.
  Future<bool> _watchAd() async {
    final ok = await Ads.showRewarded();
    if (!ok && mounted) _toast('No ad available right now. Try again in a minute.');
    return ok;
  }

  // ---------------- build ----------------

  /// Android back button. In a game it opens the pause menu (Resume / Restart / Home),
  /// so the player chooses where to go. A second back closes the menu again.
  void _onBack() {
    if (showRescue) return;
    if (showPause) {
      setState(() => showPause = false);
      return;
    }
    if (result != null) {
      Navigator.of(context).pop();
      return;
    }
    if (st.bombMode) {
      st.toggleBombMode();
      return;
    }
    setState(() => showPause = true);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: _scaffold(context),
    );
  }

  Widget _scaffold(BuildContext context) {
    return Scaffold(
      backgroundColor: P.bg3,
      body: GameBackground(
        child: SafeArea(
          child: LayoutBuilder(builder: (context, cons) {
            final width = min(cons.maxWidth - 4, 490.0);
            final free = cons.maxHeight - 10 - 42 - 64 - 12 - 50;
            sc.layout(width, free);
            // If the screen is too short, the whole game shrinks to fit instead of overflowing.
            final avail = cons.maxHeight - 10;
            final needed = 42 + 64 + 12 + sc.height + 50 + 6;
            final colW = min(cons.maxWidth, 494.0) - 4;
            return Stack(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 4, 2, 6),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      width: max(colW, sc.w),
                      height: max(avail, needed),
                      child: Column(children: [
                        _hud(),
                        _scoreBox(),
                        const Spacer(),
                        _stage(),
                        const Spacer(),
                        _powers(),
                      ]),
                    ),
                  ),
                ),
              ),
              if (toast != null) _toastView(toast!),
              if (banner != null) _bannerView(banner!),
              if (showPause) _pauseLayer(),
              if (showRescue) _rescueLayer(),
              if (result != null) _overLayer(result!),
            ]);
          }),
        ),
      ),
    );
  }

  Widget _stage() {
    return SizedBox(
      width: sc.w,
      height: sc.height + 16,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          left: 0,
          top: 16,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _pointerDown,
            onPointerMove: _pointerMove,
            onPointerUp: (e) => _pointerUp(e.localPosition),
            onPointerCancel: (_) => _pointerUp(const Offset(-999, -999)),
            child: CustomPaint(
              size: Size(sc.w, sc.height),
              painter: _GamePainter(sc, st, now, st.bombMode, repaint: _frame),
            ),
          ),
        ),
        if (st.tutorial) Positioned.fill(child: IgnorePointer(child: _tutorialHand())),
        // Event banner sits on the top edge of the board.
        Positioned(left: 0, right: 0, top: 0, child: IgnorePointer(child: _eventPill())),
        Positioned(
          left: -20,
          right: -20,
          top: 16 + sc.bs * 0.3,
          child: IgnorePointer(
            child: Column(mainAxisSize: MainAxisSize.min, children: words.map(_wordView).toList()),
          ),
        ),
      ]),
    );
  }

  /// First game only: a hand that drags from the yellow piece to the gap, over and over.
  Widget _tutorialHand() {
    return AnimatedBuilder(
      animation: _frame,
      builder: (context, _) {
        if (sc.slots.isEmpty || sc.dragPiece != null) return const SizedBox();
        final sl = sc.slots.first;
        final from = Offset(sl.x + sl.w / 2, sl.y + sl.h / 2 + 16);
        final cell = sc.cellXY(kGridCells - 2);
        final to = Offset(cell.dx + sc.cs / 2, cell.dy + sc.cs / 2 + 16);
        final t = (now() % 2200) / 2200;
        double e, op;
        if (t < 0.15) {
          e = 0;
          op = t / 0.15;
        } else if (t < 0.7) {
          e = Curves.easeInOut.transform((t - 0.15) / 0.55);
          op = 1;
        } else if (t < 0.88) {
          e = 1;
          op = 1;
        } else {
          e = 1;
          op = 1 - (t - 0.88) / 0.12;
        }
        final p = Offset.lerp(from, to, e)!;
        return Stack(children: [
          Positioned(
            left: p.dx - 16,
            top: p.dy - 8,
            child: Opacity(
              opacity: op.clamp(0.0, 1.0),
              child: const Icon(Icons.touch_app_rounded, size: 52, color: Colors.white, shadows: [
                Shadow(color: Color(0x99000000), offset: Offset(0, 4), blurRadius: 8),
              ]),
            ),
          ),
        ]);
      },
    );
  }

  Widget _wordView(_Word w) {
    return TweenAnimationBuilder<double>(
      key: ValueKey('w${w.id}'),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      builder: (_, t, child) {
        double scale, rot, op, dy;
        if (t < 0.18) {
          final e = t / 0.18;
          scale = 0.3 + e * 0.88;
          rot = -8 + e * 10;
          op = e;
          dy = 0;
        } else if (t < 0.3) {
          final e = (t - 0.18) / 0.12;
          scale = 1.18 - e * 0.18;
          rot = 2 - e * 2;
          op = 1;
          dy = 0;
        } else if (t < 0.75) {
          scale = 1;
          rot = 0;
          op = 1;
          dy = 0;
        } else {
          final e = (t - 0.75) / 0.25;
          scale = 1 - e * 0.05;
          rot = 0;
          op = 1 - e;
          dy = -e * w.size * 1.2;
        }
        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.rotate(
            angle: rot * pi / 180,
            child: Transform.scale(scale: scale, child: Opacity(opacity: op.clamp(0.0, 1.0), child: child)),
          ),
        );
      },
      child: Center(child: Word3D.styled(w.text, w.size, w.hint)),
    );
  }

  Widget _toastView(String t) => Positioned(
        left: 16,
        right: 16,
        bottom: 130,
        child: IgnorePointer(
          child: Center(
            child: TweenAnimationBuilder<double>(
              key: ValueKey(t),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 220),
              builder: (_, v, child) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 10 * (1 - v)), child: child)),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(color: const Color(0xD9080A28), borderRadius: BorderRadius.circular(18)),
                child: Text(t, textAlign: TextAlign.center, style: nun(15)),
              ),
            ),
          ),
        ),
      );

  Widget _bannerView(String text) => Positioned(
        left: 16,
        right: 16,
        top: 54,
        child: IgnorePointer(
          child: Center(
            child: TweenAnimationBuilder<double>(
              key: ValueKey('banner$bannerId'),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Transform.translate(offset: Offset(0, -40 * (1 - v)), child: Opacity(opacity: v.clamp(0.0, 1.0), child: child)),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE066), Color(0xFFFFA94D)]),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [BoxShadow(color: Color(0xFFC2410C), offset: Offset(0, 4)), BoxShadow(color: Color(0x66000000), blurRadius: 12, offset: Offset(0, 8))],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  GameIcon(text.startsWith('Achievement') ? 'trophy' : text.startsWith('Mission') ? 'target' : 'flame', size: 26),
                  const SizedBox(width: 8),
                  Flexible(child: Text(text, textAlign: TextAlign.center, style: nun(14, color: P.goldInk))),
                ]),
              ),
            ),
          ),
        ),
      );

  void _openModesSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: P.sheet,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: EdgeInsets.fromLTRB(18, 14, 18, 22 + MediaQuery.paddingOf(ctx).bottom),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(color: const Color(0x40FFFFFF), borderRadius: BorderRadius.circular(3)),
            ),
            const SizedBox(height: 14),
            Text('Game Modes', style: lil(24)),
            const SizedBox(height: 12),
            for (final mode in GameMode.values)
              OptionRow(
                icon: kModes[mode]!.icon,
                title: kModes[mode]!.title,
                sub: kModes[mode]!.sub,
                highlight: st.mode == mode,
                onTap: () {
                  Navigator.of(ctx).pop();
                  st.save();
                  Navigator.of(context).pushReplacement(PageRouteBuilder(
                    transitionDuration: const Duration(milliseconds: 220),
                    pageBuilder: (_, __, ___) => GameScreen(
                      resume: mode == GameMode.classic && Store.save != null,
                      mode: mode,
                    ),
                    transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
                  ));
                },
              ),
          ]),
        ),
      ),
    );
  }

  Widget _hud() {
    final best = max(bestFor(st.mode), st.score);
    final label = st.mode == GameMode.classic ? 'Best ' : '${kModes[st.mode]!.title} ';
    return SizedBox(
      height: 42,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(children: [
          RoundIconButton(icon: Icons.arrow_back_rounded, size: 36, tooltip: 'Back to Hub', onTap: _home),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _openModesSheet,
            behavior: HitTestBehavior.opaque,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const GameIcon('crown', size: 22),
              const SizedBox(width: 5),
              Text(label, style: nun(13, color: P.soft)),
              Text(fmt(best), style: nun(15)),
            ]),
          ),
          const Spacer(),
          Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(color: P.dim, borderRadius: BorderRadius.circular(16)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const GameIcon('coin', size: 18),
              const SizedBox(width: 4),
              Text(fmt(st.coins), style: nun(13)),
            ]),
          ),
          const SizedBox(width: 8),
          RoundIconButton(icon: Icons.settings_rounded, size: 36, tooltip: 'Settings & Pause', onTap: () => setState(() => showPause = true)),
        ]),
      ),
    );
  }

  Widget _scoreBox() {
    return SizedBox(
      height: 64,
      child: Column(children: [
        SizedBox(
          height: 44,
          child: Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: st.score.toDouble()),
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => FittedBox(fit: BoxFit.scaleDown, child: Text3D(fmt(v.round()), size: 46)),
            ),
          ),
        ),
        SizedBox(
          height: 20,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (st.mode == GameMode.rush) ...[_timerPill(), const SizedBox(width: 8)],
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
              child: st.combo >= 2 ? _comboStrip() : const SizedBox(key: ValueKey('noCombo')),
            ),
          ]),
        ),
      ]),
    );
  }

  /// Time Rush countdown; turns red in the last 10 seconds.
  Widget _timerPill() {
    final t = st.timeLeft.ceil();
    final low = st.timeLeft <= 10;
    return Container(
      height: 24,
      padding: const EdgeInsets.only(left: 3, right: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: low ? const [Color(0xFFFF5A6E), Color(0xFFD6294A)] : const [Color(0xFF5A6BDB), Color(0xFF4153BF)],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: low ? const Color(0xFF8A1029) : const Color(0xFF1C2470), offset: const Offset(0, 3))],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const GameIcon('timer', size: 20),
        const SizedBox(width: 4),
        Text('${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}', style: lil(15)),
      ]),
    );
  }

  /// "Combo x3" plus dots for the moves left before the combo breaks.
  Widget _comboStrip() {
    return TweenAnimationBuilder<double>(
      key: ValueKey('combo${st.combo}'),
      tween: Tween(begin: 1.3, end: 1),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      builder: (_, s, child) => Transform.scale(scale: s, child: child),
      child: Container(
        height: 24,
        padding: const EdgeInsets.only(left: 4, right: 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFF8A3D), Color(0xFFE8590C)]),
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(color: Color(0xFF9C3A06), offset: Offset(0, 3))],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const GameIcon('flame', size: 20),
          const SizedBox(width: 4),
          Text('COMBO x${st.combo}', style: lil(15)),
          const SizedBox(width: 8),
          for (var i = 0; i < 3; i++)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(left: 3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < st.grace ? Colors.white : const Color(0x55000000),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _eventPill() {
    final kind = st.eventKind;
    String icon = 'star';
    var hot = false;
    switch (kind) {
      case EventKind.bombMode:
      case EventKind.bomb:
        icon = 'bomb';
        hot = true;
        break;
      case EventKind.gold:
        icon = 'coin';
        break;
      case EventKind.lucky:
      case EventKind.none:
        icon = 'star';
        break;
    }
    return SizedBox(
      height: 32,
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
          child: kind == EventKind.none
              ? const SizedBox(key: ValueKey('none'))
              : Container(
                  key: ValueKey(kind),
                  padding: const EdgeInsets.only(left: 6, right: 14, top: 3, bottom: 3),
                  decoration: BoxDecoration(
                    color: hot ? null : const Color(0xFF20296E),
                    gradient: hot
                        ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFF5A6E), Color(0xFFD6294A)])
                        : null,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: hot ? const [BoxShadow(color: Color(0xFF8A1029), offset: Offset(0, 3))] : null,
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    GameIcon(icon, size: 24),
                    const SizedBox(width: 6),
                    Flexible(child: Text(st.eventText(), maxLines: 1, overflow: TextOverflow.ellipsis, style: nun(14))),
                  ]),
                ),
        ),
      ),
    );
  }

  Widget _powers() {
    Widget chip(String icon, String label, int count, VoidCallback onTap, {bool off = false, bool armed = false}) {
      return GestureDetector(
        onTap: () {
          Fb.light();
          onTap();
        },
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: armed ? const Color(0xCCFF4D6D) : const Color(0x550D133B),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: armed ? P.danger : const Color(0x28FFFFFF), width: 1.2),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Opacity(opacity: off ? 0.4 : 1, child: GameIcon(icon, size: 20)),
            const SizedBox(width: 5),
            Text(label, style: nun(12, color: off ? const Color(0x70FFFFFF) : Colors.white)),
            if (count > 0) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD43B),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('$count', style: nun(11, color: P.goldInk)),
              ),
            ],
          ]),
        ),
      );
    }

    return SizedBox(
      height: 50,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          chip('undo', 'Undo', st.countOf('undo'), () => st.doUndo(), off: st.hist.isEmpty),
          const SizedBox(width: 8),
          chip('bomb', 'Bomb', st.countOf('bomb'), () {
            sc.sel = null;
            st.toggleBombMode();
          }, armed: st.bombMode),
          const SizedBox(width: 8),
          chip('shuffle', 'Shuffle', st.countOf('shuf'), () => st.shuffle()),
          const SizedBox(width: 8),
          chip('bulb', 'Hint', st.countOf('hint'), _hint),
        ]),
      ),
    );
  }

  // ---------------- popups ----------------

  Widget _pauseLayer() => Veil(
        child: PopupCard(
          iconData: Icons.pause_rounded,
          title: 'Paused',
          children: [
            CandyButton('Resume', onTap: () => setState(() => showPause = false)),
            const SizedBox(height: 8),
            CandyButton('Game Modes', style: BtnStyle.light, onTap: () {
              setState(() => showPause = false);
              _openModesSheet();
            }),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: CandyButton('Missions', style: BtnStyle.light, fontSize: 16, height: 48, onTap: () async {
                  await showMissionsSheet(context);
                  if (mounted) setState(() {});
                }),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: CandyButton('Shop', style: BtnStyle.light, fontSize: 16, height: 48, onTap: () async {
                  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ShopScreen()));
                  if (mounted) setState(() {});
                }),
              ),
            ]),
            const SizedBox(height: 8),
            CandyButton('Restart', style: BtnStyle.light, onTap: _restart),
            const SizedBox(height: 8),
            CandyButton('Back to Hub', style: BtnStyle.light, onTap: _home),
            const SizedBox(height: 12),
            const SettingsToggles(),
          ],
        ),
      );

  Widget _rescueLayer() {
    final rows = <Widget>[];
    void add(String icon, String title, String? sub, VoidCallback fn) {
      rows.add(OptionRow(
        icon: icon,
        title: title,
        sub: sub,
        highlight: rows.isEmpty,
        onTap: () {
          setState(() => showRescue = false);
          fn();
        },
      ));
    }

    if (st.countOf('undo') > 0 && st.hist.isNotEmpty) add('undo', 'Undo last move', '${st.countOf('undo')} left', () => st.doUndo());
    if (st.countOf('bomb') > 0) add('bomb', 'Use a bomb', 'Clears a 3x3 area', () => st.armBomb());
    if (st.countOf('shuf') > 0) add('shuffle', 'New pieces', '${st.countOf('shuf')} left', () => st.shuffle());
    if (st.canBuyShuffle) add('coin', 'New pieces for ${kPowerPrice['shuf']} coins', 'You have ${fmt(st.coins)}', () => st.buyShuffle());
    if (Ads.supported && st.ad > 0) {
      add('gift', 'Free chance', 'Watch a short ad for new pieces', () async {
        if (await _watchAd()) {
          st.freeChance();
        } else if (mounted) {
          setState(() => showRescue = true);
        }
      });
    }

    return Veil(
      child: PopupCard(
        icon: 'bomb',
        title: 'Out of moves!',
        subtitle: 'Pick a rescue to keep your run alive.',
        children: [
          ...rows,
          TextButton(
            onPressed: _endGame,
            child: Text('No thanks, end game', style: nun(15, color: P.soft).copyWith(decoration: TextDecoration.underline, decorationColor: P.soft)),
          ),
        ],
      ),
    );
  }

  Widget _overLayer(GameResult res) {
    final best = max(res.prevBest, st.score);
    final modeName = kModes[st.mode]!.title;
    final String title;
    final String icon;
    String? sub;
    if (st.mode == GameMode.rush) {
      title = res.record ? 'New Rush record!' : 'Time\'s up!';
      icon = res.record ? 'crown' : 'timer';
    } else if (res.record) {
      title = 'New best!';
      icon = 'crown';
    } else {
      title = st.mode == GameMode.zen ? 'Nice session!' : 'Game over';
      icon = 'trophy';
    }
    if (st.mode == GameMode.daily) {
      sub = res.dailyBonus
          ? 'Daily goal reached! +$kDailyBonus coins'
          : (dailyBonusClaimed ? 'You already won today\'s bonus' : 'Score ${fmt(kDailyTarget)} to win the daily bonus');
    } else if (res.record) {
      sub = 'You are the Block Blast';
    } else if (res.prevBest > 0) {
      sub = '${fmt(res.prevBest - st.score + 1)} points short of your $modeName best';
    }

    Widget stat(String label, String value) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: P.sheetField, borderRadius: BorderRadius.circular(14)),
            child: Column(children: [
              Text(value, style: lil(22)),
              Text(label, style: nun(12, color: P.soft, weight: FontWeight.w700)),
            ]),
          ),
        );

    final earned = res.coinsEarned * (doubled ? 2 : 1);
    return Stack(children: [
      Veil(
        child: PopupCard(
          icon: icon,
          title: title,
          subtitle: sub,
          children: [
            Text3D(fmt(st.score), size: 60),
            const SizedBox(height: 2),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(st.mode == GameMode.classic ? 'Best ' : '$modeName best ', style: nun(15, color: P.soft)),
              Text(fmt(best), style: nun(15)),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              stat('Lines', fmt(st.linesTotal)),
              const SizedBox(width: 8),
              stat('Best combo', 'x${st.maxCombo}'),
              const SizedBox(width: 8),
              stat('Coins won', '+${fmt(earned)}'),
            ]),
            if (Ads.supported && res.coinsEarned > 0 && !doubled) ...[
              const SizedBox(height: 12),
              CandyButton('Double coins (+${fmt(res.coinsEarned)})',
                  style: BtnStyle.violet,
                  fontSize: 18,
                  leading: const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 26), onTap: () async {
                if (await _watchAd()) {
                  st.coins = st.coins + res.coinsEarned;
                  Fb.sfx('record');
                  if (mounted) setState(() => doubled = true);
                }
              }),
            ],
            const SizedBox(height: 14),
            CandyButton('Play again', height: 60, fontSize: 26, onTap: _restart),
            const SizedBox(height: 8),
            CandyButton('Game Modes', style: BtnStyle.light, onTap: _openModesSheet),
            const SizedBox(height: 8),
            CandyButton('Back to Hub', style: BtnStyle.light, onTap: () => Navigator.of(context).pop()),
          ],
        ),
      ),
      if (res.record) const Positioned.fill(child: IgnorePointer(child: ConfettiLayer())),
    ]);
  }
}
