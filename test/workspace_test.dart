import 'package:flutter_test/flutter_test.dart';
import 'package:mentis_ai/core/utils/text_utils.dart';
import 'package:mentis_ai/data/models/document.dart';
import 'package:mentis_ai/data/models/knowledge_item.dart';
import 'package:mentis_ai/data/models/learning_question.dart';
import 'package:mentis_ai/data/services/chunker.dart';
import 'package:mentis_ai/data/services/retrieval_service.dart';

DocSource _source(String id, String title, List<String> pages) {
  final record = DocumentRecord(
    id: id,
    title: title,
    fileName: '$title.pdf',
    pageCount: pages.length,
    wordCount: 0,
    addedAt: DateTime(2026),
  );
  return DocSource(record, DocumentContent(id, pages));
}

void main() {
  group('text utils', () {
    test('tokenize drops stop words and stems', () {
      final t = tokenize('The proteins are folding quickly');
      expect(t, contains('protein'));
      expect(t, contains('fold'));
      expect(t, isNot(contains('the')));
    });

    test('cleanPageText joins hyphenated line breaks', () {
      expect(cleanPageText('inter-\nnational  test'), 'international test');
    });

    test('extractJson handles fenced and prefixed output', () {
      final data = extractJson('Here you go:\n```json\n[{"a": 1}]\n```');
      expect(data, isA<List>());
      expect((data as List).first['a'], 1);
      expect(() => extractJson('no json here'), throwsFormatException);
    });
  });

  group('chunking and retrieval', () {
    test('chunks never cross pages', () {
      final long = List.generate(300, (i) => 'word$i').join(' ');
      final chunks = chunkPages('d', ['short page', long]);
      expect(chunks.first.page, 1);
      expect(chunks.skip(1).every((c) => c.page == 2), isTrue);
      expect(chunks.length, greaterThan(2));
    });

    test('BM25 ranks the page that mentions the query terms first', () {
      final src = _source('d1', 'Paper', [
        'Introduction to the study of weather patterns and climate.',
        'The enzyme catalyses glucose oxidation with high specificity.',
        'Results show that enzyme kinetics follow Michaelis Menten behaviour.',
      ]);
      final result = RetrievalService.rank([src], 'enzyme kinetics', k: 2);
      expect(result.sampled, isFalse);
      expect(result.hits.first.chunk.page, 3);
    });

    test('falls back to sampling when nothing matches', () {
      final src = _source('d1', 'Paper', ['alpha beta gamma', 'delta epsilon zeta']);
      final result = RetrievalService.rank([src], 'quantum', k: 2);
      expect(result.sampled, isTrue);
      expect(result.hits, isNotEmpty);
    });
  });

  group('learning', () {
    LearningQuestion base() => LearningQuestion(
          id: 'q',
          sourceTitle: 'Paper',
          question: 'Q?',
          options: const ['a', 'b', 'c', 'd'],
          answerIndex: 1,
          explanation: '',
          createdAt: DateTime(2026),
        );

    test('correct answers move up a box, wrong answers reset', () {
      final now = DateTime(2026, 1, 1);
      final up = base().answered(true, now).answered(true, now);
      expect(up.box, 2);
      expect(up.attempts, 2);
      expect(up.nextReview, now.add(const Duration(days: 3)));
      final down = up.answered(false, now);
      expect(down.box, 0);
      expect(down.correct, 2);
    });

    test('new questions are due', () {
      expect(base().isDue, isTrue);
    });

    test('json round trip', () {
      final q = base().answered(true, DateTime(2026, 1, 1));
      final back = LearningQuestion.fromJson(q.toJson());
      expect(back.box, 1);
      expect(back.options.length, 4);
    });
  });

  test('knowledge item round trip and markdown export', () {
    final now = DateTime(2026, 5, 4);
    final item = KnowledgeItem(
      id: 'k',
      type: KnowledgeType.concept,
      title: 'Entropy',
      content: 'A measure of disorder.',
      createdAt: now,
      updatedAt: now,
      docTitle: 'Thermo',
      page: 7,
      tags: const ['physics'],
    );
    final back = KnowledgeItem.fromJson(item.toJson());
    expect(back.type, KnowledgeType.concept);
    expect(back.sourceLabel, 'Thermo - p. 7');
    expect(knowledgeToMarkdown([back]), contains('## Entropy'));
  });
}
