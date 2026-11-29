import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/utils/navigation.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/layout_widgets.dart';
import '../../core/widgets/screen_header.dart';
import '../../data/models/document.dart';
import '../../providers/workspace_providers.dart';
import '../documents/document_actions.dart';
import '../documents/document_tile.dart';

/// Research Workspace: bring in a PDF, then analyse and question it.
class ResearchScreen extends ConsumerWidget {
  const ResearchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    final docs = ref.watch(documentsProvider);

    return Column(
      children: [
        const ScreenHeader(
          title: 'Research',
          subtitle: 'Analyse scientific PDFs with sources',
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              SoftCard(
                gradient: p.heroGradient,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.biotech_outlined, color: p.primaryDeep),
                        const SizedBox(width: 8),
                        Text('Analyse a paper', style: theme.textTheme.titleLarge),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Upload a PDF. Mentis reads it on your device, then you can summarise it, ask questions with page references, extract key concepts and turn it into practice questions.',
                      style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted, height: 1.45),
                    ),
                    const SizedBox(height: 16),
                    GradientButton(
                      label: 'Upload a PDF',
                      icon: Icons.upload_file_rounded,
                      onPressed: () => importPdf(context, ref),
                    ),
                  ],
                ),
              ),
              if (docs.isNotEmpty) ...[
                const SizedBox(height: 14),
                SoftCard(
                  onTap: () => startChat(
                    context,
                    personaId: 'research',
                    documentId: kAllDocuments,
                    documentTitle: 'All documents',
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(color: p.lavenderSoft, shape: BoxShape.circle),
                        child: Icon(Icons.travel_explore_rounded, color: p.lavender),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ask across your library',
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'One question, answered from all ${docs.length} document${docs.length == 1 ? '' : 's'}.',
                              style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: p.textMuted),
                    ],
                  ),
                ),
              ],
              const SectionLabel('Recent documents'),
              if (docs.isEmpty)
                SoftCard(
                  child: Text(
                    'No documents yet. Upload a PDF to begin.',
                    style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
                  ),
                )
              else
                for (final d in docs.take(6))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: DocumentTile(doc: d),
                  ),
              const SectionLabel('How answers are produced'),
              SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Step(icon: Icons.description_outlined, text: 'Text is extracted from the PDF on your device, page by page.'),
                    _Step(icon: Icons.manage_search_rounded, text: 'Your question retrieves the best-matching passages by keyword (BM25).'),
                    _Step(icon: Icons.fact_check_outlined, text: 'Only those passages go to your AI provider, which must cite them as page references.'),
                    _Step(icon: Icons.info_outline_rounded, text: 'This is keyword retrieval, not semantic vector search. Scanned PDFs without text are not supported.'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: p.primaryDeep),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: 13.5, height: 1.4, color: p.text)),
          ),
        ],
      ),
    );
  }
}
