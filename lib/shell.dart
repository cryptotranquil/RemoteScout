import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/ui/animated_notch_nav_bar.dart';

/// Root navigator key so detail routes can cover the bottom nav.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: shell,
      bottomNavigationBar: AnimatedNotchNavBar(
        items: const [
          AnimatedNotchNavBarItem(
            icon: Icons.home_outlined,
            label: 'Jobs',
          ),
          AnimatedNotchNavBarItem(
            icon: Icons.bookmark_outline,
            label: 'Saved',
          ),
          AnimatedNotchNavBarItem(
            icon: Icons.article_outlined,
            label: 'Applications',
          ),
          AnimatedNotchNavBarItem(icon: Icons.person_outline, label: 'Profile'),
        ],
        currentIndex: shell.currentIndex,
        onTap: shell.goBranch,
        accentColor: isDark ? const Color(0xFF14B8A6) : const Color(0xFF1F1F1D),
        backgroundColor:
            isDark ? const Color(0xFF181A20) : const Color(0xFFFFFFFF),
        inactiveColor:
            isDark ? const Color(0xFF94A3B8) : const Color(0xFF625E55),
      ),
    );
  }
}
