import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/palette.dart';
import '../../core/utils/export.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/layout_widgets.dart';
import '../../data/models/app_settings.dart';
import '../../data/services/ai_service.dart';
import '../../providers/conversations_provider.dart';
import '../../providers/personas_provider.dart';
import '../../providers/providers.dart';
import '../../providers/settings_provider.dart';
import 'workspace_data_card.dart';

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Text('Settings', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          'Make Mentis feel like yours.',
          style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
        ),
        const SectionLabel('Profile'),
        const _ProfileCard(),
        const SectionLabel('AI connection'),
        const _ProviderCard(),
        const SectionLabel('Responses'),
        const _GenerationCard(),
        const SectionLabel('Appearance'),
        const _AppearanceCard(),
        const SectionLabel('Your data'),
        const _DataCard(),
        const SectionLabel('Workspace data'),
        const WorkspaceDataCard(),
        const SectionLabel('About'),
        SoftCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppLogo(size: 40),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${AppConstants.appName}  ·  v${AppConstants.version}',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your API key is kept in Android encrypted storage and sent only to the provider you select. Conversations, documents, knowledge and learning data are stored only on this device. Document questions send only the retrieved passages to your provider.',
                      style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileCard extends ConsumerStatefulWidget {
  const _ProfileCard();

  @override
  ConsumerState<_ProfileCard> createState() => _ProfileCardState();
}

class _ProfileCardState extends ConsumerState<_ProfileCard> {
  late final TextEditingController _name =
      TextEditingController(text: ref.read(settingsProvider).userName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: TextField(
        controller: _name,
        maxLength: 30,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Your name',
          hintText: 'How should Mentis address you?',
          counterText: '',
        ),
        onChanged: (v) => ref.read(settingsProvider.notifier).setUserName(v),
      ),
    );
  }
}

enum _TestStatus { idle, running, ok, failed }

class _ProviderCard extends ConsumerStatefulWidget {
  const _ProviderCard();

  @override
  ConsumerState<_ProviderCard> createState() => _ProviderCardState();
}

