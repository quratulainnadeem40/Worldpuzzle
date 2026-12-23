import 'dart:async';

import 'package:flutter/material.dart';
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/widgets/cosmic_ui.dart';

import 'color_block_jam_screen.dart';
import 'storage.dart';

/// Hub entry screen for the Color Block Jam standalone game.
class ColorBlockJamEntryScreen extends StatefulWidget {
  const ColorBlockJamEntryScreen({super.key, this.initialLevelNumber});

  final int? initialLevelNumber;

  @override
  State<ColorBlockJamEntryScreen> createState() =>
      _ColorBlockJamEntryScreenState();
}

class _ColorBlockJamEntryScreenState extends State<ColorBlockJamEntryScreen> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    unawaited(AudioManager.instance.stopMusic());
    await ColorBlockJamStore.init();
    if (mounted) {
      setState(() => _ready = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
    final theme = base.copyWith(
      scaffoldBackgroundColor: const Color(0xFF0C1226),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF06B6D4),
        brightness: Brightness.dark,
      ),
    );

    return Theme(
      data: theme,
      child: _ready
          ? ColorBlockJamScreen(
              initialLevelNumber: widget.initialLevelNumber,
            )
          : const Scaffold(
              body: CosmicBackground(
                accentColor: Color(0xFF06B6D4),
                child: Center(
                  child: CircularProgressIndicator(color: Color(0xFFFACC15)),
                ),
              ),
            ),
    );
  }
}
