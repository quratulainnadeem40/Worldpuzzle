
import 'package:flutter/material.dart';

class AstronautAndRobotMascot extends StatelessWidget {
  final int suitIndex; // 0 = White/Blue, 1 = Royal Gold, 2 = Cyber Neon

  const AstronautAndRobotMascot({
    super.key,
    required this.suitIndex,
  });

  @override
  Widget build(BuildContext context) {
    final suitColor = suitIndex == 1
        ? const Color(0xFFFACC15)
        : suitIndex == 2
            ? const Color(0xFF22D3EE)
            : Colors.white;

    final trimColor = suitIndex == 1
        ? const Color(0xFFB45309)
        : suitIndex == 2
            ? const Color(0xFFA855F7)
            : const Color(0xFF2563EB);

    return SizedBox(
      width: 145,
      height: 118,
      child: Center(
        child: Container(
          width: 94,
          height: 94,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF153FAD),
                Color(0xFF101A65),
                Color(0xFF351078),
              ],
            ),
            border: Border.all(
              color: const Color(0xFF38BDF8),
              width: 3,
            ),
            boxShadow: [
              BoxShadow(
                color: trimColor.withValues(alpha: 0.55),
                blurRadius: 16,
                spreadRadius: 2,
              ),
              BoxShadow(
                color: Colors.cyan.withValues(alpha: 0.25),
                blurRadius: 25,
              ),
            ],
          ),
          child: ClipOval(
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Helmet outer shell
                Container(
                  width: 70,
                  height: 76,
                  decoration: BoxDecoration(
                    color: suitColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: trimColor,
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: trimColor.withValues(alpha: 0.5),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                ),

                // Dark reflective visor
                Container(
                  width: 55,
                  height: 49,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(25),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF75E7FF),
                        Color(0xFF164B9A),
                        Color(0xFF080D35),
                      ],
                    ),
                    border: Border.all(
                      color: trimColor,
                      width: 2,
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: 7,
                        left: 10,
                        child: Container(
                          width: 13,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 9,
                        right: 10,
                        child: Container(
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                            color: Color(0xFF38DFFF),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Helmet side details
                Positioned(
                  left: 8,
                  top: 38,
                  child: _sideDetail(trimColor),
                ),
                Positioned(
                  right: 8,
                  top: 38,
                  child: _sideDetail(trimColor),
                ),

                // Suit badge
                Positioned(
                  bottom: 5,
                  child: Container(
                    width: 22,
                    height: 8,
                    decoration: BoxDecoration(
                      color: trimColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white70,
                        width: 0.7,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sideDetail(Color color) {
    return Container(
      width: 7,
      height: 13,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(5),
      ),
    );
  }
}
