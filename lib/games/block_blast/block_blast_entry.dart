import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/widgets/cosmic_ui.dart';

import 'screens/home_screen.dart';
import 'services/music.dart';
import 'services/storage.dart';
import 'theme.dart';

class BlockBlastEntryScreen extends StatefulWidget {
  const BlockBlastEntryScreen({super.key});

  @override
  State<BlockBlastEntryScreen> createState() => _BlockBlastEntryScreenState();
}

class _BlockBlastEntryScreenState extends State<BlockBlastEntryScreen>
    with WidgetsBindingObserver {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  Future<void> _init() async {
    unawaited(AudioManager.instance.stopMusic());
    await Store.init();
    Music.setAppVisible(true);
    if (mounted) {
      setState(() => _ready = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    Music.setAppVisible(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(Music.setAppVisible(false));
    super.dispose();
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
      textTheme: GoogleFonts.getTextTheme('Nunito', base.textTheme)
          .apply(bodyColor: Colors.white, displayColor: Colors.white),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: P.gold,
        selectionHandleColor: P.gold,
      ),
    );

    return Theme(
      data: theme,
      child: _ready
          ? const HomeScreen()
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
