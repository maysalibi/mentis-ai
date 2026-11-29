import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/palette.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/layout_widgets.dart';
import '../../core/widgets/screen_header.dart';
import '../../data/models/learning_question.dart';
import '../../providers/workspace_providers.dart';
import 'learn_actions.dart';

/// Adaptive Learning: question bank, spaced-repetition practice and progress.
class LearnScreen extends ConsumerWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    final questions = ref.watch(learningProvider);
    final docs = ref.watch(documentsProvider);

    final due = questions.where((q) => q.isDue).length;
    final mastered = questions.where((q) => q.isMastered).length;
    final attempts = questions.fold<int>(0, (s, q) => s + q.attempts);
    final correct = questions.fold<int>(0, (s, q) => s + q.correct);
    final accuracy = attempts == 0 ? '-' : '${(correct * 100 / attempts).round()}%';

    final bySource = <String, List<LearningQuestion>>{};
    for (final q in questions) {
      bySource.putIfAbsent(q.sourceTitle, () => []).add(q);
    }

    return Column(
      children: [
        const ScreenHeader(
          title: 'Learn',
          subtitle: 'Practice that adapts to what you miss',
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              SoftCard(
                gradient: p.heroGradient,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _Stat(value: '${questions.length}', label: 'Questions'),
                        _Stat(value: '$due', label: 'Due now'),
                        _Stat(value: '$mastered', label: 'Mastered'),
                        _Stat(value: accuracy, label: 'Accuracy'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    GradientButton(
                      label: questions.isEmpty
                          ? 'Generate questions first'
                          : (due > 0 ? 'Practice $due due now' : 'Practice anyway'),
                      icon: Icons.play_arrow_rounded,
                      onPressed: questions.isEmpty ? null : () => context.push('/learn/practice'),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Missed questions return immediately and move to box 1. Correct answers move up a box and come back after 1, 3, 7, 14 and 30 days.',
                      style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SectionLabel('Generate from a document'),
              if (docs.isEmpty)
                SoftCard(
                  child: Text(
                    'Upload a PDF in Research, then generate questions from its content here.',
                    style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted, height: 1.4),
                  ),
                )
              else
                for (final d in docs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SoftCard(
                      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${questions.where((q) => q.docId == d.id).length} questions',
                                  style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonal(
                            onPressed: () => generateQuestionsForDocument(context, ref, d),
                            child: const Text('Generate'),
                          ),
                        ],
                      ),
                    ),
                  ),
              if (bySource.isNotEmpty) ...[
                const SectionLabel('Question bank'),
                for (final entry in bySource.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: p.border),
                      ),
                      child: Theme(
                        data: theme.copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          title: Text(
                            entry.key,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text('${entry.value.length} questions'),
                          children: [
                            for (final q in entry.value)
                              ListTile(
                                dense: true,
                                title: Text(q.question, maxLines: 3, overflow: TextOverflow.ellipsis),
                                subtitle: Text(
                                  'Box ${q.box + 1} of 6  ·  ${q.attempts} attempts${q.page != null ? '  ·  p. ${q.page}' : ''}',
                                ),
                                trailing: IconButton(
                                  tooltip: 'Delete question',
                                  icon: Icon(Icons.delete_outline_rounded, color: p.textMuted),
                                  onPressed: () async {
                                    final ok = await confirmDialog(
                                      context,
                                      title: 'Delete this question?',
                                      message: 'It will be removed from your practice bank.',
                                      confirmLabel: 'Delete',
                                      destructive: true,
                                    );
                                    if (ok) await ref.read(learningProvider.notifier).remove(q.id);
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(value, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 12, color: p.textMuted)),
        ],
      ),
    );
  }
}
