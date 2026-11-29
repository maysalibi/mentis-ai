import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../data/models/app_settings.dart';
import '../data/models/citation.dart';
import '../data/models/conversation.dart';
import '../data/models/message.dart';
import '../data/models/persona.dart';
import '../data/services/ai_service.dart';
import 'conversations_provider.dart';
import 'personas_provider.dart';
import 'providers.dart';
import 'settings_provider.dart';
import 'workspace_providers.dart';

class ChatState {
  const ChatState({this.isSending = false, this.error, this.missingKey = false});

  final bool isSending;
  final String? error;
  final bool missingKey;
}

class _Grounding {
  const _Grounding(this.prompt, this.sources);

  final String prompt;
  final List<Citation> sources;
}

/// One controller per conversation id. Requests keep running if the user
/// leaves the screen, and the reply is still saved to history.
/// When the conversation is bound to a document, each question first
/// retrieves the most relevant passages (BM25) and the answer must cite them.
class ChatController extends FamilyNotifier<ChatState, String> {
  CancelToken? _cancel;
  static const _uuid = Uuid();

  @override
  ChatState build(String arg) => const ChatState();

  /// Returns true when the message was accepted (so the UI can clear input).
  Future<bool> send({
    required String text,
    required String personaId,
    String? attachmentName,
    String? attachmentText,
    String? documentId,
    String? documentTitle,
  }) async {
    if (state.isSending) return false;
    final trimmed = text.trim();
    if (trimmed.isEmpty && attachmentText == null) return false;

    final settings = ref.read(settingsProvider);
    final key = await ref.read(storageServiceProvider).readApiKey(settings.provider);
    if (key == null || key.trim().isEmpty) {
      state = const ChatState(
        error: 'Add your API key in Settings to start chatting.',
        missingKey: true,
      );
      return false;
    }

    final convos = ref.read(conversationsProvider.notifier);
    final existing = convos.find(arg);
    final content = trimmed.isEmpty ? 'Please take a look at the attached file.' : trimmed;
    final now = DateTime.now();
    final message = ChatMessage(
      id: _uuid.v4(),
      role: MessageRole.user,
      content: content,
      createdAt: now,
      attachmentName: attachmentName,
      attachmentText: attachmentText,
    );
    final convo = existing == null
        ? Conversation(
            id: arg,
            title: _titleFrom(content),
            personaId: personaId,
            createdAt: now,
            updatedAt: now,
            messages: [message],
            documentId: documentId,
            documentTitle: documentTitle,
          )
        : existing.copyWith(messages: [...existing.messages, message], updatedAt: now);
    await convos.upsert(convo);
    await _complete();
    return true;
  }

  /// Re-sends the history when the last message is from the user (after an error).
  Future<void> retry() async {
    if (state.isSending) return;
    final convo = ref.read(conversationsProvider.notifier).find(arg);
    if (convo == null || convo.messages.isEmpty || !convo.messages.last.isUser) return;
    await _complete();
  }

  /// Replaces the last assistant reply with a fresh one.
  Future<void> regenerate() async {
    if (state.isSending) return;
    final convos = ref.read(conversationsProvider.notifier);
    final convo = convos.find(arg);
    if (convo == null || convo.messages.isEmpty || convo.messages.last.isUser) return;
    final trimmed = convo.messages.sublist(0, convo.messages.length - 1);
    await convos.upsert(convo.copyWith(messages: trimmed, updatedAt: DateTime.now()));
    await _complete();
  }

  void stop() => _cancel?.cancel();

  void dismissError() => state = const ChatState();

  Future<void> _complete() async {
    final convos = ref.read(conversationsProvider.notifier);
    final convo = convos.find(arg);
    if (convo == null || convo.messages.isEmpty) return;

    final settings = ref.read(settingsProvider);
    final key = await ref.read(storageServiceProvider).readApiKey(settings.provider);
    if (key == null || key.trim().isEmpty) {
      state = const ChatState(
        error: 'Add your API key in Settings to start chatting.',
        missingKey: true,
      );
      return;
    }

    final persona = ref.read(personasProvider.notifier).byId(convo.personaId);
    state = const ChatState(isSending: true);
    final cancel = CancelToken();
    _cancel = cancel;
    try {
      var system = _systemPrompt(persona, settings);
      var pool = const <Citation>[];
      if (convo.documentId != null) {
        final grounding = await _ground(convo);
        system = '$system\n\n${grounding.prompt}';
        pool = grounding.sources;
      }

      final reply = await ref.read(aiServiceProvider).complete(
            settings: settings,
            apiKey: key.trim(),
            systemPrompt: system,
            history: convo.messages,
            cancelToken: cancel,
          );
      final latest = convos.find(arg);
      if (latest == null) {
        // The conversation was deleted while the reply was loading.
        state = const ChatState();
        return;
      }
      final grounded = convo.documentId != null;
      final assistant = ChatMessage(
        id: _uuid.v4(),
        role: MessageRole.assistant,
        content: reply,
        createdAt: DateTime.now(),
        citations: grounded ? _citedFrom(reply, pool) : const [],
        grounded: grounded,
      );
      await convos.upsert(
        latest.copyWith(messages: [...latest.messages, assistant], updatedAt: DateTime.now()),
      );
      state = const ChatState();
    } on AiException catch (e) {
      state = e.cancelled ? const ChatState() : ChatState(error: e.message);
    } catch (_) {
      state = const ChatState(error: 'Something unexpected happened. Please try again.');
    } finally {
      _cancel = null;
    }
  }

