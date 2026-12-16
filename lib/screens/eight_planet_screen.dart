// import 'dart:math' as math;

// import 'package:flutter/material.dart';
// import 'package:world_puzzle/core/theme.dart';
// import 'package:world_puzzle/model/game_model.dart';
// import 'package:world_puzzle/screens/level_map_screen.dart';
// import 'package:world_puzzle/service/storage_service.dart';
// import 'package:world_puzzle/widgets/arcade_button.dart';
// import 'package:world_puzzle/widgets/planet_orb_3d.dart';

// class EightPlanetsScreen extends StatefulWidget {
//   const EightPlanetsScreen({super.key});

//   @override
//   State<EightPlanetsScreen> createState() =>
//       _EightPlanetsScreenState();
// }

// class _EightPlanetsScreenState extends State<EightPlanetsScreen>
//     with SingleTickerProviderStateMixin {
//   late final AnimationController _controller;

//   static const List<Color> _colors = [
//     Color(0xFF4ADE80),
//     Color(0xFFFB923C),
//     Color(0xFF38BDF8),
//     Color(0xFFFACC15),
//     Color(0xFFD946EF),
//     Color(0xFF84CC16),
//     Color(0xFF6366F1),
//     Color(0xFFEC4899),
//   ];

//   @override
//   void initState() {
//     super.initState();

