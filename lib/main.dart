import 'dart:async';
import 'package:flutter/material.dart';
import 'game_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = GameState();
  await state.loadFromStorage();
  runApp(WorldPuzzleApp(gameState: state));
}

class WorldPuzzleApp extends StatelessWidget {
  final GameState gameState;
  const WorldPuzzleApp({super.key, required this.gameState});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: gameState,
      builder: (context, _) {
        return MaterialApp(
          title: 'WORLD PUZZLE',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF0A122A),
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF38BDF8),
              brightness: Brightness.dark,
            ),
          ),
          home: SplashScreen(state: gameState),
        );
      },
    );
  }
}

// ============================================================================
// 1. SPLASH SCREEN (Matches left-top card in image_616440.jpg)
// ============================================================================
class SplashScreen extends StatefulWidget {
  final GameState state;
  const SplashScreen({super.key, required this.state});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  double _progress = 0.0;
  bool _ready = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 35), (t) {
      if (!mounted) return;
      setState(() {
        _progress = (_progress + 0.03).clamp(0.0, 1.0);
        if (_progress >= 1.0) {
          _ready = true;
          t.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _goHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => HomeHubScreen(state: widget.state)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        onTap: _goHome,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF0E2A6E),
                Color(0xFF1D4ED8),
                Color(0xFF091434),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(height: 16),
                // Astronaut + Robot + Title Banner
                Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        _MascotBadge(icon: Icons.rocket_launch, label: 'ASTRO', color: Color(0xFF38BDF8)),
                        SizedBox(width: 18),
                        _MascotBadge(icon: Icons.smart_toy, label: 'BOT-01', color: Color(0xFF60A5FA)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFDE047), Color(0xFFF59E0B)],
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: const [
                          BoxShadow(color: Colors.black54, blurRadius: 12, offset: Offset(0, 6)),
                        ],
                      ),
                      child: Column(
                        children: const [
                          Text(
                            'WORLD',
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                              color: Color(0xFF1E1B4B),
                            ),
                          ),
                          Text(
                            'PUZZLE',
                            style: TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 3,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B).withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFACC15)),
                      ),
                      child: const Text(
                        '8 Planets • 64 Levels',
                        style: TextStyle(
                          color: Color(0xFFFDE047),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                // Loading Bar & Tap to Start
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                  child: Column(
                    children: [
                      Text(
                        _ready ? 'Ready!' : 'Loading...',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: LinearProgressIndicator(
                          value: _progress,
                          minHeight: 14,
                          backgroundColor: const Color(0xFF1E293B),
                          valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFFACC15)),
                        ),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton(
                        onPressed: _goHome,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                            side: const BorderSide(color: Color(0xFF93C5FD), width: 2),
                          ),
                        ),
                        child: const Text(
                          'Tap to Start',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MascotBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _MascotBadge({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 30,
          backgroundColor: color.withValues(alpha: 0.25),
          child: Icon(icon, size: 32, color: color),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white70)),
      ],
    );
  }
}

// ============================================================================
// 2. HOME HUB SCREEN (Matches center-top screen + planet strip + quick actions)
// ============================================================================
class HomeHubScreen extends StatelessWidget {
  final GameState state;
  const HomeHubScreen({super.key, required this.state});

  void _openPuzzle(BuildContext context, PlanetInfo planet, int levelIndex) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => planet.puzzleType == 'jigsaw'
            ? JigsawPuzzleScreen(state: state, planet: planet, levelIndex: levelIndex)
            : MazePuzzleScreen(state: state, planet: planet, levelIndex: levelIndex),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final xpRatio = (state.currentXp / state.xpForNextLevel).clamp(0.0, 1.0);

