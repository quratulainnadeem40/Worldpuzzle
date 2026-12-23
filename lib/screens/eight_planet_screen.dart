import 'package:flutter/material.dart';
import 'package:world_puzzle/games/block_blast/block_blast_entry.dart';
import 'package:world_puzzle/games/color_block_jam/color_block_jam_entry.dart';
import 'package:world_puzzle/games/game_2048/game_2048_entry.dart';
import 'package:world_puzzle/games/teatilt/teatilt_entry.dart';
import 'package:world_puzzle/games/water_sort/water_sort_entry.dart';
import 'package:world_puzzle/games/word_search/word_search_entry.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/puzzle_hub_ui.dart';

class EightPlanetsScreen extends StatefulWidget {
  const EightPlanetsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<EightPlanetsScreen> createState() => _EightPlanetsScreenState();
}

class _EightPlanetsScreenState extends State<EightPlanetsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  HubCategory _category = HubCategory.all;
  bool _unlockedOnly = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openPlanet(PlanetConfig planet, bool isUnlocked) {
    if (!isUnlocked) {
      FeedbackService.error();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Complete all ${planetUnlockRequirement(planet.id - 1)} levels on the previous planet to unlock ${planet.name}.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    GameState.instance.selectPlanet(planet.id);
    final Widget destination = switch (planet.mechanic) {
      PuzzleMechanic.blockBlast => const BlockBlastEntryScreen(),
      PuzzleMechanic.teaTilt => const TeaTiltEntryScreen(),
      PuzzleMechanic.colorBlockJam => const ColorBlockJamEntryScreen(),
      PuzzleMechanic.waterSort => const WaterSortEntryScreen(),
      PuzzleMechanic.wordSearch => const WordSearchEntryScreen(),
      PuzzleMechanic.game2048 => const Game2048EntryScreen(),
    };
    Navigator.of(context).push(
      buildSmoothGameRoute(destination),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameState.instance,
      builder: (context, _) {
        final state = GameState.instance;
        final canPop = !widget.embedded && Navigator.of(context).canPop();

        final filtered = kPlanets.take(kLastProgressionPlanetId).where((p) {
          if (!p.matchesCategory(_category)) return false;
          if (_unlockedOnly && !state.isPlanetUnlocked(p.id)) return false;
          final q = _query.trim().toLowerCase();
          if (q.isNotEmpty) {
            final hay = '${p.name} ${p.subtitle} ${p.shortTag}'.toLowerCase();
            if (!hay.contains(q)) return false;
          }
          return true;
        }).toList();

        final body = SafeArea(
          bottom: !widget.embedded,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header
                          Row(
                            children: [
                              if (canPop) ...[
                                _RoundHeaderButton(
                                  icon: Icons.arrow_back_rounded,
                                  onTap: () {
                                    FeedbackService.navigation();
                                    Navigator.of(context).pop();
                                  },
                                ),
                                const SizedBox(width: 10),
                              ],
                              const Expanded(
                                child: Text(
                                  'All Games',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: HubPalette.ink,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                              _RoundHeaderButton(
                                icon: _unlockedOnly
                                    ? Icons.lock_open_rounded
                                    : Icons.tune_rounded,
                                active: _unlockedOnly,
                                onTap: () {
                                  FeedbackService.navigation();
                                  setState(
                                    () => _unlockedOnly = !_unlockedOnly,
                                  );
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Search input
                          Container(
                            decoration: BoxDecoration(
                              color: HubPalette.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: HubPalette.border),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x0A1E2952),
                                  blurRadius: 10,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: TextField(
                              controller: _searchCtrl,
                              onChanged: (v) => setState(() => _query = v),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: HubPalette.ink,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Search games...',
                                hintStyle: const TextStyle(
                                  color: HubPalette.inkMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  color: HubPalette.inkMuted,
                                  size: 20,
                                ),
                                suffixIcon: _query.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 18,
                                          color: HubPalette.inkMuted,
                                        ),
                                        onPressed: () {
                                          _searchCtrl.clear();
                                          setState(() => _query = '');
                                        },
                                      )
                                    : null,
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Category Filter Pills
                          SizedBox(
                            height: 36,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: HubCategory.values.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (_, idx) {
                                final cat = HubCategory.values[idx];
                                final selected = cat == _category;
                                return ChoiceChip(
                                  label: Text(cat.label),
                                  selected: selected,
                                  showCheckmark: false,
                                  onSelected: (_) {
                                    FeedbackService.navigation();
                                    setState(() => _category = cat);
                                  },
                                  labelStyle: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: selected
                                        ? Colors.white
                                        : HubPalette.inkMuted,
                                  ),
                                  backgroundColor: HubPalette.surface,
                                  selectedColor: HubPalette.indigo,
                                  side: BorderSide(
                                    color: selected
                                        ? HubPalette.indigo
                                        : HubPalette.border,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                      ),
                    ),
                  ),

                  if (filtered.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text(
                          'No matching games found',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: HubPalette.inkMuted,
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                      sliver: SliverLayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.crossAxisExtent >= 640;
                          final cols = wide ? 3 : 2;
                          final cardW =
                              (constraints.crossAxisExtent - (cols - 1) * 12) /
                                  cols;
                          final aspect = (cardW / (cardW * 0.96))
                              .clamp(0.84, 1.08)
                              .toDouble();

                          return SliverGrid(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: cols,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: aspect,
                            ),
                            delegate: SliverChildBuilderDelegate(
                              (context, idx) {
                                final planet = filtered[idx];
                                final unlocked =
                                    state.isPlanetUnlocked(planet.id);
                                final completed =
                                    state.getPlanetCompletedStages(planet.id);
                                final target =
                                    planetUnlockRequirement(planet.id);
                                return PuzzleGameCard(
                                  planet: planet,
                                  title: '${planet.id}. ${planet.name}',
                                  unlocked: unlocked,
                                  completedStages: completed,
                                  targetStages: target,
                                  showDetailedProgress: true,
                                  onTap: () => _openPlanet(planet, unlocked),
                                );
                              },
                              childCount: filtered.length,
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );

        if (widget.embedded) {
          return body;
        }

        return Scaffold(
          backgroundColor: HubPalette.bgTop,
          body: PuzzleHubBackdrop(child: body),
        );
      },
    );
  }
}

class _RoundHeaderButton extends StatelessWidget {
  const _RoundHeaderButton({
    required this.icon,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? HubPalette.indigo : HubPalette.surface,
      shape: CircleBorder(
        side: BorderSide(
          color: active ? HubPalette.indigo : HubPalette.border,
        ),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            icon,
            size: 20,
            color: active ? Colors.white : HubPalette.ink,
          ),
        ),
      ),
    );
  }
}
