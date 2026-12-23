import 'dart:async';

import 'package:flutter/material.dart';
import 'package:world_puzzle/service/audio_manager.dart';

import 'storage.dart';
import 'word_search_screen.dart';

/// Hub entry screen for Word Search Explorer.
class WordSearchEntryScreen extends StatefulWidget {
  const WordSearchEntryScreen({super.key, this.initialLevelNumber});

  final int? initialLevelNumber;

  @override
  State<WordSearchEntryScreen> createState() => _WordSearchEntryScreenState();
}

class _WordSearchEntryScreenState extends State<WordSearchEntryScreen> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    unawaited(AudioManager.instance.stopMusic());
    await WordSearchStore.init();
    if (mounted) {
      setState(() => _ready = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(brightness: Brightness.light, useMaterial3: true);
    final theme = base.copyWith(
      scaffoldBackgroundColor: const Color(0xFFF7F5EE),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF2E7D5B),
      ),
    );

    return Theme(
      data: theme,
      child: _ready
          ? WordSearchScreen(initialLevelNumber: widget.initialLevelNumber)
          : const Scaffold(
              backgroundColor: Color(0xFFF7F5EE),
              body: Center(
                child: CircularProgressIndicator(color: Color(0xFF2E7D5B)),
              ),
            ),
    );
  }
}