//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(seconds: 18),
//     )..repeat();
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return AnimatedBuilder(
//       animation: Listenable.merge([
//         GameState.instance,
//         _controller,
//       ]),
//       builder: (context, _) {
//         final state = GameState.instance;

//         final progress = _controller.value * _colors.length;
//         final index = progress.floor() % _colors.length;
//         final next = (index + 1) % _colors.length;

//         final blend = Curves.easeInOut.transform(
//           progress - progress.floor(),
//         );

//         final primaryColor = Color.lerp(
//           _colors[index],
//           _colors[next],
//           blend,
//         )!;

//         final secondaryColor = Color.lerp(
//           _colors[(index + 3) % _colors.length],
//           _colors[(next + 3) % _colors.length],
//           blend,
//         )!;

//         return Scaffold(
//           backgroundColor: AppColors.midnightNavy,
//           body: Stack(
//             children: [
//               // Full screen animated background
//               const Positioned.fill(
//                 child: DecoratedBox(
//                   decoration: BoxDecoration(
//                     gradient: LinearGradient(
//                       begin: Alignment.topCenter,
//                       end: Alignment.bottomCenter,
//                       colors: [
//                         Color(0xFF1A1446),
//                         AppColors.midnightNavy,
//                       ],
//                     ),
//                   ),
//                 ),
//               ),

//               Positioned.fill(
//                 child: IgnorePointer(
//                   child: CustomPaint(
//                     painter: _PlanetBackgroundPainter(
//                       primaryColor: primaryColor,
//                       secondaryColor: secondaryColor,
//                       animationValue: _controller.value,
//                     ),
//                   ),
//                 ),
//               ),

//               SafeArea(
//                 child: Column(
//                   children: [
//                     const Padding(
//                       padding: EdgeInsets.symmetric(vertical: 12),
//                       child: Text(
//                         '8 Planets',
//                         style: TextStyle(
//                           fontSize: 20,
//                           fontWeight: FontWeight.w900,
//                           color: Colors.white,
//                         ),
//                       ),
//                     ),

//                     // Eight planets grid
//                     Expanded(
//                       child: GridView.builder(
//                         padding: const EdgeInsets.all(14),
//                         physics: const BouncingScrollPhysics(),
//                         gridDelegate:
//                             const SliverGridDelegateWithFixedCrossAxisCount(
//                           crossAxisCount: 2,
//                           crossAxisSpacing: 12,
//                           mainAxisSpacing: 12,
//                           childAspectRatio: 1.05,
//                         ),
//                         itemCount: kPlanets.length,
//                         itemBuilder: (context, idx) {
//                           final planet = kPlanets[idx];

//                           final isSelected =
//                               state.selectedPlanetId == planet.id;

//                           // Individual planet animation
//                           final wave = math.sin(
//                             _controller.value *
//                                     math.pi *
//                                     2 +
//                                 idx * 0.85,
//                           );

//                           final floatY = wave * 4.0;
//                           final scale = 1.0 + wave * 0.018;

//                           return Container(
//                             padding: const EdgeInsets.all(8),
//                             decoration: BoxDecoration(
//                               color: AppColors.secondaryNavy
//                                   .withValues(alpha: 0.90),
//                               borderRadius:
//                                   BorderRadius.circular(20),
//                               border: Border.all(
//                                 color: isSelected
//                                     ? const Color(0xFF4ADE80)
//                                     : Colors.white24,
//                                 width: isSelected ? 2.4 : 1.4,
//                               ),
//                               boxShadow: [
//                                 BoxShadow(
//                                   color: planet.glowColor.withValues(
//                                     alpha: 0.10 +
//                                         (wave + 1) * 0.035,
//                                   ),
//                                   blurRadius: 16 + wave * 5,
//                                   spreadRadius: 1,
//                                 ),
//                               ],
//                             ),
//                             child: Center(
//                               child: Transform.translate(
//                                 offset: Offset(0, floatY),
//                                 child: Transform.scale(
//                                   scale: scale,
//                                   child: FittedBox(
//                                     fit: BoxFit.scaleDown,
//                                     child: PlanetOrb3D(
//                                       planet: planet,
//                                       completedStages: state
//                                           .getPlanetCompletedStages(
//                                         planet.id,
//                                       ),
//                                       isSelected: isSelected,
//                                       onTap: () {
//                                         state.selectPlanet(
//                                           planet.id,
//                                         );

//                                         Navigator.of(context).push(
//                                           MaterialPageRoute(
//                                             builder: (_) =>
//                                                 LevelMapScreen(
//                                               planet: planet,
//                                             ),
//                                           ),
//                                         );
//                                       },
//                                     ),
//                                   ),
//                                 ),
//                               ),
//                             ),
//                           );
//                         },
//                       ),
//                     ),

//                     // Home button
//                     Padding(
//                       padding: const EdgeInsets.only(
//                         bottom: 12,
//                         top: 4,
//                       ),
//                       child: ArcadeButton(
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 35,
//                           vertical: 12,
//                         ),
//                         onTap: () =>
//                             Navigator.of(context).pop(),
//                         child: const Row(
//                           mainAxisSize: MainAxisSize.min,
//                           children: [
//                             Icon(
//                               Icons.home_rounded,
//                               size: 20,
//                             ),
//                             SizedBox(width: 8),
//                             Text(
//                               'Home',
//                               style: TextStyle(
//                                 fontSize: 14,
//                                 fontWeight: FontWeight.w900,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//         );
//       },
//     );
//   }
// }

// // Animated planetary background painter
// class _PlanetBackgroundPainter extends CustomPainter {
//   final Color primaryColor;
//   final Color secondaryColor;
//   final double animationValue;

//   const _PlanetBackgroundPainter({
//     required this.primaryColor,
//     required this.secondaryColor,
//     required this.animationValue,
//   });

//   @override
//   void paint(Canvas canvas, Size size) {
//     final pulse = math.sin(
//       animationValue * math.pi * 2,
//     );

//     final paint = Paint()
//       ..blendMode = BlendMode.screen
//       ..maskFilter = const MaskFilter.blur(
//         BlurStyle.normal,
//         65,
//       );

//     // Upper planetary glow
//     paint.color = primaryColor.withValues(alpha: 0.15);

//     canvas.drawCircle(
//       Offset(
//         size.width * (0.25 + pulse * 0.08),
//         size.height * 0.22,
//       ),
//       size.width * 0.65,
//       paint,
//     );

//     // Lower planetary glow
//     paint.color = secondaryColor.withValues(alpha: 0.13);

//     canvas.drawCircle(
//       Offset(
//         size.width * (0.78 - pulse * 0.08),
//         size.height * 0.76,
//       ),
//       size.width * 0.7,
//       paint,
//     );

//     // Center glow
//     paint.color = primaryColor.withValues(alpha: 0.07);

//     canvas.drawCircle(
//       Offset(
//         size.width * 0.5,
//         size.height * 0.5,
//       ),
//       size.width * 0.45,
//       paint,
//     );
//   }

//   @override
//   bool shouldRepaint(
//     covariant _PlanetBackgroundPainter oldDelegate,
//   ) {
//     return oldDelegate.primaryColor != primaryColor ||
//         oldDelegate.secondaryColor != secondaryColor ||
//         oldDelegate.animationValue != animationValue;
//   }
// }
import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:world_puzzle/model/game_model.dart';
import 'package:world_puzzle/screens/level_map_screen.dart';
import 'package:world_puzzle/service/app_route_observer.dart';
import 'package:world_puzzle/service/audio_manager.dart';
import 'package:world_puzzle/service/feedback_service.dart';
import 'package:world_puzzle/service/storage_service.dart';
import 'package:world_puzzle/widgets/planet_orb_3d.dart';

class EightPlanetsScreen extends StatefulWidget {
  const EightPlanetsScreen({super.key});

  @override
  State<EightPlanetsScreen> createState() => _EightPlanetsScreenState();
}

class _EightPlanetsScreenState extends State<EightPlanetsScreen>
    with SingleTickerProviderStateMixin, RouteAware {
  late final AnimationController _controller;
  ModalRoute<dynamic>? _route;

  static const List<Color> _colors = [
    Color(0xFF00CFFF),
    Color(0xFF37EFA0),
    Color(0xFFFFD52F),
    Color(0xFFD94DFF),
    Color(0xFFFF9D19),
    Color(0xFF27DFFF),
    Color(0xFF16DC39),
    Color(0xFFFFB51B),
  ];

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != _route) {
      if (_route != null) appRouteObserver.unsubscribe(this);
      _route = route;
      if (route != null) appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void didPush() {
    unawaited(AudioManager.instance.playHomeMusic());
    unawaited(AudioManager.instance.playHomeVoice());
  }

  @override
  void didPopNext() {
    unawaited(AudioManager.instance.playHomeMusic());
    unawaited(AudioManager.instance.playHomeVoice());
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        GameState.instance,
        _controller,
      ]),
      builder: (context, _) {
        final state = GameState.instance;

        final progress = _controller.value * _colors.length;
        final index = progress.floor() % _colors.length;
        final next = (index + 1) % _colors.length;

        final blend = Curves.easeInOut.transform(
          progress - progress.floor(),
        );

        final primaryColor = Color.lerp(
          _colors[index],
          _colors[next],
          blend,
        )!;

        final secondaryColor = Color.lerp(
          _colors[(index + 3) % _colors.length],
          _colors[(next + 3) % _colors.length],
          blend,
        )!;

        return Scaffold(
          backgroundColor: const Color(0xFF02072C),
          body: Stack(
            children: [
              // Full screen animated background
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF02072C),
                        Color(0xFF06134A),
                        Color(0xFF080B35),
                        Color(0xFF020622),
                      ],
                      stops: [0, .38, .76, 1],
                    ),
                  ),
                ),
              ),

              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _PlanetBackgroundPainter(
                      primaryColor: primaryColor,
                      secondaryColor: secondaryColor,
                      animationValue: _controller.value,
                    ),
                  ),
                ),
              ),

              SafeArea(
                child: Column(
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Eight Planets',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),

                    // Eight planets grid
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.all(14),
                        physics: const BouncingScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.05,
                        ),
                        itemCount: kLastProgressionPlanetId,
                        itemBuilder: (context, idx) {
                          final planet = kPlanets[idx];
                          final isUnlocked = state.isPlanetUnlocked(planet.id);
                          final isSelected =
                              isUnlocked && state.selectedPlanetId == planet.id;

                          // Individual planet animation
                          final wave = math.sin(
                            _controller.value * math.pi * 2 + idx * 0.85,
                          );

                          final floatY = wave * 4.0;
                          final scale = 1.0 + wave * 0.018;

                          return Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF091A4A)
                                  .withValues(alpha: 0.90),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: !isUnlocked
                                    ? Colors.white24
                                    : isSelected
                                        ? const Color(0xFF37EFA0)
                                        : const Color(0xFF00CFFF)
                                            .withValues(alpha: 0.45),
                                width: isSelected ? 2.4 : 1.4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: planet.glowColor.withValues(
                                    alpha: isUnlocked
                                        ? 0.10 + (wave + 1) * 0.035
                                        : 0.04,
                                  ),
                                  blurRadius: isUnlocked ? 16 + wave * 5 : 8,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: Center(
                              child: Transform.translate(
                                offset: Offset(0, floatY),
                                child: Transform.scale(
                                  scale: scale,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: PlanetOrb3D(
                                      planet: planet,
                                      completedStages:
                                          state.getPlanetCompletedStages(
                                        planet.id,
                                      ),
                                      isSelected: isSelected,
                                      isLocked: !isUnlocked,
                                      onTap: () {
                                        if (!isUnlocked) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Complete all ${planetUnlockRequirement(planet.id - 1)} levels on the previous planet to unlock ${planet.name}.',
                                              ),
                                              duration:
                                                  const Duration(seconds: 2),
                                            ),
                                          );
                                          return;
                                        }
                                        state.selectPlanet(
                                          planet.id,
                                        );

                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => LevelMapScreen(
                                              planet: planet,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFF091A4A).withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFF27DFFF),
                            width: 1.5,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xFF00CFFF),
                              blurRadius: 10,
                              spreadRadius: -3,
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () {
                              FeedbackService.navigation();
                              Navigator.of(context).pop();
                            },
                            child: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.home_rounded,
                                    color: Color(0xFFFFD52F),
                                    size: 20,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Home',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Animated planetary background painter
