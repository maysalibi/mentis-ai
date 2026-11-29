import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/text_utils.dart';
import '../../providers/providers.dart';
import '../../providers/settings_provider.dart';
import '../models/document.dart';
import '../models/knowledge_item.dart';
import '../models/learning_question.dart';
import '../models/message.dart';
import 'ai_service.dart';

class SummaryResult {
  const SummaryResult(this.text, this.note);

  final String text;
  final String? note;
}

/// One-shot AI jobs (summaries, questions, concepts, explanations) built on
/// the same provider/key configuration as the chat.
class AiTasks {
  AiTasks(this._ref);

  final Ref _ref;

  static const int _maxSummaryChars = 60000;
  static const int _segmentChars = 12000;

  static const String _summarySystem =
      'You are a careful research assistant who summarises scientific documents faithfully. '
      'Use ONLY the provided text. Write in Markdown with exactly these sections: '
      '## Overview, ## Objective, ## Methods, ## Key findings, ## Limitations, ## Conclusion. '
      'If the text does not state something for a section, write "Not stated in the document." '
      'Add page references like (p. 4) after claims taken from specific pages, using the [Page n] markers. '
      'Never invent numbers, results or citations.';

  static const String _partialSystem =
      'You take faithful notes on one part of a longer scientific document. Use ONLY the provided text. '
      'Write concise bullet points covering objectives, methods, data, findings and limitations that appear in this part. '
      'Keep page references like (p. 4) using the [Page n] markers. Never invent content.';

  static const String _questionSystem =
      'You write high-quality multiple-choice study questions strictly from the supplied passages. '
      'Return ONLY a JSON array and no other text. Each element must be an object: '
      '{"question": string, "options": [exactly 4 strings], "answerIndex": integer 0-3, '
      '"explanation": string (1-2 sentences grounded in the passage), "page": integer or null}. '
      'Distractors must be plausible but clearly wrong according to the passages. '
      'Mix recall and understanding questions. Never ask about anything not in the passages. '
      'Use the [Page n] markers to fill in "page".';

  static const String _conceptSystem =
      'You extract key technical concepts from scientific text. Return ONLY a JSON array and no other text. '
      'Each element: {"term": string, "definition": string (1-2 sentences using only the passages), "page": integer or null}. '
      'Pick the most important, distinct concepts. Use the [Page n] markers to fill in "page".';

  Future<String> _run({
    required String system,
    required String user,
    int minTokens = 3072,
  }) async {
    final settings = _ref.read(settingsProvider);
    final key =
        await _ref.read(storageServiceProvider).readApiKey(settings.provider);
    if (key == null || key.trim().isEmpty) {
      throw AiException(
        'Add your ${settings.provider.label} API key in Settings first.',
      );
    }
    final tuned = settings.copyWith(
      maxTokens: settings.maxTokens < minTokens ? minTokens : settings.maxTokens,
    );
    return _ref.read(aiServiceProvider).complete(
      settings: tuned,
      apiKey: key.trim(),
      systemPrompt: system,
      history: [
        ChatMessage(
          id: 'task',
          role: MessageRole.user,
          content: user,
          createdAt: DateTime.now(),
        ),
      ],
    );
  }

  // ---- Summaries ---------------------------------------------------------

  Future<SummaryResult> summarize(
    DocumentRecord doc,
    DocumentContent content,
  ) async {
    final blocks = <String>[];
    var total = 0;
    var lastPage = 0;
    for (var i = 0; i < content.pages.length; i++) {
      var text = content.pages[i].trim();
      if (text.isEmpty) continue;
      if (text.length > _segmentChars) text = text.substring(0, _segmentChars);
      final block = '[Page ${i + 1}]\n$text';
      if (total + block.length > _maxSummaryChars) break;
      blocks.add(block);
      total += block.length;
      lastPage = i + 1;
    }
    if (blocks.isEmpty) {
      throw AiException('This document has no readable text to summarise.');
    }
    final note = lastPage < content.pages.length
        ? 'Summary covers pages 1-$lastPage of ${content.pages.length} (length limit).'
        : null;

    final groups = <String>[];
    var current = StringBuffer();
    for (final b in blocks) {
      if (current.length + b.length > _segmentChars && current.isNotEmpty) {
        groups.add(current.toString());
        current = StringBuffer();
      }
      current.writeln(b);
      current.writeln();
    }
    if (current.isNotEmpty) groups.add(current.toString());

    if (groups.length == 1) {
      final text = await _run(
        system: _summarySystem,
        user: 'Document title: ${doc.title}\n\n${groups.first}',
      );
      return SummaryResult(text, note);
    }

    final partials = <String>[];
    for (var i = 0; i < groups.length; i++) {
      partials.add(await _run(
        system: _partialSystem,
        user:
            'Document title: ${doc.title}\nPart ${i + 1} of ${groups.length}\n\n${groups[i]}',
        minTokens: 2048,
      ));
    }
    final merged = await _run(
      system: _summarySystem,
      user:
          'Document title: ${doc.title}\n\nBelow are faithful notes from consecutive parts of the document. '
          'Combine them into one summary.\n\n${partials.join('\n\n---\n\n')}',
    );
    return SummaryResult(merged, note);
  }

  // ---- Questions ---------------------------------------------------------

