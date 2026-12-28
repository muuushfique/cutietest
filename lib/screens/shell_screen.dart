import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/player_provider.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/mini_player.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'search_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  /// 0 = Home, 1 = Your Library, 2 = Search
  int _tabIndex = 0;

  void _setTab(int index) {
    if (_tabIndex == index) return;
    setState(() => _tabIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final hasTrack = context.select<PlayerProvider, bool>(
      (p) => p.currentTrack != null,
    );

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      extendBody: true,
      body: AmbientAuroraBackground(
        intensity: 0.24,
        child: Stack(
          children: [
            // IndexedStack preserves scroll position across Home, Library & Search
            IndexedStack(
              index: _tabIndex,
              children: [
                HomeScreen(onSwitchTab: _setTab),
                const LibraryScreen(),
                const SearchScreen(),
              ],
            ),

            // Soft bottom gradient so floating Liquid Glass controls pop crisply
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: hasTrack ? 168 : 104,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        const Color(0xFF121212).withValues(alpha: 0.85),
                        const Color(0xFF121212),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Floating Mini-Player + Split iOS 26 Liquid Glass Nav Bar
            Positioned(
              left: 14,
              right: 14,
              bottom: 12,
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      switchInCurve: Curves.easeOutCubic,
                      child: hasTrack
                          ? const Padding(
                              key: ValueKey('mini_player'),
                              padding: EdgeInsets.only(bottom: 10),
                              child: FloatingMiniPlayer(),
                            )
                          : const SizedBox.shrink(key: ValueKey('no_mini')),
                    ),
                    SplitLiquidGlassNavBar(
                      currentIndex: _tabIndex,
                      onTap: _setTab,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
