import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/palette.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/navigation.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/layout_widgets.dart';
import '../../data/models/document.dart';
import '../../providers/workspace_providers.dart';

Future<void> renameDocument(BuildContext context, WidgetRef ref, DocumentRecord doc) async {
  final title = await textInputDialog(
    context,
    title: 'Rename document',
    initial: doc.title,
    hint: 'Document title',
    maxLength: 100,
  );
  if (title != null) await ref.read(documentsProvider.notifier).rename(doc.id, title);
}

Future<bool> deleteDocument(BuildContext context, WidgetRef ref, DocumentRecord doc) async {
  final ok = await confirmDialog(
    context,
    title: 'Delete document?',
    message:
        'This removes "${doc.title}" and its extracted text from this device. Saved knowledge and questions are kept.',
    confirmLabel: 'Delete',
    destructive: true,
  );
  if (ok) await ref.read(documentsProvider.notifier).remove(doc.id);
  return ok;
}

class DocumentTile extends ConsumerWidget {
  const DocumentTile({super.key, required this.doc});

  final DocumentRecord doc;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
      onTap: () => context.push('/document/${doc.id}'),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: p.heroGradient,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.picture_as_pdf_outlined, color: p.primaryDeep),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  '${doc.pageCount} pages  ·  ${doc.wordCount} words  ·  ${formatRelative(doc.addedAt)}',
                  style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted),
                ),
                if (doc.hasSummary)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle_outline_rounded, size: 14, color: p.success),
                        const SizedBox(width: 4),
                        Text('Summarised',
                            style: TextStyle(fontSize: 12, color: p.success, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_horiz_rounded, color: p.textMuted),
            onSelected: (a) {
              switch (a) {
                case 'open':
                  context.push('/document/${doc.id}');
                case 'ask':
                  startChat(
                    context,
                    personaId: 'research',
                    documentId: doc.id,
                    documentTitle: doc.title,
                  );
                case 'rename':
                  renameDocument(context, ref, doc);
                case 'delete':
                  deleteDocument(context, ref, doc);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'open', child: Text('Open')),
              PopupMenuItem(value: 'ask', child: Text('Ask this document')),
              PopupMenuItem(value: 'rename', child: Text('Rename')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }
}
