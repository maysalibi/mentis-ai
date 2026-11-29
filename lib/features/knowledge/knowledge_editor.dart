import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/palette.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/gradient_button.dart';
import '../../data/models/knowledge_item.dart';
import '../../providers/workspace_providers.dart';

/// Values used to pre-fill the editor. An existing [id] means "edit".
class KnowledgeDraft {
  const KnowledgeDraft({
    this.id,
    this.type = KnowledgeType.note,
    this.title = '',
    this.content = '',
    this.docId,
    this.docTitle,
    this.page,
    this.tags = const [],
    this.createdAt,
  });

  factory KnowledgeDraft.fromItem(KnowledgeItem i) => KnowledgeDraft(
        id: i.id,
        type: i.type,
        title: i.title,
        content: i.content,
        docId: i.docId,
        docTitle: i.docTitle,
        page: i.page,
        tags: i.tags,
        createdAt: i.createdAt,
      );

  final String? id;
  final KnowledgeType type;
  final String title;
  final String content;
  final String? docId;
  final String? docTitle;
  final int? page;
  final List<String> tags;
  final DateTime? createdAt;
}

/// Opens the create/edit sheet. Returns true when an item was saved.
Future<bool> showKnowledgeEditor(
  BuildContext context, {
  KnowledgeDraft draft = const KnowledgeDraft(),
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Palette.of(context).bg,
    builder: (_) => _EditorSheet(draft: draft),
  );
  if (saved == true) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Saved to Knowledge Library')));
  }
  return saved == true;
}

class _EditorSheet extends ConsumerStatefulWidget {
  const _EditorSheet({required this.draft});

  final KnowledgeDraft draft;

  @override
  ConsumerState<_EditorSheet> createState() => _EditorSheetState();
}

class _EditorSheetState extends ConsumerState<_EditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title =
      TextEditingController(text: widget.draft.title);
  late final TextEditingController _content =
      TextEditingController(text: widget.draft.content);
  late final TextEditingController _tags =
      TextEditingController(text: widget.draft.tags.join(', '));
  late KnowledgeType _type = widget.draft.type;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    _tags.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final d = widget.draft;
    final now = DateTime.now();
    final tags = _tags.text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .take(8)
        .toList();
    final item = KnowledgeItem(
      id: d.id ?? const Uuid().v4(),
      type: _type,
      title: _title.text.trim(),
      content: _content.text.trim(),
      createdAt: d.createdAt ?? now,
      updatedAt: now,
      docId: d.docId,
      docTitle: d.docTitle,
      page: d.page,
      tags: tags,
    );
    try {
      await ref.read(knowledgeProvider.notifier).upsert(item);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Could not save. Please try again.')));
    }
  }

  Future<void> _delete() async {
    final id = widget.draft.id;
    if (id == null) return;
    final ok = await confirmDialog(
      context,
      title: 'Delete this item?',
      message: 'It will be removed from your Knowledge Library.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    await ref.read(knowledgeProvider.notifier).remove(id);
    if (mounted) Navigator.pop(context, false);
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    final editing = widget.draft.id != null;
    final d = widget.draft;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(editing ? 'Edit knowledge' : 'Save to Knowledge',
                  style: theme.textTheme.headlineSmall),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in KnowledgeType.values)
                    ChoiceChip(
                      avatar: Icon(t.icon, size: 16, color: p.primaryDeep),
                      label: Text(t.label),
                      selected: _type == t,
                      onSelected: (_) => setState(() => _type = t),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _title,
                maxLength: 80,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Title', counterText: ''),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Give this a short title' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _content,
                minLines: 5,
                maxLines: 12,
                maxLength: 8000,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Content',
                  alignLabelWithHint: true,
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Write or paste something to save' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _tags,
                decoration: const InputDecoration(
                  labelText: 'Tags (optional)',
                  hintText: 'comma, separated',
                ),
              ),
              if (d.docTitle != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.picture_as_pdf_outlined, size: 16, color: p.textMuted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Source: ${d.docTitle}${d.page != null ? ' - p. ${d.page}' : ''}',
                        style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              GradientButton(
                label: editing ? 'Save changes' : 'Save',
                icon: Icons.check_rounded,
                loading: _saving,
                onPressed: _save,
              ),
              if (editing)
                Center(
                  child: TextButton(
                    onPressed: _saving ? null : _delete,
                    style: TextButton.styleFrom(foregroundColor: p.danger),
                    child: const Text('Delete'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
