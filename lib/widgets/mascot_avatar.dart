import 'package:flutter/material.dart';

class AstronautAndRobotMascot extends StatelessWidget {
  final int suitIndex; // 0 = White/Blue, 1 = Royal Gold, 2 = Cyber Neon

  const AstronautAndRobotMascot({super.key, required this.suitIndex});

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
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Small Cute Robot Companion (Left)
          Positioned(
            left: 0,
            bottom: 4,
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF38BDF8), width: 2.5),
                    boxShadow: const [
                      BoxShadow(color: Colors.black45, blurRadius: 6, offset: Offset(0, 3))
                    ],
                  ),
                  child: Center(
                    child: Container(
                      width: 32,
                      height: 20,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Text('^', style: TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.bold, fontSize: 14)),
                          Text('^', style: TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.bold, fontSize: 14)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  width: 30,
                  height: 24,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF2563EB), width: 2),
                  ),
                  child: const Center(
                    child: CircleAvatar(radius: 5, backgroundColor: Color(0xFF38BDF8)),
                  ),
                ),
              ],
            ),
          ),
          // Astronaut Boy Pointing Upward (Right)
          Positioned(
            left: 44,
            bottom: 0,
            child: Column(
              children: [
                // Helmet & Happy Face
                Container(
                  width: 58,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: suitColor,
                    border: Border.all(color: trimColor, width: 3),
                    boxShadow: const [
                      BoxShadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 4))
                    ],
                  ),
                  child: Center(
                    child: Container(
                      width: 44,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFFED7AA),
                        border: Border.all(color: const Color(0xFF38BDF8), width: 2),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              CircleAvatar(radius: 3.5, backgroundColor: Color(0xFF451A03)),
                              CircleAvatar(radius: 3.5, backgroundColor: Color(0xFF451A03)),
                            ],
                          ),
                          SizedBox(height: 3),
                          Icon(Icons.sentiment_very_satisfied, color: Color(0xFFDC2626), size: 15),
                        ],
                      ),
                    ),
                  ),
                ),
                // Astronaut Torso & Pointing Arm
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: suitColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: trimColor, width: 2.5),
                      ),
                      child: Center(
                        child: Container(
                          width: 20,
                          height: 16,
                          decoration: BoxDecoration(
                            color: const Color(0xFF38BDF8),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: const Color(0xFFFACC15), width: 1.5),
                          ),
                        ),
                      ),
                    ),
                    Transform.rotate(
                      angle: -0.75,
                      child: Container(
                        width: 26,
                        height: 12,
                        margin: const EdgeInsets.only(top: 6),
                        decoration: BoxDecoration(
                          color: suitColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: trimColor, width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}