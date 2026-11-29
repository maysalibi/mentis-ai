import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/palette.dart';

/// Title block used at the top of every main tab. Always offers Settings.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const <Widget>[],
    this.showSettings = true,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool showSettings;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 10, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.headlineMedium),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
                    ),
                  ),
              ],
            ),
          ),
          ...actions,
          if (showSettings)
            IconButton(
              tooltip: 'Settings',
              onPressed: () => context.push('/settings'),
              icon: Icon(Icons.settings_outlined, color: p.textMuted),
            ),
        ],
      ),
    );
  }
}