class _PlanetBackgroundPainter extends CustomPainter {
  final Color primaryColor;
  final Color secondaryColor;
  final double animationValue;

  const _PlanetBackgroundPainter({
    required this.primaryColor,
    required this.secondaryColor,
    required this.animationValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final pulse = math.sin(
      animationValue * math.pi * 2,
    );

    final paint = Paint()
      ..blendMode = BlendMode.screen
      ..maskFilter = const MaskFilter.blur(
        BlurStyle.normal,
        65,
      );

    // Upper planetary glow
    paint.color = primaryColor.withValues(alpha: 0.15);

    canvas.drawCircle(
      Offset(
        size.width * (0.25 + pulse * 0.08),
        size.height * 0.22,
      ),
      size.width * 0.65,
      paint,
    );

    // Lower planetary glow
    paint.color = secondaryColor.withValues(alpha: 0.13);

    canvas.drawCircle(
      Offset(
        size.width * (0.78 - pulse * 0.08),
        size.height * 0.76,
      ),
      size.width * 0.7,
      paint,
    );

    // Center glow
    paint.color = primaryColor.withValues(alpha: 0.07);

    canvas.drawCircle(
      Offset(
        size.width * 0.5,
        size.height * 0.5,
      ),
      size.width * 0.45,
      paint,
    );
  }

  @override
  bool shouldRepaint(
    covariant _PlanetBackgroundPainter oldDelegate,
  ) {
    return oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.animationValue != animationValue;
  }
}
