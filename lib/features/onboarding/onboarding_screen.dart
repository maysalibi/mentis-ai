import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/palette.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/layout_widgets.dart';
import '../../data/models/app_settings.dart';
import '../../providers/providers.dart';
import '../../providers/settings_provider.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _index = 0;
  static const _last = 3;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int i) => _pages.animateToPage(
        i,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      backgroundColor: p.bg,
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (i) => setState(() => _index = i),
                  children: const [
                    _IntroPage(
                      logo: true,
                      title: 'Welcome to Mentis',
                      body: 'A calm, intelligent space to think, learn and reflect.',
                    ),
                    _IntroPage(
                      icon: Icons.auto_awesome,
                      title: 'A mode for every moment',
                      body:
                          'Journaling, studying, writing, deciding. Each mode is tuned for the way you work, and you can create your own.',
                    ),
                    _IntroPage(
                      icon: Icons.lock_outline_rounded,
                      title: 'Private by design',
                      body:
                          "Your API key lives in Android's encrypted storage and your conversations stay on this device.",
                    ),
                    _ConnectPage(),
                  ],
                ),
              ),
              if (_index != _last)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                  child: Row(
                    children: [
                      TextButton(onPressed: () => _goTo(_last), child: const Text('Skip')),
                      const Spacer(),
                      for (var i = 0; i <= _last; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i == _index ? 22 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _index ? p.primaryDeep : p.border,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      const Spacer(),
                      GradientButton(
                        label: 'Next',
                        expanded: false,
                        onPressed: () => _goTo(_index + 1),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroPage extends StatelessWidget {
  const _IntroPage({this.logo = false, this.icon, required this.title, required this.body});

  final bool logo;
  final IconData? icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (logo)
              const AppLogo(size: 120)
            else
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: p.heroGradient),
                child: Icon(icon, size: 52, color: p.primaryDeep),
              ),
            const SizedBox(height: 34),
            Text(title, textAlign: TextAlign.center, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 12),
            Text(
              body,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(color: p.textMuted, height: 1.5),
            ),
          ],
        ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.05, end: 0),
      ),
    );
  }
}

class _ConnectPage extends ConsumerStatefulWidget {
  const _ConnectPage();

  @override
  ConsumerState<_ConnectPage> createState() => _ConnectPageState();
}

class _ConnectPageState extends ConsumerState<_ConnectPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _key = TextEditingController();
  AiProvider _provider = AiProvider.anthropic;
  bool _obscure = true;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool saveKey}) async {
    if (saveKey && !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      if (saveKey) {
        await ref.read(storageServiceProvider).writeApiKey(_provider, _key.text.trim());
      }
      await ref.read(settingsProvider.notifier).completeOnboarding(
            userName: _name.text.trim(),
            provider: _provider,
          );
      ref.invalidate(apiKeyProvider);
      if (mounted) context.go('/');
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Could not save securely. Please try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final theme = Theme.of(context);
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        children: [
          Text('Connect your AI', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(
            'Mentis uses your own API key, so you stay in control of your usage and data.',
            style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted, height: 1.45),
          ),
          const SizedBox(height: 22),
          TextFormField(
            controller: _name,
            maxLength: 30,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'What should I call you? (optional)',
              counterText: '',
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final prov in AiProvider.values)
                ChoiceChip(
                  label: Text(prov.label),
                  selected: _provider == prov,
                  onSelected: (_) => setState(() => _provider = prov),
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _key,
            obscureText: _obscure,
            enableSuggestions: false,
            autocorrect: false,
            validator: validateApiKey,
            decoration: InputDecoration(
              labelText: '${_provider.vendor} API key',
              hintText: _provider.keyHint,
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
                Uri.parse(_provider.consoleUrl),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: const Text('Where do I get a key?'),
            ),
          ),
          const SizedBox(height: 8),
          GradientButton(
            label: 'Save and start',
            icon: Icons.lock_outline_rounded,
            loading: _busy,
            onPressed: () => _finish(saveKey: true),
          ),
          const SizedBox(height: 6),
          Center(
            child: TextButton(
              onPressed: _busy ? null : () => _finish(saveKey: false),
              child: const Text('Skip for now'),
            ),
          ),
          Text(
            'You can add or change your key any time in Settings. Keys are stored in Android encrypted storage and sent only to the provider you choose.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted, height: 1.4),
          ),
        ],
      ),
    );
  }
}
