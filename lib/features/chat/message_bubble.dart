import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/palette.dart';
import '../../core/widgets/feedback_widgets.dart';
import '../../data/models/citation.dart';
import '../../data/models/message.dart';
import '../knowledge/knowledge_editor.dart';
import '../../data/models/knowledge_item.dart';

MarkdownStyleSheet buildMarkdownStyle(Palette p) {
  return MarkdownStyleSheet(
    p: TextStyle(fontSize: 15.5, height: 1.5, color: p.text),
    h1: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: p.text, height: 1.3),
    h2: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: p.text, height: 1.3),
    h3: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: p.text, height: 1.3),
    strong: const TextStyle(fontWeight: FontWeight.w700),
    em: const TextStyle(fontStyle: FontStyle.italic),
    a: TextStyle(color: p.primaryDeep, decoration: TextDecoration.underline),
    blockquote: TextStyle(color: p.textMuted, fontSize: 15, height: 1.45),
    blockquotePadding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
    blockquoteDecoration: BoxDecoration(
      color: p.lavenderSoft,
      borderRadius: BorderRadius.circular(12),
      border: Border(left: BorderSide(color: p.lavender, width: 3)),
    ),
    code: TextStyle(
      fontFamily: 'monospace',
      fontSize: 13.5,
      color: p.text,
      backgroundColor: p.primarySoft,
    ),
    codeblockPadding: const EdgeInsets.all(12),
    codeblockDecoration: BoxDecoration(
      color: p.surfaceAlt,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: p.border),
    ),
    listBullet: TextStyle(color: p.primaryDeep, fontSize: 15.5),
    tableBorder: TableBorder.all(color: p.border, width: 1),
    tableHead: const TextStyle(fontWeight: FontWeight.w700),
    tableCellsPadding: const EdgeInsets.all(8),
    horizontalRuleDecoration: BoxDecoration(
      border: Border(top: BorderSide(color: p.border, width: 1.5)),
    ),
  );
}

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    this.isLast = false,
    this.canRegenerate = false,
    this.onRegenerate,
    this.onSave,
  });

  final ChatMessage message;
  final bool isLast;
  final bool canRegenerate;
  final VoidCallback? onRegenerate;

  /// Called when the user taps "Save to Knowledge" on an assistant answer.
  final VoidCallback? onSave;

  void _copy(BuildContext context) {
    Clipboard.setData(ClipboardData(text: message.content));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Copied to clipboard'), duration: Duration(seconds: 2)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return message.isUser ? _user(context, width) : _assistant(context, width);
  }

  Widget _user(BuildContext context, double width) {
    final p = Palette.of(context);
    return Align(
      alignment: Alignment.centerRight,
      child: GestureDetector(
        onLongPress: () => _copy(context),
        child: Container(
          constraints: BoxConstraints(maxWidth: width * 0.82),
          margin: const EdgeInsets.only(bottom: 14, left: 40),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: p.buttonGradient,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(22),
              topRight: Radius.circular(22),
              bottomLeft: Radius.circular(22),
              bottomRight: Radius.circular(6),
            ),
            boxShadow: [BoxShadow(color: p.shadow, blurRadius: 14, offset: const Offset(0, 6))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (message.hasAttachment)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: p.onPrimary.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.description_outlined, size: 16, color: p.onPrimary),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          message.attachmentName ?? 'File',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.onPrimary, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              SelectableText(
                message.content,
                style: TextStyle(color: p.onPrimary, fontSize: 15.5, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _assistant(BuildContext context, double width) {
    final p = Palette.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: width * 0.94),
        margin: const EdgeInsets.only(bottom: 14, right: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: BoxDecoration(
                color: p.surface,
                border: Border.all(color: p.border),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(22),
                  topRight: Radius.circular(22),
                  bottomLeft: Radius.circular(6),
                  bottomRight: Radius.circular(22),
                ),
                boxShadow: [BoxShadow(color: p.shadow, blurRadius: 14, offset: const Offset(0, 6))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.grounded)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.fact_check_outlined, size: 15, color: p.lavender),
                          const SizedBox(width: 5),
                          Text(
                            'Based on your documents',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: p.lavender,
                            ),
                          ),
                        ],
                      ),
                    ),
                  MarkdownBody(
                    data: message.content,
                    selectable: true,
                    styleSheet: buildMarkdownStyle(p),
                    onTapLink: (text, href, title) {
                      final uri = href == null ? null : Uri.tryParse(href);
                      if (uri != null) {
                        launchUrl(uri, mode: LaunchMode.externalApplication);
                      }
                    },
                  ),
                  if (message.grounded && message.citations.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        'No source passages were cited. Treat this answer as unsupported by your documents.',
                        style: TextStyle(fontSize: 12.5, color: p.danger, height: 1.35),
                      ),
                    ),
                  if (message.citations.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final c in message.citations)
                          ActionChip(
                            avatar: Icon(Icons.menu_book_outlined, size: 15, color: p.primaryDeep),
                            label: Text(
                              '${c.label} · p.${c.page}',
                              style: const TextStyle(fontSize: 12.5),
                            ),
                            onPressed: () => _showSource(context, c),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Copy',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _copy(context),
                  icon: Icon(Icons.content_copy_rounded, size: 17, color: p.textMuted),
                ),
                if (onSave != null)
                  IconButton(
                    tooltip: 'Save to Knowledge',
                    visualDensity: VisualDensity.compact,
                    onPressed: onSave,
                    icon: Icon(Icons.bookmark_add_outlined, size: 19, color: p.textMuted),
                  ),
                if (isLast && canRegenerate)
                  IconButton(
                    tooltip: 'Regenerate',
                    visualDensity: VisualDensity.compact,
                    onPressed: onRegenerate,
                    icon: Icon(Icons.refresh_rounded, size: 19, color: p.textMuted),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showSource(BuildContext context, Citation c) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: p.bg,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.92,
        minChildSize: 0.35,
        builder: (scrollContext, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text('Source ${c.label}', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              '${c.docTitle}  ·  page ${c.page}',
              style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.border),
              ),
              child: SelectableText(
                c.excerpt,
                style: TextStyle(fontSize: 15, height: 1.55, color: p.text),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Retrieved passage from the extracted PDF text. This is evidence from the document, not model output.',
              style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                if (c.docId.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      context.push('/document/${c.docId}');
                    },
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('Open document'),
                  ),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    showKnowledgeEditor(
                      context,
                      draft: KnowledgeDraft(
                        type: KnowledgeType.finding,
                        title: '${c.docTitle} - p. ${c.page}',
                        content: c.excerpt,
                        docId: c.docId.isEmpty ? null : c.docId,
                        docTitle: c.docTitle,
                        page: c.page,
                      ),
                    );
                  },
                  icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                  label: const Text('Save excerpt'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class TypingBubble extends StatelessWidget {
  const TypingBubble({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: p.surface,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(22),
        ),
        child: const TypingIndicator(),
      ),
    );
  }
}
