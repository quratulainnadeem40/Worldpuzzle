import 'dart:async';

import 'package:flutter/material.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/service/feedback_service.dart';

class PlanetOrb3D extends StatefulWidget {
  final PlanetConfig planet;
  final int completedStages;
  final bool isSelected;
  final bool isLocked;
  final VoidCallback onTap;

  const PlanetOrb3D({
    super.key,
    required this.planet,
    required this.completedStages,
    required this.isSelected,
    required this.isLocked,
    required this.onTap,
  });

  @override
  State<PlanetOrb3D> createState() => _PlanetOrb3DState();
}

class _PlanetOrb3DState extends State<PlanetOrb3D>
    with SingleTickerProviderStateMixin {
  late AnimationController _floatCtrl;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1800 + (widget.planet.id * 160)),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _floatCtrl,
      builder: (context, child) {
        final dy = (_floatCtrl.value - 0.5) * 6.0;
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
      child: Semantics(
        button: true,
        label:
            '${widget.planet.name}, ${widget.isLocked ? 'locked' : 'unlocked'}',
        child: GestureDetector(
          onTap: () {
            if (widget.isLocked) {
              FeedbackService.tap();
            } else {
              FeedbackService.planetSelect();
              unawaited(
                AudioManager.instance.playPlanetVoice(widget.planet.id),
              );
            }
            widget.onTap();
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Green downward chevron indicator above active planet
              SizedBox(
                height: 18,
                child: widget.isSelected
                    ? const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Color(0xFF4ADE80),
                        size: 26,
                        shadows: [Shadow(color: Colors.black, blurRadius: 6)],
                      )
                    : null,
              ),
              // 3D Floating Island Sphere
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-0.35, -0.35),
                    radius: 0.85,
                    colors: widget.planet.gradientColors,
                  ),
                  border: Border.all(
                    color: widget.isSelected
                        ? const Color(0xFF4ADE80)
                        : Colors.white.withValues(alpha: 0.55),
                    width: widget.isSelected ? 3 : 1.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: widget.planet.glowColor.withValues(
                        alpha: widget.isSelected ? 0.75 : 0.4,
                      ),
                      blurRadius: widget.isSelected ? 18 : 10,
                      spreadRadius: widget.isSelected ? 3 : 1,
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Specular 3D gloss arc
                    Positioned(
                      top: 6,
                      left: 12,
                      child: Container(
                        width: 24,
                        height: 10,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    if (widget.isLocked)
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: 0.38),
                          ),
                        ),
                      ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      child: Icon(
                        widget.isLocked
                            ? Icons.lock_rounded
                            : widget.planet.emblem,
                        key: ValueKey(widget.isLocked),
                        color: Colors.white,
                        size: widget.isLocked ? 27 : 30,
                        shadows: const [
                          Shadow(
                            color: Colors.black54,
                            offset: Offset(0, 2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              // Dark pill label: "1. Earth ★ 0/8"
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF090E24).withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: widget.isSelected
                        ? const Color(0xFF4ADE80)
                        : Colors.white24,
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '${widget.planet.id}. ${widget.planet.name}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.1,
                      ),
                    ),
                    if (widget.isLocked)
                      const Text(
                        'LOCKED',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                          color: Colors.white70,
                        ),
                      )
                    else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded,
                              color: Color(0xFFFACC15), size: 12),
                          const SizedBox(width: 2),
                          Text(
                            '${widget.completedStages}/${planetUnlockRequirement(widget.planet.id)}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFFDE047),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
