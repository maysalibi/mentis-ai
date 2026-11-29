import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/document.dart';
import '../models/knowledge_item.dart';
import '../models/learning_question.dart';

/// Local-first persistence for documents, knowledge and learning data.
/// JSON files live in the app's private documents directory. This class is
/// the seam where a remote (FastAPI/PostgreSQL) implementation can replace it.
class WorkspaceStorage {
  late final Directory _dir;
  final Map<String, DocumentContent> _contentCache = {};

  List<DocumentRecord> documents = [];
  List<KnowledgeItem> knowledge = [];
  List<LearningQuestion> questions = [];

  Future<void> init() async {
    final base = await getApplicationDocumentsDirectory();
    _dir = Directory('${base.path}/workspace');
    await _dir.create(recursive: true);
    documents = await _readList('documents.json', DocumentRecord.fromJson);
    knowledge = await _readList('knowledge.json', KnowledgeItem.fromJson);
    questions = await _readList('learning.json', LearningQuestion.fromJson);
  }

  Future<List<T>> _readList<T>(
    String name,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final file = File('${_dir.path}/$name');
    if (!await file.exists()) return <T>[];
    try {
      final raw = jsonDecode(await file.readAsString());
      if (raw is List) {
        final out = <T>[];
        for (final item in raw) {
          if (item is Map) {
            try {
              out.add(fromJson(Map<String, dynamic>.from(item)));
            } catch (_) {
              // Skip one corrupted record instead of losing the whole list.
            }
          }
        }
        return out;
      }
    } catch (_) {}
    return <T>[];
  }

  Future<void> _writeJson(String name, Object data) async {
    final file = File('${_dir.path}/$name');
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(jsonEncode(data), flush: true);
    await tmp.rename(file.path);
  }

  Future<void> saveDocuments(List<DocumentRecord> list) {
    documents = list;
    return _writeJson('documents.json', list.map((d) => d.toJson()).toList());
  }

  Future<void> saveKnowledge(List<KnowledgeItem> list) {
    knowledge = list;
    return _writeJson('knowledge.json', list.map((k) => k.toJson()).toList());
  }

  Future<void> saveQuestions(List<LearningQuestion> list) {
    questions = list;
    return _writeJson('learning.json', list.map((q) => q.toJson()).toList());
  }

  Future<void> saveContent(String id, List<String> pages) async {
    await _writeJson('doc_$id.json', {'pages': pages});
    _contentCache[id] = DocumentContent(id, pages);
  }

  Future<DocumentContent?> loadContent(String id) async {
    final cached = _contentCache[id];
    if (cached != null) return cached;
    final file = File('${_dir.path}/doc_$id.json');
    if (!await file.exists()) return null;
    try {
      final raw = jsonDecode(await file.readAsString());
      if (raw is Map && raw['pages'] is List) {
        final pages = [for (final p in raw['pages'] as List) p.toString()];
        final content = DocumentContent(id, pages);
        _contentCache[id] = content;
        return content;
      }
    } catch (_) {}
    return null;
  }

  Future<void> deleteContent(String id) async {
    _contentCache.remove(id);
    final file = File('${_dir.path}/doc_$id.json');
    if (await file.exists()) await file.delete();
  }
}
