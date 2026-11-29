import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/palette.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/navigation.dart';
import '../../core/widgets/feedback_widgets.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/layout_widgets.dart';
import '../../core/widgets/progress.dart';
import '../../data/models/document.dart';
import '../../data/models/knowledge_item.dart';
import '../../data/services/ai_tasks.dart';
import '../../data/services/retrieval_service.dart';
import '../../providers/workspace_providers.dart';
import '../chat/message_bubble.dart';
import '../knowledge/knowledge_editor.dart';
import '../learn/learn_actions.dart';
import 'document_tile.dart';

class DocumentDetailScreen extends ConsumerStatefulWidget {
  const DocumentDetailScreen({super.key, required this.documentId});

  final String documentId;

  @override
  ConsumerState<DocumentDetailScreen> createState() => _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends ConsumerState<DocumentDetailScreen> {
  final _query = TextEditingController();
  List<RetrievalHit>? _hits;
  bool _searching = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _summarize(DocumentRecord doc) async {
    final content = await ref.read(workspaceStorageProvider).loadContent(doc.id);
    if (!mounted) return;
    if (content == null) {
      _toast('The document text is missing.');
      return;
    }
    final SummaryResult? result = await runWithProgress<SummaryResult>(
      context,
      'Reading and summarising "${doc.title}"...',
      () => ref.read(aiTasksProvider).summarize(doc, content),
    );
    if (result == null) return;
    await ref.read(documentsProvider.notifier).setSummary(doc.id, result.text, result.note);
  }

  Future<void> _concepts(DocumentRecord doc) async {
    final content = await ref.read(workspaceStorageProvider).loadContent(doc.id);
    if (!mounted) return;
    if (content == null) {
      _toast('The document text is missing.');
      return;
    }
    final List<KnowledgeItem>? items = await runWithProgress<List<KnowledgeItem>>(
      context,
      'Extracting key concepts...',
      () => ref.read(aiTasksProvider).extractConcepts(doc: doc, content: content),
    );
    if (items == null) return;
    await ref.read(knowledgeProvider.notifier).addAll(items);
    if (mounted) _toast('Saved ${items.length} concepts to your Knowledge Library.');
  }

  Future<void> _search(DocumentRecord doc) async {
    final q = _query.text.trim();
    if (q.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _searching = true);
    try {
      final result = await ref.read(retrievalServiceProvider).search(
            documents: [doc],
            documentId: doc.id,
            query: q,
            k: 6,
          );
      if (!mounted) return;
      setState(() => _hits = result.sampled ? <RetrievalHit>[] : result.hits);
    } catch (_) {
      if (mounted) _toast('Search failed. Please try again.');
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    final doc = ref.watch(documentsProvider.select((list) {
      for (final d in list) {
        if (d.id == widget.documentId) return d;
      }
      return null;
    }));

    if (doc == null) {
      return Scaffold(
        backgroundColor: p.bg,
        appBar: AppBar(),
        body: GradientBackground(
          child: EmptyState(
            icon: Icons.find_in_page_outlined,
            title: 'Document not found',
            message: 'It may have been deleted.',
            actionLabel: 'Go back',
            onAction: () => context.pop(),
          ),
        ),
      );
    }

    final content = ref.watch(documentContentProvider(doc.id));

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: Text(doc.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        titleTextStyle: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz_rounded),
            onSelected: (a) async {
              if (a == 'rename') {
                await renameDocument(context, ref, doc);
              } else if (a == 'delete') {
                final deleted = await deleteDocument(context, ref, doc);
                if (deleted && context.mounted) context.pop();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'rename', child: Text('Rename')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
      body: GradientBackground(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              SoftCard(
                gradient: p.heroGradient,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(doc.title, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 6),
                    Text(
                      '${doc.fileName}\n${doc.pageCount} pages  ·  ${doc.wordCount} words  ·  added ${formatFullDate(doc.addedAt)}',
                      style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted, height: 1.5),
                    ),
                    const SizedBox(height: 16),
                    GradientButton(
                      label: 'Ask this document',
                      icon: Icons.chat_bubble_outline_rounded,
                      onPressed: () => startChat(
                        context,
                        personaId: 'research',
                        documentId: doc.id,
                        documentTitle: doc.title,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () => _summarize(doc),
                    icon: const Icon(Icons.summarize_outlined, size: 18),
                    label: Text(doc.hasSummary ? 'Re-summarise' : 'Summarise'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => generateQuestionsForDocument(context, ref, doc),
                    icon: const Icon(Icons.quiz_outlined, size: 18),
                    label: const Text('Make questions'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _concepts(doc),
                    icon: const Icon(Icons.account_tree_outlined, size: 18),
                    label: const Text('Key concepts'),
                  ),
                ],
              ),
              const SectionLabel('Summary'),
              if (doc.hasSummary)
                SoftCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MarkdownBody(
                        data: doc.summary!,
                        selectable: true,
                        styleSheet: buildMarkdownStyle(p),
                      ),
                      if (doc.summaryNote != null) ...[
                        const SizedBox(height: 10),
                        Text(doc.summaryNote!,
                            style: TextStyle(fontSize: 12.5, color: p.danger, height: 1.35)),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        'AI-generated from the extracted text. Verify against the original paper.',
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => showKnowledgeEditor(
                            context,
                            draft: KnowledgeDraft(
                              type: KnowledgeType.finding,
                              title: 'Summary: ${doc.title}',
                              content: doc.summary!,
                              docId: doc.id,
                              docTitle: doc.title,
                            ),
                          ),
                          icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                          label: const Text('Save to Knowledge'),
                        ),
                      ),
                    ],
                  ),
                )
              else
                SoftCard(
                  child: Text(
                    'No summary yet. Tap Summarise to generate a structured overview with page references.',
                    style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted, height: 1.4),
                  ),
                ),
              const SectionLabel('Find passages'),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _query,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _search(doc),
                      decoration: const InputDecoration(
                        hintText: 'Search this document by keyword',
                        prefixIcon: Icon(Icons.manage_search_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    tooltip: 'Search',
                    onPressed: _searching ? null : () => _search(doc),
                    icon: const Icon(Icons.search_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Local keyword ranking (BM25). It finds passages that use your words, not synonyms.',
                style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted),
              ),
              const SizedBox(height: 10),
              if (_searching)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: TypingIndicator()),
                )
              else if (_hits != null && _hits!.isEmpty)
                SoftCard(
                  child: Text(
                    'No passages contain those words. Try other terms.',
                    style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
                  ),
                )
              else if (_hits != null)
                for (final h in _hits!)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SoftCard(
                      padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.menu_book_outlined, size: 15, color: p.primaryDeep),
                              const SizedBox(width: 6),
                              Text('Page ${h.chunk.page}',
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                              const Spacer(),
                              IconButton(
                                tooltip: 'Save to Knowledge',
                                visualDensity: VisualDensity.compact,
                                icon: Icon(Icons.bookmark_add_outlined, size: 19, color: p.textMuted),
                                onPressed: () => showKnowledgeEditor(
                                  context,
                                  draft: KnowledgeDraft(
                                    type: KnowledgeType.finding,
                                    title: '${doc.title} - p. ${h.chunk.page}',
                                    content: h.chunk.text,
                                    docId: doc.id,
                                    docTitle: doc.title,
                                    page: h.chunk.page,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: SelectableText(
                              h.chunk.text,
                              style: TextStyle(height: 1.5, color: p.text, fontSize: 14.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              const SectionLabel('Pages'),
              content.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, __) => const ErrorBanner(message: 'Could not load the document text.'),
                data: (c) {
                  if (c == null) {
                    return const ErrorBanner(message: 'The extracted text for this document is missing.');
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < c.pages.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            decoration: BoxDecoration(
                              color: p.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: p.border),
                            ),
                            child: Theme(
                              data: theme.copyWith(dividerColor: Colors.transparent),
                              child: ExpansionTile(
                                tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                                title: Text('Page ${i + 1}',
                                    style: const TextStyle(fontWeight: FontWeight.w700)),
                                subtitle: Text(
                                  c.pages[i].isEmpty
                                      ? 'No text on this page'
                                      : c.pages[i].replaceAll(RegExp(r'\s+'), ' '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SelectableText(
                                    c.pages[i].isEmpty ? '(empty)' : c.pages[i],
                                    style: TextStyle(height: 1.55, color: p.text, fontSize: 14.5),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
