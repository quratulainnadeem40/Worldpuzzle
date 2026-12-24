import 'dart:async';

import 'package:flutter/material.dart';
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/widgets/cosmic_ui.dart';

import 'game/modes.dart';
import 'screens/game_screen.dart';
import 'services/storage.dart';
import 'theme.dart';

class BlockBlastEntryScreen extends StatefulWidget {
  const BlockBlastEntryScreen({super.key});

  @override
  State<BlockBlastEntryScreen> createState() => _BlockBlastEntryScreenState();
}

class _BlockBlastEntryScreenState extends State<BlockBlastEntryScreen> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    unawaited(AudioManager.instance.stopMusic());
    await Store.init();
    if (mounted) {
      setState(() => _ready = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
    final theme = base.copyWith(
      scaffoldBackgroundColor: const Color(0xFF0E1238),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF2B3A8C),
        brightness: Brightness.dark,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: 'NunitoSans',
        bodyColor: Colors.white,
        displayColor: Colors.white,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: P.gold,
        selectionHandleColor: P.gold,
      ),
    );

    return Theme(
      data: theme,
      child: _ready
          ? GameScreen(resume: Store.save != null, mode: GameMode.classic)
          : const Scaffold(
              body: CosmicBackground(
                child: Center(
                  child: CircularProgressIndicator(color: P.gold),
                ),
              ),
            ),
    );
  }
}
