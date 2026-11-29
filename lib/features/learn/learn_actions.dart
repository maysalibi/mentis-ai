import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/progress.dart';
import '../../data/models/document.dart';
import '../../data/models/learning_question.dart';
import '../../data/services/ai_tasks.dart';
import '../../providers/workspace_providers.dart';

/// Generates multiple-choice questions from a document's extracted text and
/// stores them in the learning bank. Returns how many were added.
Future<int> generateQuestionsForDocument(
  BuildContext context,
  WidgetRef ref,
  DocumentRecord doc,
) async {
  final content = await ref.read(workspaceStorageProvider).loadContent(doc.id);
  if (!context.mounted) return 0;
  if (content == null) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('The document text is missing.')));
    return 0;
  }
  final existing = ref
      .read(learningProvider)
      .where((q) => q.docId == doc.id)
      .map((q) => q.question)
      .toList();
  final List<LearningQuestion>? questions = await runWithProgress<List<LearningQuestion>>(
    context,
    'Writing questions from "${doc.title}"...',
    () => ref.read(aiTasksProvider).generateQuestions(
          sourceTitle: doc.title,
          passages: AiTasks.samplePassages(content),
          docId: doc.id,
          count: 8,
          avoid: existing,
        ),
  );
  if (questions == null) return 0;
  await ref.read(learningProvider.notifier).addAll(questions);
  if (context.mounted) {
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
  return questions.length;
}
