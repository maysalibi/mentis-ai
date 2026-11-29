import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/palette.dart';
import '../../core/widgets/feedback_widgets.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/layout_widgets.dart';
import '../../data/models/learning_question.dart';
import '../../data/services/ai_service.dart';
import '../../providers/workspace_providers.dart';
import '../chat/message_bubble.dart';

/// One practice session: due questions first (lowest box first), up to 10.
/// Missed questions are asked once more at the end of the session.
class PracticeScreen extends ConsumerStatefulWidget {
  const PracticeScreen({super.key});

  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen> {
  static const int _sessionSize = 10;

  List<LearningQuestion> _queue = [];
  final Set<String> _requeued = {};
  final List<LearningQuestion> _missed = [];
  int _index = 0;
  int? _selected;
  bool _revealed = false;
  int _answered = 0;
  int _correct = 0;
  bool _finished = false;
  bool _explaining = false;
  String? _explanation;
  String? _explainError;

  @override
  void initState() {
    super.initState();
    _queue = _buildQueue(forceAll: false);
  }

  List<LearningQuestion> _buildQueue({required bool forceAll}) {
    final all = ref.read(learningProvider);
    final pool = all.where((q) => forceAll || q.isDue).toList();
    if (forceAll) {
      pool.shuffle(Random());
    } else {
      pool.sort((a, b) {
        final byBox = a.box.compareTo(b.box);
        if (byBox != 0) return byBox;
        final an = a.nextReview ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bn = b.nextReview ?? DateTime.fromMillisecondsSinceEpoch(0);
        return an.compareTo(bn);
      });
    }
    return pool.take(_sessionSize).toList();
  }

  void _restart({required bool forceAll}) {
    setState(() {
      _queue = _buildQueue(forceAll: forceAll);
      _requeued.clear();
      _missed.clear();
      _index = 0;
      _selected = null;
      _revealed = false;
      _answered = 0;
      _correct = 0;
      _finished = false;
      _explanation = null;
      _explainError = null;
    });
  }

  Future<void> _choose(int i) async {
    if (_revealed) return;
    final q = _queue[_index];
    final right = i == q.answerIndex;
    setState(() {
      _selected = i;
      _revealed = true;
      _answered += 1;
      if (right) _correct += 1;
      if (!right) {
        _missed.add(q);
        if (!_requeued.contains(q.id)) {
          _requeued.add(q.id);
          _queue = [..._queue, q];
        }
      }
    });
    await ref.read(learningProvider.notifier).update(q.answered(right, DateTime.now()));
  }

  void _next() {
    if (_index + 1 >= _queue.length) {
      setState(() => _finished = true);
      return;
    }
    setState(() {
      _index += 1;
      _selected = null;
      _revealed = false;
      _explanation = null;
      _explainError = null;
    });
  }

  Future<void> _explain(LearningQuestion q) async {
    setState(() {
      _explaining = true;
      _explanation = null;
      _explainError = null;
    });
    try {
      String? source;
      final docId = q.docId;
      if (docId != null) {
        final result = await ref.read(retrievalServiceProvider).search(
              documents: ref.read(documentsProvider),
              documentId: docId,
              query: q.question,
              k: 3,
            );
        if (!result.sampled && result.hits.isNotEmpty) {
          source = result.hits
              .map((h) => '[Page ${h.chunk.page}] ${h.chunk.text}')
              .join('\n\n');
        }
      }
      final text = await ref.read(aiTasksProvider).explainQuestion(
            question: _latest(q),
            chosenIndex: _selected,
            sourceText: source,
          );
      if (!mounted) return;
      setState(() => _explanation = text);
    } on AiException catch (e) {
      if (mounted) setState(() => _explainError = e.message);
    } catch (_) {
      if (mounted) setState(() => _explainError = 'Could not generate an explanation.');
    } finally {
      if (mounted) setState(() => _explaining = false);
    }
  }

  LearningQuestion _latest(LearningQuestion q) {
    for (final x in ref.read(learningProvider)) {
      if (x.id == q.id) return x;
    }
    return q;
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('Practice'),
        actions: [
          if (_queue.isNotEmpty && !_finished)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '${_index + 1} / ${_queue.length}',
                  style: TextStyle(color: p.textMuted, fontWeight: FontWeight.w600),
                ),
              ),
            ),
        ],
      ),
      body: GradientBackground(
        child: SafeArea(
          top: false,
          child: _queue.isEmpty ? _empty(context) : (_finished ? _summary(context) : _question(context)),
        ),
      ),
    );
  }

  Widget _empty(BuildContext context) {
    final total = ref.watch(learningProvider).length;
    if (total == 0) {
      return EmptyState(
        icon: Icons.quiz_outlined,
        title: 'No questions yet',
        message: 'Generate questions from a document or a saved note first.',
        actionLabel: 'Back to Learn',
        onAction: () => context.pop(),
      );
    }
    return EmptyState(
      icon: Icons.task_alt_rounded,
      title: 'All caught up',
      message: 'Nothing is due right now. You can still practise a random set.',
      actionLabel: 'Practice anyway',
      onAction: () => _restart(forceAll: true),
    );
  }

  Widget _question(BuildContext context) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    final q = _queue[_index];
    final isRetry = _requeued.contains(q.id) && _index >= _queue.length - _requeued.length;
    final correct = _selected == q.answerIndex;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: _queue.isEmpty ? 0 : (_index + (_revealed ? 1 : 0)) / _queue.length,
            minHeight: 6,
            backgroundColor: p.border,
            color: p.primaryDeep,
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Flexible(
              child: Text(
                q.sourceTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: p.textMuted),
              ),
            ),
            const SizedBox(width: 8),
            _MasteryDots(box: q.box),
            if (isRetry) ...[
              const SizedBox(width: 8),
              Text('Second try', style: TextStyle(fontSize: 12, color: p.lavender, fontWeight: FontWeight.w700)),
            ],
          ],
        ),
        const SizedBox(height: 12),
        SoftCard(
          child: Text(q.question, style: theme.textTheme.titleMedium?.copyWith(height: 1.4, fontWeight: FontWeight.w600)),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < q.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _OptionTile(
              letter: String.fromCharCode(65 + i),
              text: q.options[i],
              state: !_revealed
                  ? _OptionState.idle
                  : (i == q.answerIndex
                      ? _OptionState.correct
                      : (i == _selected ? _OptionState.wrong : _OptionState.dim)),
              onTap: () => _choose(i),
            ),
          ),
        if (_revealed) ...[
          const SizedBox(height: 4),
          SoftCard(
            gradient: LinearGradient(colors: [p.lavenderSoft, p.primarySoft]),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      correct ? Icons.check_circle_outline_rounded : Icons.cancel_outlined,
                      color: correct ? p.success : p.danger,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      correct ? 'Correct' : 'Not quite',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                if (q.explanation.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(q.explanation, style: TextStyle(height: 1.45, color: p.text)),
                ],
                if (q.page != null || q.docId != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.menu_book_outlined, size: 15, color: p.textMuted),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Source: ${q.sourceTitle}${q.page != null ? ' - p. ${q.page}' : ''}',
                          style: TextStyle(fontSize: 12.5, color: p.textMuted),
                        ),
                      ),
                      if (q.docId != null &&
                          ref.watch(documentsProvider).any((d) => d.id == q.docId))
                        TextButton(
                          onPressed: () => context.push('/document/${q.docId}'),
                          child: const Text('Open'),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_explaining)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Center(child: TypingIndicator()),
            )
          else if (_explanation != null)
            SoftCard(
              child: MarkdownBody(
                data: _explanation!,
                selectable: true,
                styleSheet: buildMarkdownStyle(p),
              ),
            )
          else ...[
            if (_explainError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_explainError!, style: TextStyle(color: p.danger, fontSize: 13.5)),
              ),
            OutlinedButton.icon(
              onPressed: () => _explain(q),
              icon: const Icon(Icons.psychology_outlined, size: 18),
              label: Text(correct ? 'Explain it another way' : 'Explain it to me differently'),
            ),
          ],
          const SizedBox(height: 14),
          GradientButton(
            label: _index + 1 >= _queue.length ? 'Finish' : 'Next question',
            icon: Icons.arrow_forward_rounded,
            onPressed: _next,
          ),
        ],
      ],
    );
  }

  Widget _summary(BuildContext context) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    final pct = _answered == 0 ? 0 : (_correct * 100 / _answered).round();
    final missedUnique = {for (final q in _missed) q.id: q}.values.toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      children: [
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(shape: BoxShape.circle, gradient: p.heroGradient),
            child: Center(child: Text('$pct%', style: theme.textTheme.headlineMedium)),
          ),
        ),
        const SizedBox(height: 16),
        Center(child: Text('Session complete', style: theme.textTheme.headlineSmall)),
        const SizedBox(height: 4),
        Center(
          child: Text(
            '$_correct of $_answered answers correct',
            style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
          ),
        ),
        if (missedUnique.isNotEmpty) ...[
          const SectionLabel('To review'),
          for (final q in missedUnique)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(q.question, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.4)),
                    const SizedBox(height: 6),
                    Text(
                      'Answer: ${q.options[q.answerIndex]}',
                      style: TextStyle(color: p.success, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
        ],
        const SizedBox(height: 18),
        GradientButton(
          label: 'Practice again',
          icon: Icons.replay_rounded,
          onPressed: () => _restart(forceAll: false),
        ),
        const SizedBox(height: 8),
        Center(child: TextButton(onPressed: () => context.pop(), child: const Text('Done'))),
      ],
    );
  }
}

