import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/palette.dart';
import '../../core/widgets/layout_widgets.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      backgroundColor: p.bg,
      body: GradientBackground(
        child: SafeArea(bottom: false, child: shell),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: p.border))),
        child: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded, color: p.primaryDeep),
              label: 'Home',
            ),
            NavigationDestination(
              icon: const Icon(Icons.forum_outlined),
              selectedIcon: Icon(Icons.forum_rounded, color: p.primaryDeep),
              label: 'Workspace',
            ),
            NavigationDestination(
              icon: const Icon(Icons.biotech_outlined),
              selectedIcon: Icon(Icons.biotech, color: p.primaryDeep),
              label: 'Research',
            ),
            NavigationDestination(
              icon: const Icon(Icons.collections_bookmark_outlined),
              selectedIcon: Icon(Icons.collections_bookmark, color: p.primaryDeep),
              label: 'Library',
            ),
            NavigationDestination(
              icon: const Icon(Icons.school_outlined),
              selectedIcon: Icon(Icons.school, color: p.primaryDeep),
              label: 'Learn',
            ),
          ],
        ),
      ),
    );
  }
}