  /// Evenly spaced passages from a document, labelled with page numbers.
  static String samplePassages(DocumentContent content, {int maxChars = 9000}) {
    final chunks = content.chunks;
    if (chunks.isEmpty) return '';
    final avg = chunks.fold<int>(0, (s, c) => s + c.text.length) / chunks.length;
    var n = (maxChars / (avg <= 0 ? 900 : avg)).floor();
    if (n < 4) n = 4;
    if (n > 14) n = 14;
    if (n > chunks.length) n = chunks.length;
    final picked = <int>{};
    for (var i = 0; i < n; i++) {
      picked.add((i * chunks.length / n).floor());
    }
    final ordered = picked.toList()..sort();
    final b = StringBuffer();
    for (final idx in ordered) {
      final c = chunks[idx];
      b.writeln('[Page ${c.page}]');
      b.writeln(c.text);
      b.writeln();
    }
    return b.toString();
  }

  Future<List<LearningQuestion>> generateQuestions({
    required String sourceTitle,
    required String passages,
    String? docId,
    int? defaultPage,
    int count = 8,
    List<String> avoid = const [],
  }) async {
    final avoidText = avoid.isEmpty
        ? ''
        : '\n\nDo not repeat these existing questions:\n${avoid.take(20).map((q) => '- $q').join('\n')}';
    final raw = await _run(
      system: _questionSystem,
      user:
          'Source: $sourceTitle\nWrite exactly $count questions.$avoidText\n\nPassages:\n$passages',
      minTokens: 4096,
    );
    dynamic data;
    try {
      data = extractJson(raw);
    } catch (_) {
      throw AiException('The model did not return readable questions. Please try again.');
    }
    if (data is! List) {
      throw AiException('The model did not return readable questions. Please try again.');
    }
    final rng = Random();
    final out = <LearningQuestion>[];
    for (final item in data) {
      if (item is! Map) continue;
      final q = (item['question'] ?? '').toString().trim();
      final opts = item['options'];
      final ai = item['answerIndex'];
      if (q.isEmpty || opts is! List || opts.length < 3 || ai is! num) continue;
      final options = opts.map((o) => o.toString().trim()).toList();
      final idx = ai.toInt();
      if (idx < 0 || idx >= options.length || options.any((o) => o.isEmpty)) {
        continue;
      }
      final correctText = options[idx];
      options.shuffle(rng);
      final newIdx = options.indexOf(correctText);
      final rawPage = item['page'];
      int? page = rawPage is num ? rawPage.toInt() : defaultPage;
      if (page != null && page < 1) page = defaultPage;
      out.add(LearningQuestion(
        id: const Uuid().v4(),
        sourceTitle: sourceTitle,
        docId: docId,
        question: q,
        options: options,
        answerIndex: newIdx,
        explanation: (item['explanation'] ?? '').toString().trim(),
        page: page,
        createdAt: DateTime.now(),
      ));
    }
    if (out.isEmpty) {
      throw AiException('The model did not return usable questions. Please try again.');
    }
    return out;
  }

  // ---- Concepts ----------------------------------------------------------

  Future<List<KnowledgeItem>> extractConcepts({
    required DocumentRecord doc,
    required DocumentContent content,
    int count = 8,
  }) async {
    final passages = samplePassages(content, maxChars: 10000);
    if (passages.isEmpty) {
      throw AiException('This document has no readable text.');
    }
    final raw = await _run(
      system: _conceptSystem,
      user:
          'Document: ${doc.title}\nExtract up to $count key concepts.\n\nPassages:\n$passages',
      minTokens: 3072,
    );
    dynamic data;
    try {
      data = extractJson(raw);
    } catch (_) {
      throw AiException('The model did not return readable concepts. Please try again.');
    }
    if (data is! List) {
      throw AiException('The model did not return readable concepts. Please try again.');
    }
    final now = DateTime.now();
    final out = <KnowledgeItem>[];
    for (final item in data) {
      if (item is! Map) continue;
      final term = (item['term'] ?? '').toString().trim();
      final def = (item['definition'] ?? '').toString().trim();
      if (term.isEmpty || def.isEmpty) continue;
      final rawPage = item['page'];
      final page = rawPage is num && rawPage >= 1 ? rawPage.toInt() : null;
      out.add(KnowledgeItem(
        id: const Uuid().v4(),
        type: KnowledgeType.concept,
        title: term,
        content: def,
        createdAt: now,
        updatedAt: now,
        docId: doc.id,
        docTitle: doc.title,
        page: page,
        tags: const ['concept'],
      ));
    }
    if (out.isEmpty) {
      throw AiException('The model did not return usable concepts. Please try again.');
    }
    return out;
  }

  // ---- Personalised explanation -----------------------------------------

  Future<String> explainQuestion({
    required LearningQuestion question,
    int? chosenIndex,
    String? sourceText,
  }) {
    final b = StringBuffer()
      ..writeln('Question: ${question.question}')
      ..writeln('Options:');
    for (var i = 0; i < question.options.length; i++) {
      b.writeln('${String.fromCharCode(65 + i)}. ${question.options[i]}');
    }
    b.writeln('Correct answer: ${String.fromCharCode(65 + question.answerIndex)}');
    if (chosenIndex != null) {
      b.writeln('The learner chose: ${String.fromCharCode(65 + chosenIndex)}');
    }
    b.writeln(
      'Learner history on this question: ${question.attempts} attempts, ${question.correct} correct.',
    );
    if (question.explanation.isNotEmpty) {
      b.writeln('Existing explanation: ${question.explanation}');
    }
    if (sourceText != null && sourceText.trim().isNotEmpty) {
      b.writeln('\nSource passages from the learner\'s document:\n$sourceText');
    }
    return _run(
      system:
          'You are an adaptive tutor. Explain the answer in a different way from the existing explanation: '
          'start from why the learner\'s choice seems plausible (if they chose wrongly), then give the correct reasoning with a short everyday analogy. '
          'Stay faithful to the source passages when provided and say so if they do not cover it. Keep it under 170 words, in plain Markdown.',
      user: b.toString(),
      minTokens: 1536,
    );
  }
}
