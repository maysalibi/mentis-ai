import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/feedback_widgets.dart';
import '../../providers/workspace_providers.dart';
import '../documents/document_actions.dart';
import '../documents/document_tile.dart';

class DocumentsTab extends ConsumerStatefulWidget {
  const DocumentsTab({super.key});

  @override
  ConsumerState<DocumentsTab> createState() => _DocumentsTabState();
}

class _DocumentsTabState extends ConsumerState<DocumentsTab> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final docs = ref.watch(documentsProvider);
    final q = _query.trim().toLowerCase();
    final items = q.isEmpty
        ? docs
        : docs
            .where((d) =>
                d.title.toLowerCase().contains(q) || d.fileName.toLowerCase().contains(q))
            .toList();

    if (docs.isEmpty) {
      return EmptyState(
        icon: Icons.picture_as_pdf_outlined,
        title: 'No documents yet',
        message: 'Upload a scientific PDF to read, search and question it.',
        actionLabel: 'Upload a PDF',
        onAction: () => importPdf(context, ref),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Search documents',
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
                tooltip: 'Upload a PDF',
                onPressed: () => importPdf(context, ref),
                icon: const Icon(Icons.upload_file_rounded),
              ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Nothing found',
                  message: 'No document title matches your search.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  itemCount: items.length,
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: DocumentTile(doc: items[i]),
                  ),
                ),
        ),
      ],
    );
  }
}
