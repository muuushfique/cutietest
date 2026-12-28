import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../state/player_provider.dart';
import '../theme/cutiepy_theme.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/mini_player.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _tabIndex = 0;

  static const _navItems = [
    GlassBottomNavItem(
      label: 'Home',
      icon: LucideIcons.house,
      activeIcon: LucideIcons.house,
    ),
    GlassBottomNavItem(
      label: 'Search',
      icon: LucideIcons.search,
      activeIcon: LucideIcons.search,
    ),
    GlassBottomNavItem(
      label: 'Library',
      icon: LucideIcons.library,
      activeIcon: LucideIcons.library,
    ),
    GlassBottomNavItem(
      label: 'Settings',
      icon: LucideIcons.slidersHorizontal,
      activeIcon: LucideIcons.slidersHorizontal,
    ),
  ];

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
      backgroundColor: CutiepyColors.obsidian,
      extendBody: true,
      body: AmbientAuroraBackground(
        intensity: 0.28,
        child: Stack(
          children: [
            // IndexedStack preserves scroll position across every tab!
            IndexedStack(
              index: _tabIndex,
              children: [
                HomeScreen(onSwitchTab: _setTab),
                const SearchScreen(),
                const LibraryScreen(),
                const SettingsScreen(),
              ],
            ),

            // Bottom subtle dark vignette so floating glass nav pops cleanly
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: hasTrack ? 170 : 108,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        CutiepyColors.obsidian.withValues(alpha: 0.85),
                        CutiepyColors.obsidian,
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Floating Mini-Player + Floating iOS Liquid Glass Bottom Nav Pill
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
                      duration: const Duration(milliseconds: 280),
                      switchInCurve: Curves.easeOutCubic,
                      child: hasTrack
                          ? const Padding(
                              key: ValueKey('mini_player'),
                              padding: EdgeInsets.only(bottom: 10),
                              child: FloatingMiniPlayer(),
                            )
                          : const SizedBox.shrink(key: ValueKey('no_mini')),
                    ),
                    GlassBottomNavPill(
                      items: _navItems,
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