    return Scaffold(
      drawer: _FeaturesDrawer(state: state),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1E1B4B),
              Color(0xFF312E81),
              Color(0xFF0F172A),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Bar: Player Profile + Coins + Gems + Galaxy Map button
                Row(
                  children: [
                    // Player Pill
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFF60A5FA)),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 16,
                            backgroundColor: Color(0xFF3B82F6),
                            child: Icon(Icons.face, color: Colors.white, size: 18),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                state.playerName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                              Text(
                                '★ Lv. ${state.playerLevel}',
                                style: const TextStyle(color: Color(0xFFFACC15), fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                              SizedBox(
                                width: 72,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: xpRatio,
                                    minHeight: 6,
                                    backgroundColor: Colors.white12,
                                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF22C55E)),
                                  ),
                                ),
                              ),
                              Text(
                                '${state.currentXp}/${state.xpForNextLevel}',
                                style: const TextStyle(fontSize: 10, color: Colors.white70),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    // Coins Pill
                    _CurrencyPill(
                      icon: Icons.monetization_on,
                      color: const Color(0xFFFACC15),
                      value: '${state.coins}',
                      onAdd: () {
                        state.coins += 100;
                        // Trigger notify via XP 0 / helper or modal
                        showDialog(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Free Coin Bonus'),
                            content: const Text('+100 Coins added to your wallet!'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('OK'),
                              ),
                            ],
                          ),
                        );
                        state.addXp(0);
                      },
                    ),
                    const SizedBox(width: 8),
                    // Gems Pill
                    _CurrencyPill(
                      icon: Icons.diamond,
                      color: const Color(0xFFE879F9),
                      value: '${state.gems}',
                      onAdd: () {
                        if (!state.buyGemPackWithCoins()) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Need 1,000 Coins to exchange for 30 Gems')),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Exchanged 1,000 Coins for +30 Gems!')),
                          );
                        }
                      },
                    ),
                    const SizedBox(width: 6),
                    // Galaxy Map Shortcut
                    Builder(
                      builder: (ctx) => IconButton.filledTonal(
                        tooltip: 'Galaxy Map',
                        onPressed: () => Navigator.of(ctx).push(
                          MaterialPageRoute(builder: (_) => GalaxyMapScreen(state: state)),
                        ),
                        icon: const Icon(Icons.public),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Center Hero Stage: Left Side Rail + Floating Castle/Mascots + PLAY CTA
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Left Side Rail: Daily Reward, Achievements, Shop
                    Column(
                      children: [
                        _SideRailButton(
                          icon: Icons.card_giftcard,
                          label: 'Daily\nReward',
                          badge: state.canClaimDailyReward ? 'NEW' : 'DONE',
                          color: const Color(0xFFA855F7),
                          onTap: () {
                            final claimed = state.claimDailyReward();
                            showDialog(
                              context: context,
                              builder: (_) => AlertDialog(
                                title: const Text('Daily Reward'),
                                content: Text(
                                  claimed
                                      ? 'Claimed +500 Coins, +25 Gems, and +60 XP!'
                                      : 'You already claimed today\'s reward. Come back tomorrow!',
                                ),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Awesome')),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                        _SideRailButton(
                          icon: Icons.emoji_events,
                          label: 'Achievements',
                          badge: '★${state.totalEarnedStars}',
                          color: const Color(0xFFF59E0B),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => AchievementsScreen(state: state)),
                          ),
                        ),
                        const SizedBox(height: 10),
                        _SideRailButton(
                          icon: Icons.storefront,
                          label: 'Shop',
                          badge: 'GEMS',
                          color: const Color(0xFF10B981),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => ShopScreen(state: state)),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(width: 12),

                    // Center Adventure Card + PLAY Button
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
                          ),
                          border: Border.all(color: const Color(0xFF93C5FD), width: 2),
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.black38,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Text(
                                'Explore the Galaxy and Solve Puzzles!',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Icon(Icons.castle, size: 64, color: Color(0xFFFDE047)),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () => _openPuzzle(context, GameState.planets.first, 0),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFACC15),
                                  foregroundColor: const Color(0xFF1E1B4B),
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                    side: const BorderSide(color: Colors.white, width: 2.5),
                                  ),
                                ),
                                child: const Text(
                                  'PLAY',
                                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 1.5),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // 8 Planets Horizontal Strip (Matches middle row of image_616440.jpg)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '8 Planets • 8 Levels Each',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => GalaxyMapScreen(state: state)),
                      ),
                      icon: const Icon(Icons.map, size: 18),
                      label: const Text('Galaxy Map'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 175,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: GameState.planets.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final planet = GameState.planets[index];
                      final earned = state.planetEarnedStars(planet.id);
                      final maxStars = state.planetMaxStars(planet.id);
                      final accent = Color(planet.accentColorValue);

                      return Container(
                        width: 122,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [accent.withValues(alpha: 0.45), const Color(0xFF0F172A)],
                          ),
                          border: Border.all(color: accent, width: 2),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              planet.name,
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                            ),
                            Icon(
                              planet.puzzleType == 'jigsaw' ? Icons.extension : Icons.route,
                              size: 38,
                              color: accent,
                            ),
                            Text(
                              '${planet.totalLevels} Levels',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '★ $earned/$maxStars',
                              style: const TextStyle(fontSize: 11, color: Color(0xFFFACC15)),
                            ),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () => _openPuzzle(context, planet, 0),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF22C55E),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  minimumSize: const Size(0, 30),
                                ),
                                child: const Text('Play', style: TextStyle(fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 16),

                // Bottom Utility Dock: Settings, Help, Rate Us, More Games + All Features
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _DockItem(
                        icon: Icons.settings,
                        label: 'Settings',
                        color: const Color(0xFF38BDF8),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => SettingsScreen(state: state)),
                        ),
                      ),
                      _DockItem(
                        icon: Icons.help,
                        label: 'Help',
                        color: const Color(0xFFF59E0B),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const HelpAboutScreen()),
                        ),
                      ),
                      _DockItem(
                        icon: Icons.star,
                        label: 'Rate Us',
                        color: const Color(0xFFFACC15),
                        onTap: () => showDialog(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Rate WORLD PUZZLE'),
                            content: const Text('Enjoying the 8 planets? Thanks for supporting offline puzzle adventures!'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(context), child: const Text('5 Stars ★')),
                            ],
                          ),
                        ),
                      ),
                      Builder(
                        builder: (ctx) => _DockItem(
                          icon: Icons.apps,
                          label: 'Features',
                          color: const Color(0xFF22C55E),
                          onTap: () => Scaffold.of(ctx).openDrawer(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 3. GALAXY MAP SCREEN (Matches top-right map in image_616440.jpg)
// ============================================================================
class GalaxyMapScreen extends StatelessWidget {
  final GameState state;
  const GalaxyMapScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Galaxy Map'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Text(
                '★ ${state.totalEarnedStars}/192',
                style: const TextStyle(color: Color(0xFFFACC15), fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(14),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.05,
        ),
        itemCount: GameState.planets.length,
        itemBuilder: (context, index) {
          final planet = GameState.planets[index];
          final earned = state.planetEarnedStars(planet.id);
          final maxStars = state.planetMaxStars(planet.id);
          final accent = Color(planet.accentColorValue);

          return InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => planet.puzzleType == 'jigsaw'
                    ? JigsawPuzzleScreen(state: state, planet: planet, levelIndex: 0)
                    : MazePuzzleScreen(state: state, planet: planet, levelIndex: 0),
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: RadialGradient(
                  colors: [accent.withValues(alpha: 0.45), const Color(0xFF1E293B)],
                ),
                border: Border.all(color: accent, width: 2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.public, size: 50, color: accent),
                  const SizedBox(height: 8),
                  Text(planet.name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  Text(planet.subtitle, style: const TextStyle(fontSize: 11, color: Colors.white70)),
                  const SizedBox(height: 6),
                  Text('★ $earned/$maxStars', style: const TextStyle(color: Color(0xFFFACC15), fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ============================================================================
// 4. REAL PLAYABLE JIGSAW PUZZLE (Earth - Level 1 style)
// ============================================================================
class JigsawPuzzleScreen extends StatefulWidget {
  final GameState state;
  final PlanetInfo planet;
  final int levelIndex;
  const JigsawPuzzleScreen({
    super.key,
    required this.state,
    required this.planet,
    required this.levelIndex,
  });

  @override
  State<JigsawPuzzleScreen> createState() => _JigsawPuzzleScreenState();
}

class _JigsawPuzzleScreenState extends State<JigsawPuzzleScreen> {
  // 3x3 tiles (0..8). Index i holds tile value; solved when tiles[i] == i.
  late List<int> _tiles;
  int? _selectedIndex;
  int _moves = 0;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _resetPuzzle();
  }

  void _resetPuzzle() {
    // Solvable shuffled permutation with 2 swaps from solved state
    _tiles = [0, 1, 2, 3, 4, 5, 6, 7, 8];
    _swap(0, 4);
    _swap(2, 6);
    _selectedIndex = null;
    _moves = 0;
    _completed = false;
    setState(() {});
  }

  void _swap(int a, int b) {
    final tmp = _tiles[a];
    _tiles[a] = _tiles[b];
    _tiles[b] = tmp;
  }

  void _useHint() {
    // Find first misplaced slot and swap it with where its target tile currently sits
    for (int targetSlot = 0; targetSlot < _tiles.length; targetSlot++) {
      if (_tiles[targetSlot] != targetSlot) {
        final currentPos = _tiles.indexOf(targetSlot);
        _swap(targetSlot, currentPos);
        _moves += 1;
        _selectedIndex = null;
        _checkSolved();
        setState(() {});
        return;
      }
    }
  }

  void _onTileTap(int idx) {
    if (_completed) return;
    if (_selectedIndex == null) {
      setState(() => _selectedIndex = idx);
    } else if (_selectedIndex == idx) {
      setState(() => _selectedIndex = null);
    } else {
      _swap(_selectedIndex!, idx);
      _moves += 1;
      _selectedIndex = null;
      _checkSolved();
      setState(() {});
    }
  }

  void _checkSolved() {
    for (int i = 0; i < _tiles.length; i++) {
      if (_tiles[i] != i) return;
    }
    _completed = true;
    final stars = _moves <= 2 ? 3 : (_moves <= 5 ? 2 : 1);
    widget.state.completeLevel(
      planetId: widget.planet.id,
      levelIndex: widget.levelIndex,
      starsEarned: stars,
    );
  }

  @override
  Widget build(BuildContext context) {
    final stars = widget.state.starsByPlanet[widget.planet.id]?[widget.levelIndex] ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.planet.name} - Level ${widget.levelIndex + 1} (Jigsaw Puzzle)'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Text('★' * stars + '☆' * (3 - stars), style: const TextStyle(color: Color(0xFFFACC15), fontSize: 18)),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              _completed
                  ? 'Puzzle Solved in $_moves moves! Rewards saved.'
                  : 'Tap two tiles to swap them into order (1–9). Moves: $_moves',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: GridView.builder(
                itemCount: 9,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemBuilder: (context, idx) {
                  final tileVal = _tiles[idx];
                  final isCorrect = tileVal == idx;
                  final isSelected = _selectedIndex == idx;

                  return InkWell(
                    onTap: () => _onTileTap(idx),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: isSelected
                            ? const Color(0xFFFACC15)
                            : (isCorrect ? const Color(0xFF166534) : const Color(0xFF1E293B)),
                        border: Border.all(
                          color: isSelected ? Colors.white : const Color(0xFF38BDF8),
                          width: 2.5,
                        ),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.extension, size: 28),
                            const SizedBox(height: 4),
                            Text(
                              'Piece ${tileVal + 1}',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: isSelected ? Colors.black : Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            // Bottom Controls: Hint, Reset, Next (Matches bottom bar in image_616440.jpg)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _completed ? null : _useHint,
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFACC15), foregroundColor: Colors.black),
                    icon: const Icon(Icons.lightbulb),
                    label: const Text('Hint', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _resetPuzzle,
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF38BDF8), foregroundColor: Colors.black),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reset', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final nextLvl = (widget.levelIndex + 1) % widget.planet.totalLevels;
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => JigsawPuzzleScreen(
                            state: widget.state,
                            planet: widget.planet,
                            levelIndex: nextLvl,
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF22C55E), foregroundColor: Colors.white),
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Next', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// 5. REAL PLAYABLE MAZE ESCAPE (Mars - Level 1 style)
// ============================================================================
class MazePuzzleScreen extends StatefulWidget {
  final GameState state;
  final PlanetInfo planet;
  final int levelIndex;
  const MazePuzzleScreen({
    super.key,
    required this.state,
    required this.planet,
    required this.levelIndex,
  });

  @override
  State<MazePuzzleScreen> createState() => _MazePuzzleScreenState();
}

class _MazePuzzleScreenState extends State<MazePuzzleScreen> {
  // 5x5 grid: 0 = path, 1 = wall, (0,0) = start, (4,4) = star goal
  static const List<List<int>> _grid = [
    [0, 1, 0, 0, 0],
    [0, 1, 0, 1, 0],
    [0, 0, 0, 1, 0],
    [1, 1, 0, 0, 0],
    [0, 0, 0, 1, 0],
  ];

  int _row = 0;
  int _col = 0;
  int _moves = 0;
  bool _completed = false;

  void _reset() {
    setState(() {
      _row = 0;
      _col = 0;
      _moves = 0;
      _completed = false;
    });
  }

  void _step(int dRow, int dCol) {
    if (_completed) return;
    final nr = _row + dRow;
    final nc = _col + dCol;
    if (nr < 0 || nr >= 5 || nc < 0 || nc >= 5) return;
    if (_grid[nr][nc] == 1) return;

    setState(() {
      _row = nr;
      _col = nc;
      _moves += 1;
      if (_row == 4 && _col == 4) {
        _completed = true;
        final stars = _moves <= 8 ? 3 : (_moves <= 12 ? 2 : 1);
        widget.state.completeLevel(
          planetId: widget.planet.id,
          levelIndex: widget.levelIndex,
          starsEarned: stars,
        );
      }
    });
  }

  void _hintStep() {
    // Shortest path moves along known open corridor
    const path = [
      (1, 0), (2, 0), (2, 1), (2, 2), (3, 2), (3, 3), (3, 4), (4, 4)
    ];
    for (final step in path) {
      if ((step.$1 - _row).abs() + (step.$2 - _col).abs() == 1) {
        _step(step.$1 - _row, step.$2 - _col);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.planet.name} - Level ${widget.levelIndex + 1} (Maze Escape)'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              _completed
                  ? 'Reached the Star in $_moves moves! Rewards saved.'
                  : 'Guide the explorer to the Star ★ • Moves: $_moves',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: GridView.builder(
                itemCount: 25,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  crossAxisSpacing: 6,
                  mainAxisSpacing: 6,
                ),
                itemBuilder: (context, idx) {
                  final r = idx ~/ 5;
                  final c = idx % 5;
                  final isWall = _grid[r][c] == 1;
                  final isPlayer = r == _row && c == _col;
                  final isGoal = r == 4 && c == 4;

                  return Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: isWall
                          ? const Color(0xFF9A3412)
                          : const Color(0xFF334155),
                      border: Border.all(color: Colors.orangeAccent.withValues(alpha: 0.4)),
                    ),
                    child: Center(
                      child: isPlayer
                          ? const Icon(Icons.rocket_launch, color: Color(0xFF38BDF8), size: 28)
                          : (isGoal
                              ? const Icon(Icons.star, color: Color(0xFFFACC15), size: 30)
                              : null),
                    ),
                  );
                },
              ),
            ),
            // D-Pad Controls
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filled(onPressed: () => _step(0, -1), icon: const Icon(Icons.arrow_back)),
                const SizedBox(width: 8),
                Column(
                  children: [
                    IconButton.filled(onPressed: () => _step(-1, 0), icon: const Icon(Icons.arrow_upward)),
                    const SizedBox(height: 4),
                    IconButton.filled(onPressed: () => _step(1, 0), icon: const Icon(Icons.arrow_downward)),
                  ],
                ),
                const SizedBox(width: 8),
                IconButton.filled(onPressed: () => _step(0, 1), icon: const Icon(Icons.arrow_forward)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _completed ? null : _hintStep,
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFACC15), foregroundColor: Colors.black),
                    icon: const Icon(Icons.lightbulb),
                    label: const Text('Hint', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _reset,
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF38BDF8), foregroundColor: Colors.black),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reset', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final nextLvl = (widget.levelIndex + 1) % widget.planet.totalLevels;
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => MazePuzzleScreen(
                            state: widget.state,
                            planet: widget.planet,
                            levelIndex: nextLvl,
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF22C55E), foregroundColor: Colors.white),
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Next', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// 6. FEATURES DRAWER, ACHIEVEMENTS, SHOP, SETTINGS & HELP/ABOUT
// ============================================================================
class _FeaturesDrawer extends StatelessWidget {
  final GameState state;
  const _FeaturesDrawer({required this.state});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: Color(0xFF1E3A8A)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Text('Features', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                Text('${state.playerName} • Lv.${state.playerLevel} • ★${state.totalEarnedStars}'),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.card_giftcard),
            title: const Text('Daily Reward'),
            subtitle: Text(state.canClaimDailyReward ? 'Claim Free Gems & Coins' : 'Claimed Today'),
            onTap: () {
              Navigator.pop(context);
              state.claimDailyReward();
            },
          ),
          ListTile(
            leading: const Icon(Icons.emoji_events),
            title: const Text('Achievements'),
            subtitle: const Text('Complete Goals'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => AchievementsScreen(state: state)));
            },
          ),
          ListTile(
            leading: const Icon(Icons.storefront),
            title: const Text('Shop'),
            subtitle: const Text('Buy & Earn'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => ShopScreen(state: state)));
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Settings'),
            subtitle: const Text('Sound, Music, Vibration'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(state: state)));
            },
          ),
          ListTile(
            leading: const Icon(Icons.help),
            title: const Text('Help & About'),
            subtitle: const Text('How to Play & Game Info'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpAboutScreen()));
            },
          ),
        ],
      ),
    );
  }
}

