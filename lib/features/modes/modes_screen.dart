import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/palette.dart';
import '../../core/utils/navigation.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/layout_widgets.dart';
import '../../core/widgets/persona_avatar.dart';
import '../../data/models/persona.dart';
import '../../providers/personas_provider.dart';

class ModesScreen extends ConsumerWidget {
  const ModesScreen({super.key, this.embedded = false});

  /// Hides the large page title when shown inside the Workspace tab.
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    final personas = ref.watch(personasProvider);
    final builtIn = personas.where((x) => !x.isCustom).toList();
    final custom = personas.where((x) => x.isCustom).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        if (!embedded) ...[
          Text('Modes', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(
            'Each mode shapes how Mentis thinks and responds.',
            style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
          ),
          const SizedBox(height: 18),
        ],
        GradientButton(
          label: 'Create your own mode',
          icon: Icons.add_rounded,
          onPressed: () => context.push('/persona/new'),
        ),
        const SectionLabel('Built-in'),
        for (final persona in builtIn)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _PersonaTile(persona: persona),
          ),
        if (custom.isNotEmpty) ...[
          const SectionLabel('Your modes'),
          for (final persona in custom)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _PersonaTile(persona: persona),
            ),
        ],
      ],
    );
  }
}

class _PersonaTile extends ConsumerWidget {
  const _PersonaTile({required this.persona});

  final Persona persona;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
      onTap: () => startChat(context, personaId: persona.id),
      child: Row(
        children: [
          PersonaAvatar(persona: persona, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  persona.name,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  persona.tagline,
                  style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted, height: 1.35),
                ),
              ],
            ),
          ),
          if (persona.isCustom)
            PopupMenuButton<String>(
              icon: Icon(Icons.more_horiz_rounded, color: p.textMuted),
              onSelected: (action) async {
                if (action == 'edit') {
                  context.push('/persona/${persona.id}/edit');
                } else if (action == 'delete') {
                  final ok = await confirmDialog(
                    context,
                    title: 'Delete this mode?',
                    message:
                        'Existing chats that used "${persona.name}" will continue with the default Mentis mode.',
                    confirmLabel: 'Delete',
                    destructive: true,
                  );
                  if (ok) await ref.read(personasProvider.notifier).remove(persona.id);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            )
          else
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Icon(Icons.chevron_right_rounded, color: p.textMuted),
            ),
        ],
      ),
    );
  }
}
