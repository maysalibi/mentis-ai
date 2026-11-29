import 'package:flutter/material.dart';

import '../../core/theme/palette.dart';
import '../../core/widgets/layout_widgets.dart';
import 'settings_screen.dart';

/// Hosts the existing settings list as a pushed page with a back button.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(),
      body: const GradientBackground(
        child: SafeArea(top: false, child: SettingsScreen()),
      ),
    );
  }
}