class AchievementsScreen extends StatelessWidget {
  final GameState state;
  const AchievementsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final goals = [
      ('Star Collector', 'Earn 6 Stars across any planets', state.totalEarnedStars, 6),
      ('Level Climber', 'Reach Player Level 6', state.playerLevel, 6),
      ('Gem Hoarder', 'Hold 300 Gems', state.gems, 300),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Achievements')),
      body: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: goals.length,
        itemBuilder: (context, i) {
          final (title, desc, cur, target) = goals[i];
          final done = cur >= target;
          return Card(
            child: ListTile(
              leading: Icon(done ? Icons.check_circle : Icons.emoji_events, color: done ? Colors.greenAccent : Colors.amber),
              title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('$desc ($cur/$target)'),
              trailing: Text(done ? 'UNLOCKED' : 'IN PROGRESS'),
            ),
          );
        },
      ),
    );
  }
}

class ShopScreen extends StatelessWidget {
  final GameState state;
  const ShopScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Shop — Buy & Earn')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.diamond, color: Color(0xFFE879F9)),
              title: const Text('30 Gems Bundle'),
              subtitle: Text('Cost: 1,000 Coins (Coins: ${state.coins})'),
              trailing: ElevatedButton(
                onPressed: () {
                  if (!state.buyGemPackWithCoins()) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Not enough coins (need 1,000)')),
                    );
                  }
                },
                child: const Text('Exchange'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  final GameState state;
  const SettingsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Sound Effects'),
            value: state.soundEnabled,
            onChanged: (v) => state.updateSettings(sound: v),
          ),
          SwitchListTile(
            title: const Text('Background Music'),
            value: state.musicEnabled,
            onChanged: (v) => state.updateSettings(music: v),
          ),
          SwitchListTile(
            title: const Text('Vibration'),
            value: state.vibrationEnabled,
            onChanged: (v) => state.updateSettings(vibration: v),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.redAccent),
            title: const Text('Reset All Progress'),
            subtitle: const Text('Restore default coins, gems, and 0 stars'),
            onTap: () async {
              await state.resetAllProgress();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Progress reset to defaults')),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

class HelpAboutScreen extends StatelessWidget {
  const HelpAboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Game Info')),
      body: const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'WORLD PUZZLE\n\n'
          '• Explore 8 Planets (Earth, Mars, Ice, Desert, Magic, Jungle, Galaxy, Crystal).\n'
          '• Solve Jigsaw & Maze puzzles to earn Coins, Gems, XP, and Stars.\n'
          '• All progress and currencies save automatically on your device (offline-first).',
        ),
      ),
    );
  }
}

// ============================================================================
// REUSABLE UI WIDGETS
// ============================================================================
class _CurrencyPill extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final VoidCallback onAdd;
  const _CurrencyPill({required this.icon, required this.color, required this.value, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          const SizedBox(width: 4),
          InkWell(
            onTap: onAdd,
            child: const CircleAvatar(
              radius: 9,
              backgroundColor: Color(0xFF22C55E),
              child: Icon(Icons.add, size: 13, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideRailButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String badge;
  final Color color;
  final VoidCallback onTap;
  const _SideRailButton({
    required this.icon,
    required this.label,
    required this.badge,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 74,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color, width: 1.5),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(8)),
              child: Text(badge, style: const TextStyle(fontSize: 9, color: Color(0xFFFACC15), fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _DockItem({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}