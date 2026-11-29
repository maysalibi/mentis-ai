import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/utils/export.dart';
import '../../core/utils/navigation.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/feedback_widgets.dart';
import '../../data/models/conversation.dart';
import '../../providers/conversations_provider.dart';
import '../../providers/personas_provider.dart';
import 'conversation_tile.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key, this.embedded = false});

  /// Hides the large page title when shown inside the Workspace tab.
  final bool embedded;

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Conversation> _filter(List<Conversation> all) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all.where((c) {
      if (c.title.toLowerCase().contains(q)) return true;
      return c.messages.any((m) => m.content.toLowerCase().contains(q));
    }).toList();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _delete(Conversation c) async {
    final notifier = ref.read(conversationsProvider.notifier);
    await notifier.remove(c.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Conversation deleted'),
          action: SnackBarAction(label: 'Undo', onPressed: () => notifier.upsert(c)),
        ),
      );
  }

  Future<void> _onMenu(String action, Conversation c) async {
    final notifier = ref.read(conversationsProvider.notifier);
    switch (action) {
      case 'pin':
        await notifier.togglePin(c.id);
      case 'rename':
        final title = await textInputDialog(
          context,
          title: 'Rename conversation',
          initial: c.title,
          hint: 'Conversation title',
        );
        if (title != null) await notifier.rename(c.id, title);
      case 'share':
        try {
          final personas = ref.read(personasProvider.notifier);
          await shareConversations(
            [c],
            personaName: (id) => personas.byId(id).name,
            fileName: c.title,
          );
        } catch (_) {
          if (mounted) _toast('Could not share this conversation.');
        }
      case 'delete':
        final ok = await confirmDialog(
          context,
          title: 'Delete conversation?',
          message: 'This removes "${c.title}" from your device.',
          confirmLabel: 'Delete',
          destructive: true,
        );
        if (ok) await _delete(c);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    final all = ref.watch(conversationsProvider);
    final items = _filter(all);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.embedded) ...[
                Text('Conversations', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  'Everything stays on this device.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
                ),
              ],
              if (all.isNotEmpty) ...[
                SizedBox(height: widget.embedded ? 0 : 14),
                TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search your conversations',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: all.isEmpty
              ? EmptyState(
                  icon: Icons.forum_outlined,
                  title: 'No conversations yet',
                  message: 'Start a chat and it will appear here, ready to pick up any time.',
                  actionLabel: 'New conversation',
                  onAction: () => startChat(context),
                )
              : items.isEmpty
                  ? const EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'Nothing found',
                      message: 'Try a different word or clear the search.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        final c = items[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Dismissible(
                            key: ValueKey(c.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 24),
                              decoration: BoxDecoration(
                                color: p.danger.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Icon(Icons.delete_outline_rounded, color: p.danger),
                            ),
                            onDismissed: (_) => _delete(c),
                            child: ConversationTile(
                              conversation: c,
                              trailing: PopupMenuButton<String>(
                                icon: Icon(Icons.more_horiz_rounded, color: p.textMuted),
                                onSelected: (a) => _onMenu(a, c),
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: 'pin',
                                    child: Text(c.pinned ? 'Unpin' : 'Pin to top'),
                                  ),
                                  const PopupMenuItem(value: 'rename', child: Text('Rename')),
                                  const PopupMenuItem(value: 'share', child: Text('Share as Markdown')),
                                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
