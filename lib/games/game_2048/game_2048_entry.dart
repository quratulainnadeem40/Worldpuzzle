import 'dart:async';

import 'package:flutter/material.dart';
import 'package:world_puzzle/service/audio_manager.dart';

import 'game_2048_home_screen.dart';
import 'game_2048_screen.dart';
import 'storage.dart';

/// Hub entry screen for 2048 Original.
class Game2048EntryScreen extends StatefulWidget {
  const Game2048EntryScreen({super.key, this.initialLevelNumber});

  final int? initialLevelNumber;

  @override
  State<Game2048EntryScreen> createState() => _Game2048EntryScreenState();
}

class _Game2048EntryScreenState extends State<Game2048EntryScreen> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    unawaited(AudioManager.instance.stopMusic());
    await Game2048Store.init();
    if (mounted) {
      setState(() => _ready = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(brightness: Brightness.light, useMaterial3: true);
    final theme = base.copyWith(
      scaffoldBackgroundColor: const Color(0xFFFAF8EF),
      textTheme: base.textTheme.apply(fontFamily: 'NunitoSans'),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFEDC22E),
      ),
    );

    return Theme(
      data: theme,
      child: _ready
          ? (widget.initialLevelNumber != null
              ? Game2048Screen(initialLevelNumber: widget.initialLevelNumber)
              : const Game2048HomeScreen())
          : const Scaffold(
              backgroundColor: Color(0xFFFAF8EF),
              body: Center(
                child: CircularProgressIndicator(color: Color(0xFF8F7A66)),
              ),
            ),
    );
  }
}
