import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/utils/export_markdown.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/layout_widgets.dart';
import '../../data/models/knowledge_item.dart';
import '../../providers/workspace_providers.dart';

/// Counts and bulk actions for documents, knowledge and learning questions.
class WorkspaceDataCard extends ConsumerWidget {
  const WorkspaceDataCard({super.key});

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = Palette.of(context);
    final docs = ref.watch(documentsProvider).length;
    final knowledge = ref.watch(knowledgeProvider).length;
    final questions = ref.watch(learningProvider).length;

    Future<void> exportKnowledge() async {
      try {
        await shareMarkdownFile(
          knowledgeToMarkdown(ref.read(knowledgeProvider)),
          'mentis_knowledge_library',
        );
      } catch (_) {
        if (context.mounted) _toast(context, 'Could not export your knowledge.');
      }
    }

    Future<void> confirmClear({
      required String title,
      required String message,
      required Future<void> Function() action,
      required String done,
    }) async {
      final ok = await confirmDialog(
        context,
        title: title,
        message: message,
        confirmLabel: 'Delete',
        destructive: true,
      );
      if (!ok) return;
      await action();
      if (context.mounted) _toast(context, done);
    }

    return SoftCard(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      child: Column(
        children: [
          ListTile(
            enabled: knowledge > 0,
            leading: const Icon(Icons.ios_share_rounded),
            title: const Text('Export knowledge library'),
            subtitle: Text(knowledge == 0 ? 'Nothing saved yet' : '$knowledge items as Markdown'),
            onTap: knowledge > 0 ? exportKnowledge : null,
          ),
          Divider(color: p.border),
          ListTile(
            enabled: docs > 0,
            leading: Icon(Icons.picture_as_pdf_outlined, color: docs > 0 ? p.danger : null),
            title: Text('Delete all documents',
                style: TextStyle(color: docs > 0 ? p.danger : null)),
            subtitle: Text('$docs on this device'),
            onTap: docs > 0
                ? () => confirmClear(
                      title: 'Delete all documents?',
                      message: 'Extracted text and summaries are removed. Knowledge and questions are kept.',
                      action: ref.read(documentsProvider.notifier).clear,
                      done: 'All documents deleted.',
                    )
                : null,
          ),
          Divider(color: p.border),
          ListTile(
            enabled: knowledge > 0,
            leading: Icon(Icons.lightbulb_outline, color: knowledge > 0 ? p.danger : null),
            title: Text('Delete all knowledge',
                style: TextStyle(color: knowledge > 0 ? p.danger : null)),
            subtitle: Text('$knowledge items'),
            onTap: knowledge > 0
                ? () => confirmClear(
                      title: 'Delete all knowledge?',
                      message: 'Every saved insight, note, concept and finding will be removed.',
                      action: ref.read(knowledgeProvider.notifier).clear,
                      done: 'Knowledge library cleared.',
                    )
                : null,
          ),
          Divider(color: p.border),
          ListTile(
            enabled: questions > 0,
            leading: Icon(Icons.quiz_outlined, color: questions > 0 ? p.danger : null),
            title: Text('Reset learning progress',
                style: TextStyle(color: questions > 0 ? p.danger : null)),
            subtitle: Text('$questions questions'),
            onTap: questions > 0
                ? () => confirmClear(
                      title: 'Delete all questions?',
                      message: 'Your question bank and practice progress will be removed.',
                      action: ref.read(learningProvider.notifier).clear,
                      done: 'Learning data cleared.',
                    )
                : null,
          ),
        ],
      ),
    );
  }
}