enum _OptionState { idle, correct, wrong, dim }

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.letter,
    required this.text,
    required this.state,
    required this.onTap,
  });

  final String letter;
  final String text;
  final _OptionState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    Color border = p.border;
    Color fill = p.surface;
    switch (state) {
      case _OptionState.correct:
        border = p.success;
        fill = p.success.withValues(alpha: 0.14);
      case _OptionState.wrong:
        border = p.danger;
        fill = p.danger.withValues(alpha: 0.12);
      case _OptionState.dim:
        fill = p.surface.withValues(alpha: 0.6);
      case _OptionState.idle:
        break;
    }
    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: state == _OptionState.idle ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border, width: state == _OptionState.idle ? 1 : 1.6),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: p.primarySoft, shape: BoxShape.circle),
                child: Text(letter, style: TextStyle(fontWeight: FontWeight.w700, color: p.text, fontSize: 13)),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: TextStyle(height: 1.4, color: p.text))),
            ],
          ),
        ),
      ),
    );
  }
}

class _MasteryDots extends StatelessWidget {
  const _MasteryDots({required this.box});

  final int box;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          Container(
            width: 7,
            height: 7,
            margin: const EdgeInsets.only(left: 3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < box ? p.primaryDeep : p.border,
            ),
          ),
      ],
    );
  }
}
