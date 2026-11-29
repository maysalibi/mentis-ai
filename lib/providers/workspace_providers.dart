import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/utils/text_utils.dart';
import '../data/models/document.dart';
import '../data/models/knowledge_item.dart';
import '../data/models/learning_question.dart';
import '../data/services/ai_tasks.dart';
import '../data/services/retrieval_service.dart';
import '../data/services/workspace_storage.dart';

/// Overridden in main() with the initialised instance.
final workspaceStorageProvider = Provider<WorkspaceStorage>(
  (ref) => throw UnimplementedError('workspaceStorageProvider must be overridden'),
);

final retrievalServiceProvider = Provider<RetrievalService>(
  (ref) => RetrievalService(ref.watch(workspaceStorageProvider)),
);

final aiTasksProvider = Provider<AiTasks>((ref) => AiTasks(ref));

final documentContentProvider =
    FutureProvider.family<DocumentContent?, String>((ref, id) {
  return ref.read(workspaceStorageProvider).loadContent(id);
});

// ---- Documents -------------------------------------------------------------

class DocumentsNotifier extends Notifier<List<DocumentRecord>> {
  @override
  List<DocumentRecord> build() {
    final list = [...ref.read(workspaceStorageProvider).documents];
    list.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return list;
  }

  DocumentRecord? find(String id) {
    for (final d in state) {
      if (d.id == id) return d;
    }
    return null;
  }

  static String _titleFrom(String fileName) {
    var t = fileName.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '');
    t = t.replaceAll(RegExp(r'[_]+'), ' ').trim();
    return t.isEmpty ? 'Untitled document' : t;
  }

  Future<DocumentRecord> add(String fileName, List<String> pages) async {
    final storage = ref.read(workspaceStorageProvider);
    final id = const Uuid().v4();
    var words = 0;
    for (final p in pages) {
      final t = p.trim();
      if (t.isNotEmpty) words += t.split(RegExp(r'\s+')).length;
    }
    final record = DocumentRecord(
      id: id,
      title: _titleFrom(fileName),
      fileName: fileName,
      pageCount: pages.length,
      wordCount: words,
      addedAt: DateTime.now(),
    );
    await storage.saveContent(id, pages);
    state = [record, ...state];
    await storage.saveDocuments(state);
    return record;
  }

  Future<void> rename(String id, String title) async {
    final d = find(id);
    if (d == null) return;
    state = [for (final x in state) x.id == id ? x.copyWith(title: title.trim()) : x];
    await ref.read(workspaceStorageProvider).saveDocuments(state);
  }

  Future<void> setSummary(String id, String summary, String? note) async {
    state = [
      for (final x in state)
        x.id == id
            ? x.copyWith(summary: summary, summaryAt: DateTime.now(), summaryNote: note)
            : x,
    ];
    await ref.read(workspaceStorageProvider).saveDocuments(state);
  }

  Future<void> remove(String id) async {
    final storage = ref.read(workspaceStorageProvider);
    state = state.where((d) => d.id != id).toList();
    await storage.saveDocuments(state);
    await storage.deleteContent(id);
  }

  Future<void> clear() async {
    final storage = ref.read(workspaceStorageProvider);
    final ids = state.map((d) => d.id).toList();
    state = const [];
    await storage.saveDocuments(state);
    for (final id in ids) {
      await storage.deleteContent(id);
    }
  }
}

final documentsProvider =
    NotifierProvider<DocumentsNotifier, List<DocumentRecord>>(DocumentsNotifier.new);

// ---- Knowledge -------------------------------------------------------------

class KnowledgeNotifier extends Notifier<List<KnowledgeItem>> {
  @override
  List<KnowledgeItem> build() {
    final list = [...ref.read(workspaceStorageProvider).knowledge];
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  Future<void> _persist() =>
      ref.read(workspaceStorageProvider).saveKnowledge(state);

  Future<void> upsert(KnowledgeItem item) async {
    final list = [...state];
    final i = list.indexWhere((x) => x.id == item.id);
    if (i >= 0) {
      list[i] = item;
    } else {
      list.add(item);
    }
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    state = list;
    await _persist();
  }

  Future<void> addAll(List<KnowledgeItem> items) async {
    final list = [...state, ...items];
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    state = list;
    await _persist();
  }

  Future<void> remove(String id) async {
    state = state.where((x) => x.id != id).toList();
    await _persist();
  }

  Future<void> clear() async {
    state = const [];
    await _persist();
  }

  /// Keyword search over title (x3), tags (x2) and content. Empty query
  /// returns everything (newest first).
  List<KnowledgeItem> search(String query, {KnowledgeType? type}) {
    final base = type == null ? state : state.where((i) => i.type == type).toList();
    final q = tokenize(query).toSet();
    if (q.isEmpty) return base;
    final scored = <MapEntry<KnowledgeItem, double>>[];
    for (final item in base) {
      final titleTokens = tokenize(item.title).toSet();
      final tagTokens = tokenize(item.tags.join(' ')).toSet();
      final bodyTokens = tokenize(item.content);
      var s = 0.0;
      for (final t in q) {
        if (titleTokens.contains(t)) s += 3;
        if (tagTokens.contains(t)) s += 2;
        final tf = bodyTokens.where((x) => x == t).length;
        if (tf > 0) s += 1 + (tf > 3 ? 3 : tf) * 0.25;
      }
      if (s > 0) scored.add(MapEntry(item, s));
    }
    scored.sort((a, b) => b.value.compareTo(a.value));
    return scored.map((e) => e.key).toList();
  }
}

final knowledgeProvider =
    NotifierProvider<KnowledgeNotifier, List<KnowledgeItem>>(KnowledgeNotifier.new);

// ---- Learning --------------------------------------------------------------

class LearningNotifier extends Notifier<List<LearningQuestion>> {
  @override
  List<LearningQuestion> build() => [...ref.read(workspaceStorageProvider).questions];

  Future<void> _persist() =>
      ref.read(workspaceStorageProvider).saveQuestions(state);

  Future<void> addAll(List<LearningQuestion> items) async {
    state = [...state, ...items];
    await _persist();
  }

  Future<void> update(LearningQuestion q) async {
    state = [for (final x in state) x.id == q.id ? q : x];
    await _persist();
  }

  Future<void> remove(String id) async {
    state = state.where((q) => q.id != id).toList();
    await _persist();
  }

  Future<void> clear() async {
    state = const [];
    await _persist();
  }
}

final learningProvider =
    NotifierProvider<LearningNotifier, List<LearningQuestion>>(LearningNotifier.new);
