import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/palette.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/layout_widgets.dart';
import '../../core/widgets/persona_avatar.dart';
import '../../data/models/conversation.dart';
import '../../providers/personas_provider.dart';

class ConversationTile extends ConsumerWidget {
  const ConversationTile({super.key, required this.conversation, this.trailing});

  final Conversation conversation;
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    ref.watch(personasProvider);
    final persona = ref.read(personasProvider.notifier).byId(conversation.personaId);

    return SoftCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
      onTap: () => context.push('/chat/${conversation.id}'),
      child: Row(
        children: [
          PersonaAvatar(persona: persona, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        conversation.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (conversation.pinned)
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Icon(Icons.push_pin_rounded, size: 14, color: p.primaryDeep),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  conversation.preview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted, height: 1.35),
                ),
                const SizedBox(height: 6),
                Text(
                  '${persona.name}  ·  ${formatRelative(conversation.updatedAt)}',
                  style: theme.textTheme.labelSmall?.copyWith(color: p.textMuted),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing! else Icon(Icons.chevron_right_rounded, color: p.textMuted),
        ],
      ),
    );
  }
}
