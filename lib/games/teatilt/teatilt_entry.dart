import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/widgets/cosmic_ui.dart';

import 'core/audio/sound_board.dart';
import 'core/sprites.dart';
import 'core/storage/save_store.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/palette.dart';
import 'state/profile.dart';
import 'ui/screens/shell.dart';

class TeaTiltEntryScreen extends StatefulWidget {
  const TeaTiltEntryScreen({super.key, this.initialProfile});

  @visibleForTesting
  final Profile? initialProfile;

  @override
  State<TeaTiltEntryScreen> createState() => _TeaTiltEntryScreenState();
}

class _TeaTiltEntryScreenState extends State<TeaTiltEntryScreen> {
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  final GlobalKey<ShellState> _shellKey = GlobalKey<ShellState>();
  Profile? _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
    if (_profile == null) {
      _init();
    }
  }

  Future<void> _init() async {
    unawaited(AudioManager.instance.stopMusic());
    await Sprites.load();
    final profile = Profile(await SaveStore.open());
    await profile.load();
    final sound = SoundBoard.instance..enabled = profile.sound;
    profile.addListener(() => sound.enabled = profile.sound);
    unawaited(sound.preload());
    if (mounted) {
      setState(() => _profile = profile);
    }
  }

  void _exitToHub() {
    unawaited(SoundBoard.instance.stopEngine());
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    unawaited(SoundBoard.instance.stopEngine());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    final media = MediaQuery.of(context);

    return Theme(
      data: buildAppTheme(),
      child: MediaQuery(
        data: media.copyWith(
          textScaler: media.textScaler.clamp(
            minScaleFactor: 0.85,
            maxScaleFactor: 1.15,
          ),
        ),
        child: profile == null
            ? const Scaffold(
                body: CosmicBackground(
                  accentColor: Palette.maroon,
                  child: Center(
                    child: CircularProgressIndicator(color: Palette.gold),
                  ),
                ),
              )
            : ChangeNotifierProvider.value(
                value: profile,
                child: PopScope(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, _) {
                    if (didPop) return;
                    final nav = _navKey.currentState;
                    if (nav != null && nav.canPop()) {
                      nav.pop();
                      return;
                    }
                    if (_shellKey.currentState?.handleTabBack() ?? false) {
                      return;
                    }
                    _exitToHub();
                  },
                  child: HeroControllerScope.none(
                    child: Navigator(
                      key: _navKey,
                      onGenerateRoute: (_) => MaterialPageRoute<void>(
                        builder: (_) => Shell(
                          key: _shellKey,
                          onExitHub: _exitToHub,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