class _ProviderCardState extends ConsumerState<_ProviderCard> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _model;
  late final TextEditingController _baseUrl;
  final _key = TextEditingController();
  bool _obscure = true;
  bool _saving = false;
  _TestStatus _test = _TestStatus.idle;
  String? _testMessage;

  @override
  void initState() {
    super.initState();
    final s = ref.read(settingsProvider);
    _model = TextEditingController(text: s.model);
    _baseUrl = TextEditingController(text: s.openAiBaseUrl);
  }

  @override
  void dispose() {
    _model.dispose();
    _baseUrl.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _saveKey(AiProvider provider) async {
    if (validateApiKey(_key.text) != null) {
      _formKey.currentState?.validate();
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(storageServiceProvider).writeApiKey(provider, _key.text.trim());
      ref.invalidate(apiKeyProvider);
      _key.clear();
      if (mounted) _toast(context, 'Key saved securely.');
    } catch (_) {
      if (mounted) _toast(context, 'Could not save the key. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _removeKey(AiProvider provider) async {
    final ok = await confirmDialog(
      context,
      title: 'Remove API key?',
      message: 'Chatting with ${provider.label} will stop working until you add a key again.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(storageServiceProvider).deleteApiKey(provider);
      ref.invalidate(apiKeyProvider);
      if (mounted) _toast(context, 'Key removed.');
    } catch (_) {
      if (mounted) _toast(context, 'Could not remove the key.');
    }
  }

  Future<void> _testConnection() async {
    final settings = ref.read(settingsProvider);
    final typed = _key.text.trim();
    String? key;
    if (typed.isNotEmpty) {
      if (validateApiKey(typed) != null) {
        _formKey.currentState?.validate();
        return;
      }
      key = typed;
    } else {
      key = await ref.read(storageServiceProvider).readApiKey(settings.provider);
    }
    if (key == null || key.isEmpty) {
      setState(() {
        _test = _TestStatus.failed;
        _testMessage = 'Add an API key first.';
      });
      return;
    }
    setState(() {
      _test = _TestStatus.running;
      _testMessage = null;
    });
    try {
      await ref.read(aiServiceProvider).testConnection(settings: settings, apiKey: key);
      if (!mounted) return;
      setState(() {
        _test = _TestStatus.ok;
        _testMessage = 'Connected to ${settings.provider.label} using ${settings.model}.';
      });
    } on AiException catch (e) {
      if (!mounted) return;
      setState(() {
        _test = _TestStatus.failed;
        _testMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _test = _TestStatus.failed;
        _testMessage = 'The connection test failed.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    final s = ref.watch(settingsProvider);
    final keyAsync = ref.watch(apiKeyProvider);
    final storedKey = keyAsync.valueOrNull ?? '';
    final hasKey = storedKey.isNotEmpty;

    ref.listen<AiProvider>(settingsProvider.select((x) => x.provider), (previous, next) {
      _model.text = ref.read(settingsProvider).model;
      _key.clear();
      setState(() {
        _test = _TestStatus.idle;
        _testMessage = null;
      });
    });

    return SoftCard(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<AiProvider>(
                showSelectedIcon: false,
                segments: [
                  for (final prov in AiProvider.values)
                    ButtonSegment(value: prov, label: Text(prov.label)),
                ],
                selected: {s.provider},
                onSelectionChanged: (sel) =>
                    ref.read(settingsProvider.notifier).setProvider(sel.first),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              s.provider == AiProvider.openai
                  ? 'Works with OpenAI and any OpenAI-compatible service via a custom base URL.'
                  : 'Provided by ${s.provider.vendor}.',
              style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _model,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'Model'),
              onChanged: (v) => ref.read(settingsProvider.notifier).setModel(v),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final m in s.provider.suggestedModels)
                  ActionChip(
                    label: Text(m, style: const TextStyle(fontSize: 12.5)),
                    onPressed: () {
                      _model.text = m;
                      ref.read(settingsProvider.notifier).setModel(m);
                    },
                  ),
              ],
            ),
            if (s.provider == AiProvider.openai) ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: _baseUrl,
                keyboardType: TextInputType.url,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(
                  labelText: 'Base URL',
                  hintText: AppSettings.defaultOpenAiBaseUrl,
                ),
                validator: validateBaseUrl,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                onChanged: (v) {
                  if (validateBaseUrl(v) == null) {
                    ref.read(settingsProvider.notifier).setBaseUrl(v);
                  }
                },
              ),
            ],
            const SizedBox(height: 18),
            if (hasKey)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: p.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_outline_rounded, size: 18, color: p.success),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Key saved  ····${storedKey.length >= 4 ? storedKey.substring(storedKey.length - 4) : ''}',
                        style: TextStyle(color: p.text, fontWeight: FontWeight.w600),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _removeKey(s.provider),
                      style: TextButton.styleFrom(foregroundColor: p.danger),
                      child: const Text('Remove'),
                    ),
                  ],
                ),
              ),
            if (hasKey) const SizedBox(height: 12),
            TextFormField(
              controller: _key,
              obscureText: _obscure,
              enableSuggestions: false,
              autocorrect: false,
              validator: validateApiKey,
              decoration: InputDecoration(
                labelText: hasKey ? 'Replace API key' : 'API key',
                hintText: s.provider.keyHint,
                suffixIcon: IconButton(
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse(s.provider.consoleUrl),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('Where do I get a key?'),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : () => _saveKey(s.provider),
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save key'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _test == _TestStatus.running ? null : _testConnection,
                    icon: _test == _TestStatus.running
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.bolt_rounded, size: 18),
                    label: const Text('Test'),
                  ),
                ),
              ],
            ),
            if (_testMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _test == _TestStatus.ok
                          ? Icons.check_circle_outline_rounded
                          : Icons.error_outline_rounded,
                      size: 18,
                      color: _test == _TestStatus.ok ? p.success : p.danger,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _testMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GenerationCard extends ConsumerStatefulWidget {
  const _GenerationCard();

  @override
  ConsumerState<_GenerationCard> createState() => _GenerationCardState();
}

class _GenerationCardState extends ConsumerState<_GenerationCard> {
  late double _temperature = ref.read(settingsProvider).temperature;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    final s = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Max reply length (tokens)', style: theme.textTheme.titleSmall),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in AppConstants.tokenChoices)
                ChoiceChip(
                  label: Text('$t'),
                  selected: s.maxTokens == t,
                  onSelected: (_) => notifier.setMaxTokens(t),
                ),
            ],
          ),
          const SizedBox(height: 14),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Use model default creativity'),
            subtitle: Text(
              'Recommended. Turn off to set the temperature yourself.',
              style: TextStyle(color: p.textMuted, fontSize: 12.5),
            ),
            value: s.useDefaultTemperature,
            onChanged: notifier.setUseDefaultTemperature,
          ),
          if (!s.useDefaultTemperature) ...[
            Row(
              children: [
                Text('Precise', style: TextStyle(color: p.textMuted, fontSize: 12.5)),
                Expanded(
                  child: Slider(
                    value: _temperature,
                    min: 0,
                    max: 1,
                    divisions: 20,
                    label: _temperature.toStringAsFixed(2),
                    onChanged: (v) => setState(() => _temperature = v),
                    onChangeEnd: notifier.setTemperature,
                  ),
                ),
                Text('Creative', style: TextStyle(color: p.textMuted, fontSize: 12.5)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AppearanceCard extends ConsumerWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(settingsProvider.select((s) => s.themeMode));
    return SoftCard(
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<ThemeMode>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: ThemeMode.system, label: Text('System')),
            ButtonSegment(value: ThemeMode.light, label: Text('Light')),
            ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
          ],
          selected: {mode},
          onSelectionChanged: (sel) =>
              ref.read(settingsProvider.notifier).setThemeMode(sel.first),
        ),
      ),
    );
  }
}