  // ---- Grounding ---------------------------------------------------------

  Future<_Grounding> _ground(Conversation convo) async {
    final userTexts = convo.messages.where((m) => m.isUser).toList();
    final last = userTexts.last.content;
    final previous = userTexts.length > 1 ? userTexts[userTexts.length - 2].content : '';
    // The latest question counts double so follow-ups still find new passages.
    final query = '$last $last $previous';

    final result = await ref.read(retrievalServiceProvider).search(
          documents: ref.read(documentsProvider),
          documentId: convo.documentId!,
          query: query,
          k: 8,
        );
    if (result.hits.isEmpty) {
      throw AiException(
        'No readable document text was found for this chat. The document may have been deleted.',
      );
    }

    final sources = <Citation>[];
    final b = StringBuffer()
      ..writeln('DOCUMENT-GROUNDED MODE')
      ..writeln(
        'The user is asking about their own documents. Numbered excerpts follow. '
        'Ground every factual claim in these excerpts and cite with [S#] right after the claim (for example [S2]). '
        'Never cite a number that is not listed.',
      )
      ..writeln('Answer in Markdown using exactly these sections:')
      ..writeln(
        '## Evidence\nBullet points that quote or closely paraphrase the excerpts, each ending with its [S#] citation. '
        'If the excerpts do not contain the answer, say so here and do not guess.',
      )
      ..writeln(
        '## Interpretation\nYour own reasoning or wider context. Make clear this is interpretation, not something the documents state. '
        'Omit this section if you have nothing to add.',
      );
    if (result.sampled) {
      b.writeln(
        'Note: no excerpt matched the question by keyword, so these are evenly spaced samples from the document, '
        'not targeted matches. Say so if the answer needs more detail.',
      );
    }
    b.writeln();
    for (var i = 0; i < result.hits.length; i++) {
      final h = result.hits[i];
      final label = 'S${i + 1}';
      sources.add(Citation(
        label: label,
        docId: h.chunk.docId,
        docTitle: h.docTitle,
        page: h.chunk.page,
        excerpt: h.chunk.text,
      ));
      b.writeln('[$label] ${h.docTitle} - page ${h.chunk.page}');
      b.writeln(h.chunk.text);
      b.writeln();
    }
    return _Grounding(b.toString(), sources);
  }

  /// Only keeps sources the model actually cited, in S-number order.
  List<Citation> _citedFrom(String reply, List<Citation> pool) {
    final numbers = <int>{};
    for (final bracket in RegExp(r'\[([^\]]*)\]').allMatches(reply)) {
      for (final m in RegExp(r'\bS(\d+)\b').allMatches(bracket.group(1) ?? '')) {
        final n = int.tryParse(m.group(1) ?? '');
        if (n != null) numbers.add(n);
      }
    }
    final cited = <Citation>[];
    for (final c in pool) {
      final n = int.tryParse(c.label.substring(1));
      if (n != null && numbers.contains(n)) cited.add(c);
    }
    return cited;
  }

  String _systemPrompt(Persona persona, AppSettings settings) {
    final b = StringBuffer(persona.systemPrompt.trim());
    final name = settings.userName.trim();
    if (name.isNotEmpty) {
      b.write("\n\nThe user's name is $name. Use it sparingly and naturally.");
    }
    final today = DateTime.now().toIso8601String().substring(0, 10);
    b.write('\n\nFormat replies in Markdown. Today is $today.');
    return b.toString();
  }

  String _titleFrom(String text) {
    final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.length <= 48) return clean;
    return '${clean.substring(0, 48).trim()}...';
  }
}

final chatControllerProvider =
    NotifierProvider.family<ChatController, ChatState, String>(ChatController.new);
