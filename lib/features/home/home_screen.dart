import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/palette.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/navigation.dart';
import '../../core/widgets/layout_widgets.dart';
import '../../providers/conversations_provider.dart';
import '../../providers/providers.dart';
import '../../providers/settings_provider.dart';
import '../../providers/workspace_providers.dart';
import '../documents/document_actions.dart';
import '../documents/document_tile.dart';
import '../history/conversation_tile.dart';
import '../knowledge/knowledge_card.dart';
import '../knowledge/knowledge_editor.dart';

/// Dashboard: overview of documents, conversations, knowledge and practice,
/// with one-tap actions that start each part of the workflow.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final convos = ref.watch(conversationsProvider);
    final docs = ref.watch(documentsProvider);
    final knowledge = ref.watch(knowledgeProvider);
    final questions = ref.watch(learningProvider);
    final keyAsync = ref.watch(apiKeyProvider);
    final missingKey = keyAsync.hasValue && (keyAsync.value ?? '').isEmpty;

    final due = questions.where((q) => q.isDue).length;
    final name = settings.userName.trim();
    final greeting = name.isEmpty ? greetingForNow() : '${greetingForNow()}, $name';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Row(
          children: [
            const AppLogo(size: 34),
            const SizedBox(width: 10),
            Text(
              'Mentis AI',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Settings',
              onPressed: () => context.push('/settings'),
              icon: Icon(Icons.settings_outlined, color: p.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(greeting, style: theme.textTheme.headlineMedium)
            .animate()
            .fadeIn(duration: 450.ms)
            .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
        const SizedBox(height: 6),
        Text(
          'Your intelligent research and learning workspace.',
          style: theme.textTheme.bodyLarge?.copyWith(color: p.textMuted),
        ).animate().fadeIn(delay: 120.ms, duration: 450.ms),
        const SizedBox(height: 20),
        if (missingKey)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: SoftCard(
              onTap: () => context.push('/settings'),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(color: p.lavenderSoft, shape: BoxShape.circle),
                    child: Icon(Icons.key_rounded, color: p.lavender, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Connect your AI',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Add an API key in Settings to chat, summarise and generate questions.',
                          style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: p.textMuted),
                ],
              ),
            ),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 12) / 2;
            Widget stat(IconData icon, int value, String label, String route) => SizedBox(
                  width: width,
                  child: SoftCard(
                    onTap: () => context.go(route),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, color: p.primaryDeep, size: 22),
                        const SizedBox(height: 10),
                        Text('$value', style: theme.textTheme.headlineMedium),
                        Text(label, style: TextStyle(fontSize: 13, color: p.textMuted)),
                      ],
                    ),
                  ),
                );
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                stat(Icons.picture_as_pdf_outlined, docs.length, 'Documents', '/library'),
                stat(Icons.forum_outlined, convos.length, 'Conversations', '/workspace'),
                stat(Icons.lightbulb_outline, knowledge.length, 'Saved knowledge', '/library'),
                stat(Icons.quiz_outlined, due, 'Questions due', '/learn'),
              ],
            );
          },
        ).animate().fadeIn(delay: 200.ms, duration: 500.ms),
        const SectionLabel('Quick actions'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _Action(
              icon: Icons.upload_file_rounded,
              label: 'Upload PDF',
              onTap: () => importPdf(context, ref),
            ),
            _Action(
              icon: Icons.add_comment_outlined,
              label: 'New chat',
              onTap: () => startChat(context),
            ),
            _Action(
              icon: Icons.edit_note,
              label: 'New note',
              onTap: () => showKnowledgeEditor(context),
            ),
            _Action(
              icon: Icons.play_arrow_rounded,
              label: due > 0 ? 'Practice ($due)' : 'Practice',
              onTap: () => questions.isEmpty ? context.go('/learn') : context.push('/learn/practice'),
            ),
          ],
        ),
        if (docs.isEmpty) ...[
          const SectionLabel('How it works'),
          SoftCard(
            child: Column(
              children: const [
                _FlowStep(n: '1', title: 'Upload a PDF', text: 'Text is extracted on your device.'),
                _FlowStep(n: '2', title: 'Ask and cite', text: 'Questions are answered from the document with page references.'),
                _FlowStep(n: '3', title: 'Save insights', text: 'Keep answers, concepts and notes in your Knowledge Library.'),
                _FlowStep(n: '4', title: 'Practise', text: 'Generate questions and review what you miss.'),
              ],
            ),
          ),
        ],
        if (docs.isNotEmpty) ...[
          _SectionRow(title: 'Documents', onMore: () => context.go('/library')),
          for (final d in docs.take(3))
            Padding(padding: const EdgeInsets.only(bottom: 12), child: DocumentTile(doc: d)),
        ],
        if (convos.isNotEmpty) ...[
          _SectionRow(title: 'Recent conversations', onMore: () => context.go('/workspace')),
          for (final c in convos.take(3))
            Padding(padding: const EdgeInsets.only(bottom: 12), child: ConversationTile(conversation: c)),
        ],
        if (knowledge.isNotEmpty) ...[
          _SectionRow(title: 'Saved knowledge', onMore: () => context.go('/library')),
          for (final k in knowledge.take(2))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: KnowledgeCard(key: ValueKey(k.id), item: k),
            ),
        ],
      ],
    );
  }
}

class _SectionRow extends StatelessWidget {
  const _SectionRow({required this.title, required this.onMore});

  final String title;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: SectionLabel(title)),
        TextButton(onPressed: onMore, child: const Text('See all')),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return ActionChip(
      avatar: Icon(icon, size: 18, color: p.primaryDeep),
      label: Text(label),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      onPressed: onTap,
    );
  }
}

class _FlowStep extends StatelessWidget {
  const _FlowStep({required this.n, required this.title, required this.text});

  final String n;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: p.primarySoft, shape: BoxShape.circle),
            child: Text(n, style: TextStyle(fontWeight: FontWeight.w700, color: p.primaryDeep)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(text, style: TextStyle(fontSize: 13.5, color: p.textMuted, height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
