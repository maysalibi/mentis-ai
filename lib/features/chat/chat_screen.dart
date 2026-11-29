import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/palette.dart';
import '../../core/utils/export.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/feedback_widgets.dart';
import '../../core/widgets/layout_widgets.dart';
import '../../core/widgets/persona_avatar.dart';
import '../../data/models/chat_launch.dart';
import '../../data/models/conversation.dart';
import '../../data/models/message.dart';
import '../../data/models/persona.dart';
import '../../providers/chat_controller.dart';
import '../../providers/conversations_provider.dart';
import '../../providers/personas_provider.dart';
import '../../providers/settings_provider.dart';
import '../../data/models/document.dart';
import '../../data/models/knowledge_item.dart';
import '../knowledge/knowledge_editor.dart';
import 'message_bubble.dart';

class _Attachment {
  const _Attachment({required this.name, required this.text});

  final String name;
  final String text;
}

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId, this.launch});

  final String conversationId;
  final ChatLaunch? launch;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  _Attachment? _attachment;

  @override
  void initState() {
    super.initState();
    final initial = widget.launch?.initialText?.trim();
    if (initial != null && initial.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _send(override: initial);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String get _personaId {
    final convo = ref.read(conversationsProvider.notifier).find(widget.conversationId);
    return convo?.personaId ?? widget.launch?.personaId ?? BuiltInPersonas.mentis.id;
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  ChatController get _chat =>
      ref.read(chatControllerProvider(widget.conversationId).notifier);

  Future<void> _send({String? override}) async {
    final text = (override ?? _controller.text).trim();
    final attachment = _attachment;
    if (text.isEmpty && attachment == null) return;
    final ok = await _chat.send(
      text: text,
      personaId: _personaId,
      documentId: widget.launch?.documentId,
      documentTitle: widget.launch?.documentTitle,
      attachmentName: attachment?.name,
      attachmentText: attachment?.text,
    );
    if (!mounted) return;
    if (ok) {
      setState(() => _attachment = null);
      if (override == null) _controller.clear();
      if (_scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    } else if (override != null && _controller.text.isEmpty) {
      // Keep the starter text so the user does not lose it (e.g. missing key).
      _controller.text = override;
    }
  }

  void _saveInsight(ChatMessage m, Conversation? convo) {
    final first = m.citations.isEmpty ? null : m.citations.first;
    final clean = m.content.replaceAll(RegExp(r'[#*_`>]'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
    final title = clean.length <= 60 ? clean : '${clean.substring(0, 60).trim()}...';
    showKnowledgeEditor(
      context,
      draft: KnowledgeDraft(
        type: KnowledgeType.insight,
        title: title,
        content: m.content,
        docId: first?.docId,
        docTitle: first?.docTitle ?? (convo?.documentId == kAllDocuments ? null : convo?.documentTitle),
        page: first?.page,
      ),
    );
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: AppConstants.textExtensions,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null) {
        _toast('Could not read that file.');
        return;
      }
      if (bytes.length > AppConstants.maxAttachmentBytes) {
        _toast('That file is too large (max 2 MB).');
        return;
      }
      var text = utf8.decode(bytes, allowMalformed: true);
      if (text.trim().isEmpty) {
        _toast('That file is empty.');
        return;
      }
      var truncated = false;
      if (text.length > AppConstants.maxAttachmentChars) {
        text = text.substring(0, AppConstants.maxAttachmentChars);
        truncated = true;
      }
      if (!mounted) return;
      setState(() => _attachment = _Attachment(name: file.name, text: text));
      if (truncated) {
        _toast('Long file: only the first ${AppConstants.maxAttachmentChars} characters are attached.');
      }
    } catch (_) {
      if (mounted) _toast('Could not open the file picker.');
    }
  }

  Future<void> _onMenu(String action, Conversation convo, Persona persona) async {
    final convos = ref.read(conversationsProvider.notifier);
    switch (action) {
      case 'share':
        try {
          await shareConversations(
            [convo],
            personaName: (_) => persona.name,
            fileName: convo.title,
          );
        } catch (_) {
          if (mounted) _toast('Could not share this conversation.');
        }
      case 'rename':
        final title = await textInputDialog(
          context,
          title: 'Rename conversation',
          initial: convo.title,
          hint: 'Conversation title',
        );
        if (title != null) await convos.rename(convo.id, title);
      case 'delete':
        final ok = await confirmDialog(
          context,
          title: 'Delete conversation?',
          message: 'This removes the conversation from your device.',
          confirmLabel: 'Delete',
          destructive: true,
        );
        if (ok) {
          await convos.remove(convo.id);
          if (mounted) context.canPop() ? context.pop() : context.go('/');
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    final id = widget.conversationId;

    final convo = ref.watch(conversationsProvider.select((list) {
      for (final c in list) {
        if (c.id == id) return c;
      }
      return null;
    }));
    final chat = ref.watch(chatControllerProvider(id));
    final personas = ref.watch(personasProvider);
    final model = ref.watch(settingsProvider.select((s) => s.model));

    final personaId = convo?.personaId ?? widget.launch?.personaId ?? BuiltInPersonas.mentis.id;
    final persona = personas.firstWhere(
      (x) => x.id == personaId,
      orElse: () => BuiltInPersonas.mentis,
    );
    final messages = convo?.messages ?? const <ChatMessage>[];
    final lastIsUser = messages.isNotEmpty && messages.last.isUser;
    final itemCount = messages.length + (chat.isSending ? 1 : 0);
    final scopeId = convo?.documentId ?? widget.launch?.documentId;
    final String? scopeTitle = scopeId == null
        ? null
        : (scopeId == kAllDocuments
            ? 'All documents'
            : (convo?.documentTitle ?? widget.launch?.documentTitle ?? 'Document'));
    final starters = scopeTitle != null
        ? const [
            'Summarise the main findings.',
            'What methods were used?',
            'What are the limitations?',
          ]
        : persona.starters;

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            PersonaAvatar(persona: persona, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    persona.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    scopeTitle != null ? 'Grounded in: $scopeTitle' : model,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(color: p.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (convo != null)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz_rounded),
              onSelected: (a) => _onMenu(a, convo, persona),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'share', child: Text('Share as Markdown')),
                PopupMenuItem(value: 'rename', child: Text('Rename')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
        ],
      ),
      body: GradientBackground(
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: messages.isEmpty && !chat.isSending
                    ? _Intro(
                        persona: persona,
                        starters: starters,
                        scopeTitle: scopeTitle,
                        onStarter: (t) => _send(override: t),
                      )
                    : ListView.builder(
                        controller: _scroll,
                        reverse: true,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        itemCount: itemCount,
                        itemBuilder: (context, index) {
                          var i = index;
                          if (chat.isSending) {
                            if (i == 0) return const TypingBubble();
                            i -= 1;
                          }
                          final message = messages[messages.length - 1 - i];
                          return MessageBubble(
                            key: ValueKey(message.id),
                            message: message,
                            isLast: i == 0,
                            canRegenerate: !chat.isSending,
                            onRegenerate: _chat.regenerate,
                            onSave: message.isUser ? null : () => _saveInsight(message, convo),
                          );
                        },
                      ),
              ),
              if (chat.error != null)
                ErrorBanner(
                  message: chat.error!,
                  onRetry: (!chat.missingKey && lastIsUser) ? _chat.retry : null,
                  onDismiss: _chat.dismissError,
                  actionLabel: chat.missingKey ? 'Open settings' : null,
                  onAction: chat.missingKey ? () => context.push('/settings') : null,
                ),
              _InputBar(
                controller: _controller,
                hint: 'Message ${persona.name}...',
                attachmentName: _attachment?.name,
                isSending: chat.isSending,
                onAttach: _pickFile,
                onRemoveAttachment: () => setState(() => _attachment = null),
                onSend: _send,
                onStop: _chat.stop,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({
    required this.persona,
    required this.starters,
    required this.onStarter,
    this.scopeTitle,
  });

  final Persona persona;
  final List<String> starters;
  final String? scopeTitle;
  final ValueChanged<String> onStarter;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PersonaAvatar(persona: persona, size: 72),
            const SizedBox(height: 18),
            Text(persona.name, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(
              persona.tagline,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
            ),
            if (scopeTitle != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: p.lavenderSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.picture_as_pdf_outlined, size: 16, color: p.lavender),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Answers cite pages from: $scopeTitle',
                        style: TextStyle(fontSize: 13, color: p.text),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (starters.isNotEmpty) ...[
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in starters)
                    ActionChip(label: Text(s), onPressed: () => onStarter(s)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.hint,
    required this.attachmentName,
    required this.isSending,
    required this.onAttach,
    required this.onRemoveAttachment,
    required this.onSend,
    required this.onStop,
  });

  final TextEditingController controller;
  final String hint;
  final String? attachmentName;
  final bool isSending;
  final VoidCallback onAttach;
  final VoidCallback onRemoveAttachment;
  final VoidCallback onSend;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (attachmentName != null)
            Padding(
              padding: const EdgeInsets.only(left: 6, bottom: 6),
              child: InputChip(
                avatar: Icon(Icons.description_outlined, size: 18, color: p.primaryDeep),
                label: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Text(attachmentName!, overflow: TextOverflow.ellipsis),
                ),
                onDeleted: onRemoveAttachment,
              ),
            ),
          Container(
            padding: const EdgeInsets.fromLTRB(4, 4, 6, 4),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: p.border),
              boxShadow: [BoxShadow(color: p.shadow, blurRadius: 20, offset: const Offset(0, 8))],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Attach a text file',
                  onPressed: isSending ? null : onAttach,
                  icon: Icon(Icons.attach_file_rounded, color: p.textMuted),
                ),
                Expanded(
                  child: TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 6,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: hint,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (context, value, _) {
                    final canSend = value.text.trim().isNotEmpty || attachmentName != null;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: isSending
                            ? IconButton.filled(
                                key: const ValueKey('stop'),
                                tooltip: 'Stop',
                                style: IconButton.styleFrom(
                                  backgroundColor: p.lavender,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: onStop,
                                icon: const Icon(Icons.stop_rounded),
                              )
                            : IconButton.filled(
                                key: const ValueKey('send'),
                                tooltip: 'Send',
                                style: IconButton.styleFrom(
                                  backgroundColor: p.bubbleB,
                                  foregroundColor: p.onPrimary,
                                  disabledBackgroundColor: p.border,
                                ),
                                onPressed: canSend ? onSend : null,
                                icon: const Icon(Icons.arrow_upward_rounded),
                              ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
