import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/palette.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/text_utils.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/layout_widgets.dart';
import '../../core/widgets/progress.dart';
import '../../data/models/knowledge_item.dart';
import '../../data/models/learning_question.dart';
import '../../providers/workspace_providers.dart';
import 'knowledge_editor.dart';

class KnowledgeCard extends ConsumerWidget {
  const KnowledgeCard({super.key, required this.item});

  final KnowledgeItem item;

  Future<void> _makeQuestions(BuildContext context, WidgetRef ref) async {
    final body = item.content.length > 6000 ? item.content.substring(0, 6000) : item.content;
    final List<LearningQuestion>? questions = await runWithProgress<List<LearningQuestion>>(
      context,
      'Writing questions from this note...',
      () => ref.read(aiTasksProvider).generateQuestions(
            sourceTitle: item.title,
            passages: '${item.title}\n$body',
            docId: item.docId,
            defaultPage: item.page,
            count: 5,
          ),
    );
    if (questions == null) return;
    await ref.read(learningProvider.notifier).addAll(questions);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Added ${questions.length} questions to your Learn bank.'),
          action: SnackBarAction(
            label: 'Practice',
            onPressed: () => context.push('/learn/practice'),
          ),
        ),
      );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete this item?',
      message: 'It will be removed from your Knowledge Library.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (ok) await ref.read(knowledgeProvider.notifier).remove(item.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    final hasDoc = item.docId != null &&
        ref.watch(documentsProvider).any((d) => d.id == item.docId);

    return SoftCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 14),
      onTap: () => showKnowledgeEditor(context, draft: KnowledgeDraft.fromItem(item)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: p.lavenderSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(item.type.icon, size: 14, color: p.lavender),
                    const SizedBox(width: 5),
                    Text(
                      item.type.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: p.text,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatRelative(item.updatedAt),
                style: theme.textTheme.labelSmall?.copyWith(color: p.textMuted),
              ),
              const Spacer(),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_horiz_rounded, color: p.textMuted),
                onSelected: (a) {
                  switch (a) {
                    case 'quiz':
                      _makeQuestions(context, ref);
                    case 'open':
                      context.push('/document/${item.docId}');
                    case 'delete':
                      _delete(context, ref);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'quiz', child: Text('Make practice questions')),
                  if (hasDoc) const PopupMenuItem(value: 'open', child: Text('Open source document')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  snippet(item.content, 220),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted, height: 1.4),
                ),
                if (item.sourceLabel.isNotEmpty || item.tags.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (item.sourceLabel.isNotEmpty)
                        _MetaChip(icon: Icons.picture_as_pdf_outlined, text: item.sourceLabel),
                      for (final t in item.tags.take(3)) _MetaChip(icon: Icons.tag, text: t),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 240),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: p.textMuted),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: p.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}
