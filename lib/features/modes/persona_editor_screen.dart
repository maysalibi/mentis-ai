import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/palette.dart';
import '../../core/utils/persona_icons.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/layout_widgets.dart';
import '../../core/widgets/persona_avatar.dart';
import '../../data/models/persona.dart';
import '../../providers/personas_provider.dart';

class PersonaEditorScreen extends ConsumerStatefulWidget {
  const PersonaEditorScreen({super.key, this.personaId});

  final String? personaId;

  @override
  ConsumerState<PersonaEditorScreen> createState() => _PersonaEditorScreenState();
}

class _PersonaEditorScreenState extends ConsumerState<PersonaEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _tagline;
  late final TextEditingController _prompt;
  late final TextEditingController _starters;
  Persona? _existing;
  String _icon = 'auto_awesome';
  int _accent = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final id = widget.personaId;
    if (id != null) {
      final found = ref.read(personasProvider.notifier).byIdOrNull(id);
      if (found != null && found.isCustom) _existing = found;
    }
    final e = _existing;
    _name = TextEditingController(text: e?.name ?? '');
    _tagline = TextEditingController(text: e?.tagline == 'Custom mode' ? '' : (e?.tagline ?? ''));
    _prompt = TextEditingController(text: e?.systemPrompt ?? '');
    _starters = TextEditingController(text: e?.starters.join('\n') ?? '');
    _icon = e?.iconKey ?? 'auto_awesome';
    _accent = e?.accent ?? 0;
  }

  @override
  void dispose() {
    _name.dispose();
    _tagline.dispose();
    _prompt.dispose();
    _starters.dispose();
    super.dispose();
  }

  Persona _preview() => Persona(
        id: 'preview',
        name: _name.text,
        tagline: _tagline.text,
        systemPrompt: '',
        iconKey: _icon,
        accent: _accent,
        isCustom: true,
      );

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final starters = _starters.text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .take(4)
        .toList();
    final tagline = _tagline.text.trim();
    final persona = Persona(
      id: _existing?.id ?? 'custom_${const Uuid().v4()}',
      name: _name.text.trim(),
      tagline: tagline.isEmpty ? 'Custom mode' : tagline,
      systemPrompt: _prompt.text.trim(),
      iconKey: _icon,
      accent: _accent,
      starters: starters,
      isCustom: true,
    );
    try {
      await ref.read(personasProvider.notifier).upsert(persona);
      if (mounted) context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Could not save this mode. Please try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    final editing = _existing != null;

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(title: Text(editing ? 'Edit mode' : 'New mode')),
      body: GradientBackground(
        child: SafeArea(
          top: false,
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                Center(
                  child: ListenableBuilder(
                    listenable: Listenable.merge([_name, _tagline]),
                    builder: (context, _) => PersonaAvatar(persona: _preview(), size: 72),
                  ),
                ),
                const SizedBox(height: 22),
                TextFormField(
                  controller: _name,
                  maxLength: 30,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Name', counterText: ''),
                  validator: validatePersonaName,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _tagline,
                  maxLength: 60,
                  decoration: const InputDecoration(
                    labelText: 'Short description (optional)',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _prompt,
                  minLines: 5,
                  maxLines: 10,
                  maxLength: 2000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Instructions',
                    hintText: 'Describe the role, tone and rules this mode should follow.',
                    alignLabelWithHint: true,
                  ),
                  validator: validatePersonaPrompt,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _starters,
                  minLines: 2,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Conversation starters (optional)',
                    hintText: 'One per line, up to 4',
                    alignLabelWithHint: true,
                  ),
                ),
                const SectionLabel('Icon'),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final entry in personaIcons.entries)
                      InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => setState(() => _icon = entry.key),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: _icon == entry.key ? p.primarySoft : p.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _icon == entry.key ? p.primary : p.border,
                              width: _icon == entry.key ? 1.6 : 1,
                            ),
                          ),
                          child: Icon(entry.value, color: p.primaryDeep),
                        ),
                      ),
                  ],
                ),
                const SectionLabel('Colour'),
                Wrap(
                  spacing: 12,
                  children: [
                    for (var i = 0; i < personaAccents.length; i++)
                      GestureDetector(
                        onTap: () => setState(() => _accent = i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: personaAccents[i]),
                            border: Border.all(
                              color: _accent == i ? p.text : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 28),
                GradientButton(
                  label: editing ? 'Save changes' : 'Create mode',
                  icon: Icons.check_rounded,
                  loading: _saving,
                  onPressed: _save,
                ),
                const SizedBox(height: 8),
                Text(
                  'Custom modes are stored on this device only.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