class _DataCard extends ConsumerWidget {
  const _DataCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = Palette.of(context);
    final count = ref.watch(conversationsProvider.select((l) => l.length));

    Future<void> export() async {
      final convos = ref.read(conversationsProvider);
      final personas = ref.read(personasProvider.notifier);
      try {
        await shareConversations(
          convos,
          personaName: (id) => personas.byId(id).name,
          fileName: 'mentis_ai_conversations',
        );
      } catch (_) {
        if (context.mounted) _toast(context, 'Could not export your conversations.');
      }
    }

    Future<void> clear() async {
      final ok = await confirmDialog(
        context,
        title: 'Delete all conversations?',
        message: 'This permanently removes $count conversation${count == 1 ? '' : 's'} from this device.',
        confirmLabel: 'Delete all',
        destructive: true,
      );
      if (!ok) return;
      await ref.read(conversationsProvider.notifier).clearAll();
      if (context.mounted) _toast(context, 'All conversations deleted.');
    }

    return SoftCard(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      child: Column(
        children: [
          ListTile(
            enabled: count > 0,
            leading: const Icon(Icons.ios_share_rounded),
            title: const Text('Export conversations'),
            subtitle: Text(count == 0 ? 'Nothing to export yet' : '$count saved as Markdown'),
            onTap: count > 0 ? export : null,
          ),
          Divider(color: p.border),
          ListTile(
            enabled: count > 0,
            leading: Icon(Icons.delete_outline_rounded, color: count > 0 ? p.danger : null),
            title: Text(
              'Delete all conversations',
              style: TextStyle(color: count > 0 ? p.danger : null),
            ),
            onTap: count > 0 ? clear : null,
          ),
        ],
      ),
    );
  }
}
