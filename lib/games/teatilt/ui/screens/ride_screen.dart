import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/audio/sound_board.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/palette.dart';
import '../../data/cities.dart';
import '../../data/delivery_result.dart';
import '../../game/controls.dart';
import '../../game/hud_state.dart';
import '../../game/teatilt_game.dart';
import '../../state/profile.dart';
import '../widgets/controls.dart';
import '../widgets/controls_picker.dart';
import 'result_screen.dart';
import 'ride_controls.dart';
import 'ride_hud.dart';

class RideScreen extends StatefulWidget {
  const RideScreen({super.key, required this.level});

  final Level level;

  @override
  State<RideScreen> createState() => _RideScreenState();
}

class _RideScreenState extends State<RideScreen> with WidgetsBindingObserver {
  final _input = RideInput();
  late final TeaTiltGame _game;
  late final Profile _profile;
  int? _countdown = 3;
  bool _paused = false;
  bool _done = false;
  Timer? _timer;

  bool get _controlsLive => !_paused && !_done && _countdown == null;

  @override
  void initState() {
    super.initState();
    _profile = context.read<Profile>();
    _game = TeaTiltGame(
      level: widget.level,
      bike: _profile.bike,
      input: _input,
      scheme: _profile.controls,
      trayLevel: _profile.trayLevel,
      haptics: _profile.haptics,
      onFinished: _onFinished,
      look: _profile.look,
      paint: _profile.bikeColour,
      hintsSeen: _profile.hintsSeen,
    );
    WidgetsBinding.instance.addObserver(this);
    SoundBoard.instance.play(Sfx.tick);
    _timer = Timer.periodic(const Duration(milliseconds: 750), (t) {
      if (_paused) return;
      setState(() {
        final next = (_countdown ?? 0) - 1;
        _countdown = next > 0 ? next : null;
      });
      if (_countdown == null) {
        t.cancel();
        _game.running = true;
        SoundBoard.instance
          ..play(Sfx.go)
          ..startEngine();
      } else {
        SoundBoard.instance.play(Sfx.tick);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    SoundBoard.instance.stopEngine();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _pause();
  }

  void _pause() {
    if (_done || _paused) return;
    _game.running = false;
    _input.release();
    setState(() => _paused = true);
    SoundBoard.instance.stopEngine();
  }

  void _resume() {
    setState(() => _paused = false);
    if (_countdown == null) {
      _game.running = true;
      SoundBoard.instance.startEngine();
    }
  }

  void _restart() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => RideScreen(level: widget.level)),
    );
  }

  Future<void> _onFinished(DeliveryResult result) async {
    if (_done) return;
    _done = true;
    _game.running = false;
    SoundBoard.instance
      ..stopEngine()
      ..play(result.passed ? Sfx.win : Sfx.lose);
    final tips = _game.coach?.newlySeen;
    if (tips != null && tips.isNotEmpty) await _profile.markHintsSeen(tips);
    final outcome = await _profile.recordRide(result);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (_, __, ___) => ResultScreen(outcome: outcome),
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _paused ? _resume() : _pause();
      },
      child: Scaffold(
        backgroundColor: Palette.night,
        body: Stack(
          fit: StackFit.expand,
          children: [
            GameWidget(game: _game),
            ValueListenableBuilder<HudState>(
              valueListenable: _game.hud,
              builder: (context, hud, _) => RideHud(
                state: hud,
                level: widget.level,
                showTips: _profile.tips,
                onPause: _pause,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              top: MediaQuery.sizeOf(context).height * 0.55,
              child: RideControls(
                key: ValueKey(_profile.controls),
                scheme: _profile.controls,
                layout: _profile.layout,
                input: _input,
                hud: _game.hud,
                currentLane: () => _game.lane,
                enabled: _controlsLive,
                tiltSensitivity: _profile.tiltSensitivity,
                invertTilt: _profile.invertTilt,
              ),
            ),
            if (_countdown != null && !_paused)
              _Countdown(value: _countdown!, level: widget.level, scheme: _profile.controls),
            if (_paused)
              _PauseMenu(
                onResume: _resume,
                onControls: () async {
                  await showControlsSheet(context);
                  _input.release();
                  _game.scheme = _profile.controls;
                  if (mounted) setState(() {});
                },
                onRestart: _restart,
                onQuit: () {
                  setState(() => _paused = false);
                  _game.quit();
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _Countdown extends StatelessWidget {
  const _Countdown({required this.value, required this.level, required this.scheme});

  final int value;
  final Level level;
  final ControlScheme scheme;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ColoredBox(
        color: Palette.night.withValues(alpha: 0.55),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(level.title, style: AppText.title(22, color: Palette.goldSoft)),
              const SizedBox(height: 8),
              TweenAnimationBuilder<double>(
                key: ValueKey(value),
                tween: Tween(begin: 1.4, end: 1),
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutBack,
                builder: (_, s, child) => Transform.scale(scale: s, child: child),
                child: Text('$value', style: AppText.display(96)),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  '${scheme.description} Smooth riding keeps the chai in the cup.',
                  textAlign: TextAlign.center,
                  style: AppText.body(15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PauseMenu extends StatelessWidget {
  const _PauseMenu({required this.onResume, required this.onControls, required this.onRestart, required this.onQuit});

  final VoidCallback onResume;
  final VoidCallback onControls;
  final VoidCallback onRestart;
  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Palette.night.withValues(alpha: 0.75),
      child: Center(
        child: SingleChildScrollView(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Palette.maroon,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Palette.gold, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Paused', style: AppText.display(30)),
                const SizedBox(height: 6),
                Text('The chai is waiting', style: AppText.body(15, color: Palette.ivoryDim)),
                const SizedBox(height: 22),
                ShahiButton(label: 'Resume', onPressed: onResume),
                const SizedBox(height: 10),
                ShahiButton(
                    label: 'Controls',
                    icon: Icons.sports_esports_outlined,
                    filled: false,
                    height: 50,
                    onPressed: onControls),
                const SizedBox(height: 10),
                ShahiButton(label: 'Restart order', filled: false, height: 50, onPressed: onRestart),
                const SizedBox(height: 10),
                ShahiButton(label: 'Cancel delivery', filled: false, height: 50, onPressed: onQuit),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
