import 'dart:async';

import 'package:flutter/material.dart';
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/widgets/puzzle_hub_ui.dart';

import 'storage.dart';
import 'water_sort_screen.dart';

/// Hub entry screen for the Water Sort standalone game.
class WaterSortEntryScreen extends StatefulWidget {
  const WaterSortEntryScreen({super.key, this.initialLevelNumber});

  final int? initialLevelNumber;

  @override
  State<WaterSortEntryScreen> createState() => _WaterSortEntryScreenState();
}

class _WaterSortEntryScreenState extends State<WaterSortEntryScreen> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    unawaited(AudioManager.instance.stopMusic());
    await WaterSortStore.init();
    if (mounted) {
      setState(() => _ready = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(brightness: Brightness.light, useMaterial3: true);
    final theme = base.copyWith(
      scaffoldBackgroundColor: const Color(0xFFF1F6FF),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF0EA5E9),
      ),
    );

    return Theme(
      data: theme,
      child: _ready
          ? WaterSortScreen(initialLevelNumber: widget.initialLevelNumber)
          : const Scaffold(
              body: PuzzleHubBackdrop(
                child: Center(
                  child: CircularProgressIndicator(color: Color(0xFF2563EB)),
                ),
              ),
            ),
    );
  }
}
