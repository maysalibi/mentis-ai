import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/export_markdown.dart';
import '../../core/widgets/feedback_widgets.dart';
import '../../data/models/knowledge_item.dart';
import '../../providers/workspace_providers.dart';
import '../knowledge/knowledge_card.dart';
import '../knowledge/knowledge_editor.dart';

class KnowledgeTab extends ConsumerStatefulWidget {
  const KnowledgeTab({super.key});

  @override
  ConsumerState<KnowledgeTab> createState() => _KnowledgeTabState();
}

class _KnowledgeTabState extends ConsumerState<KnowledgeTab> {
  final _search = TextEditingController();
  String _query = '';
  KnowledgeType? _filter;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _export(List<KnowledgeItem> items) async {
    try {
      await shareMarkdownFile(knowledgeToMarkdown(items), 'mentis_knowledge_library');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Could not export your knowledge.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(knowledgeProvider);
    final items = ref.read(knowledgeProvider.notifier).search(_query, type: _filter);

    if (all.isEmpty) {
      return EmptyState(
        icon: Icons.lightbulb_outline,
        title: 'Nothing saved yet',
        message:
            'Save answers from chats, document summaries and key concepts here, or write your own notes.',
        actionLabel: 'New note',
        onAction: () => showKnowledgeEditor(context),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Search your knowledge',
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
              ),
              const SizedBox(width: 10),
              IconButton.filled(
                tooltip: 'New note',
                onPressed: () => showKnowledgeEditor(context),
                icon: const Icon(Icons.add_rounded),
              ),
              IconButton(
                tooltip: 'Export as Markdown',
                onPressed: () => _export(all),
                icon: const Icon(Icons.ios_share_rounded),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('All'),
                  selected: _filter == null,
                  onSelected: (_) => setState(() => _filter = null),
                ),
              ),
              for (final t in KnowledgeType.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(t.label),
                    selected: _filter == t,
                    onSelected: (_) => setState(() => _filter = _filter == t ? null : t),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Nothing found',
                  message: 'Try different words or clear the filter.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  itemCount: items.length,
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: KnowledgeCard(key: ValueKey(items[i].id), item: items[i]),
                  ),
                ),
        ),
      ],
    );
  }
}
