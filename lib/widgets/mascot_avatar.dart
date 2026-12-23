import 'package:flutter/material.dart';

class AstronautAndRobotMascot extends StatelessWidget {
  final int suitIndex; // 0 = White/Blue, 1 = Royal Gold, 2 = Cyber Neon
  final double size;

  const AstronautAndRobotMascot({
    super.key,
    required this.suitIndex,
    this.size = 94,
  });

  @override
  Widget build(BuildContext context) {
    final suitColor = suitIndex == 1
        ? const Color(0xFFFACC15)
        : suitIndex == 2
            ? const Color(0xFF22D3EE)
            : const Color(0xFFF8FAFC);

    final trimColor = suitIndex == 1
        ? const Color(0xFFD97706)
        : suitIndex == 2
            ? const Color(0xFFA855F7)
            : const Color(0xFF2563EB);

    final ringColor = suitIndex == 1
        ? const Color(0xFFFDE047)
        : suitIndex == 2
            ? const Color(0xFF67E8F9)
            : const Color(0xFF38BDF8);

    final scale = size / 94.0;

    return SizedBox(
      width: size,
      height: size,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1D4ED8),
              Color(0xFF0F1C6B),
              Color(0xFF3B1285),
            ],
          ),
          border: Border.all(
            color: ringColor,
            width: (2.6 * scale).clamp(1.6, 3.2),
          ),
          boxShadow: [
            BoxShadow(
              color: trimColor.withValues(alpha: 0.55),
              blurRadius: 12 * scale,
              spreadRadius: 1,
            ),
            BoxShadow(
              color: ringColor.withValues(alpha: 0.25),
              blurRadius: 18 * scale,
            ),
          ],
        ),
        child: ClipOval(
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: 94,
              height: 94,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Subtle cosmic visor halo
                  Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ringColor.withValues(alpha: 0.08),
                    ),
                  ),
                  // Helmet outer shell
                  Container(
                    width: 68,
                    height: 72,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          suitColor,
                          Color.lerp(suitColor, trimColor, 0.22)!,
                        ],
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: trimColor,
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: trimColor.withValues(alpha: 0.45),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                  ),

                  // Dark reflective visor
                  Container(
                    width: 53,
                    height: 46,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF75E7FF),
                          Color(0xFF164B9A),
                          Color(0xFF070C30),
                        ],
                      ),
                      border: Border.all(
                        color: trimColor,
                        width: 2,
                      ),
                    ),
                    child: Stack(
                      children: [
                        // Visor gloss highlight
                        Positioned(
                          top: 6,
                          left: 9,
                          child: Container(
                            width: 15,
                            height: 5,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        // Cute glowing robot/astronaut eyes inside visor
                        Positioned(
                          top: 19,
                          left: 12,
                          right: 12,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _visorEye(ringColor),
                              _visorEye(ringColor),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Helmet ear pods
                  Positioned(
                    left: 8,
                    top: 37,
                    child: _sideDetail(trimColor),
                  ),
                  Positioned(
                    right: 8,
                    top: 37,
                    child: _sideDetail(trimColor),
                  ),

                  // Suit collar badge
                  Positioned(
                    bottom: 6,
                    child: Container(
                      width: 24,
                      height: 8,
                      decoration: BoxDecoration(
                        color: trimColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.white70,
                          width: 0.8,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _visorEye(Color glowColor) {
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: glowColor,
            blurRadius: 6,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }

  Widget _sideDetail(Color color) {
    return Container(
      width: 7,
      height: 14,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: Colors.white54, width: 0.7),
      ),
    );
  }
}
