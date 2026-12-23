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
        final dy = (_floatCtrl.value - 0.5) * 5.0;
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
              if (!widget.planet.isStandaloneGame) {
                unawaited(
                  AudioManager.instance.playPlanetVoice(widget.planet.id),
                );
              }
            }
            widget.onTap();
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 16,
                child: widget.isSelected
                    ? const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Color(0xFF4ADE80),
                        size: 24,
                        shadows: [Shadow(color: Colors.black, blurRadius: 6)],
                      )
                    : null,
              ),
              // 3D Sphere with atmospheric rim & planetary ring accent
              SizedBox(
                width: 82,
                height: 68,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Subtle tilted orbital ring for select planets
                    if (widget.planet.id == 7 ||
                        widget.planet.id == 8 ||
                        widget.isSelected)
                      Transform.rotate(
                        angle: -0.28,
                        child: Container(
                          width: 80,
                          height: 24,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(40),
                            border: Border.all(
                              color: widget.isSelected
                                  ? const Color(0xFF4ADE80)
                                      .withValues(alpha: 0.7)
                                  : widget.planet.glowColor
                                      .withValues(alpha: 0.45),
                              width: 2.2,
                            ),
                          ),
                        ),
                      ),
                    Container(
                      width: 66,
                      height: 66,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          center: const Alignment(-0.35, -0.35),
                          radius: 0.88,
                          colors: widget.planet.gradientColors,
                        ),
                        border: Border.all(
                          color: widget.isSelected
                              ? const Color(0xFF4ADE80)
                              : Colors.white.withValues(alpha: 0.65),
                          width: widget.isSelected ? 2.8 : 1.6,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: widget.planet.glowColor.withValues(
                              alpha: widget.isLocked
                                  ? 0.16
                                  : widget.isSelected
                                      ? 0.75
                                      : 0.42,
                            ),
                            blurRadius: widget.isSelected ? 20 : 12,
                            spreadRadius: widget.isSelected ? 3 : 1,
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Inner atmospheric shadow crescent
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  center: const Alignment(-0.4, -0.4),
                                  radius: 0.95,
                                  colors: [
                                    Colors.white.withValues(alpha: 0.25),
                                    Colors.transparent,
                                    Colors.black.withValues(alpha: 0.32),
                                  ],
                                  stops: const [0.0, 0.55, 1.0],
                                ),
                              ),
                            ),
                          ),
                          // Specular 3D gloss highlight
                          Positioned(
                            top: 7,
                            left: 13,
                            child: Container(
                              width: 22,
                              height: 9,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.42),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                          if (widget.isLocked)
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.black.withValues(alpha: 0.46),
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
                              size: widget.isLocked ? 26 : 30,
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
                  ],
                ),
              ),
              const SizedBox(height: 5),
              // Dark glass pill label: "1. Earth ★ 0/15"
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xE6070F2B),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: widget.isSelected
                        ? const Color(0xFF4ADE80)
                        : widget.isLocked
                            ? Colors.white24
                            : widget.planet.glowColor.withValues(alpha: 0.5),
                    width: 1.1,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '${widget.planet.id}. ${widget.planet.name}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 1),
                    if (widget.isLocked)
                      const Text(
                        'LOCKED',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7,
                          color: Colors.white70,
                        ),
                      )
                    else if (widget.planet.isStandaloneGame)
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.local_fire_department_rounded,
                              color: Color(0xFFFFCA45), size: 12),
                          SizedBox(width: 2),
                          Text(
                            'TRENDING',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.4,
                              color: Color(0xFFFDE047),
                            ),
                          ),
                        ],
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
                              fontWeight: FontWeight.w800,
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
