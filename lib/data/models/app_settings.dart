import 'package:flutter/material.dart' show ThemeMode;

enum AiProvider {
  anthropic(
    label: 'Claude',
    vendor: 'Anthropic',
    defaultModel: 'claude-sonnet-5-5',
    suggestedModels: ['claude-sonnet-5-5', 'claude-haiku-5-5', 'claude-opus-5-5'],
    keyHint: 'sk-ant-...',
    consoleUrl: 'https://console.anthropic.com/settings/keys',
  ),
  openai(
    label: 'OpenAI',
    vendor: 'OpenAI-compatible',
    defaultModel: 'gpt-4o-mini',
    suggestedModels: ['gpt-4o-mini', 'gpt-4o'],
    keyHint: 'sk-...',
    consoleUrl: 'https://platform.openai.com/api-keys',
  ),
  gemini(
    label: 'Gemini',
    vendor: 'Google',
    defaultModel: 'gemini-2.5-flash',
    suggestedModels: ['gemini-2.5-flash', 'gemini-2.5-pro'],
    keyHint: 'AIza...',
    consoleUrl: 'https://aistudio.google.com/apikey',
  );

  const AiProvider({
    required this.label,
    required this.vendor,
    required this.defaultModel,
    required this.suggestedModels,
    required this.keyHint,
    required this.consoleUrl,
  });

  final String label;
  final String vendor;
  final String defaultModel;
  final List<String> suggestedModels;
  final String keyHint;
  final String consoleUrl;
}

class AppSettings {
  const AppSettings({
    this.provider = AiProvider.anthropic,
    this.models = const <String, String>{},
    this.openAiBaseUrl = defaultOpenAiBaseUrl,
    this.useDefaultTemperature = true,
    this.temperature = 0.7,
    this.maxTokens = 2048,
    this.themeMode = ThemeMode.system,
    this.userName = '',
    this.onboardingDone = false,
  });

  static const String defaultOpenAiBaseUrl = 'https://api.openai.com/v1';

  final AiProvider provider;
  final Map<String, String> models;
  final String openAiBaseUrl;
  final bool useDefaultTemperature;
  final double temperature;
  final int maxTokens;
  final ThemeMode themeMode;
  final String userName;
  final bool onboardingDone;

  /// The active model for the selected provider (falls back to its default).
  String get model {
    final m = models[provider.name]?.trim();
    return (m == null || m.isEmpty) ? provider.defaultModel : m;
  }

  AppSettings copyWith({
    AiProvider? provider,
    Map<String, String>? models,
    String? openAiBaseUrl,
    bool? useDefaultTemperature,
    double? temperature,
    int? maxTokens,
    ThemeMode? themeMode,
    String? userName,
    bool? onboardingDone,
  }) {
    return AppSettings(
      provider: provider ?? this.provider,
      models: models ?? this.models,
      openAiBaseUrl: openAiBaseUrl ?? this.openAiBaseUrl,
      useDefaultTemperature: useDefaultTemperature ?? this.useDefaultTemperature,
      temperature: temperature ?? this.temperature,
      maxTokens: maxTokens ?? this.maxTokens,
      themeMode: themeMode ?? this.themeMode,
      userName: userName ?? this.userName,
      onboardingDone: onboardingDone ?? this.onboardingDone,
    );
  }

  Map<String, dynamic> toJson() => {
        'provider': provider.name,
        'models': models,
        'openAiBaseUrl': openAiBaseUrl,
        'useDefaultTemperature': useDefaultTemperature,
        'temperature': temperature,
        'maxTokens': maxTokens,
        'themeMode': themeMode.name,
        'userName': userName,
        'onboardingDone': onboardingDone,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final rawModels = json['models'];
    final models = <String, String>{};
    if (rawModels is Map) {
      rawModels.forEach((k, v) => models[k.toString()] = v.toString());
    }
    return AppSettings(
      provider: AiProvider.values.firstWhere(
        (p) => p.name == json['provider'],
        orElse: () => AiProvider.anthropic,
      ),
      models: models,
      openAiBaseUrl: (json['openAiBaseUrl'] as String?) ?? defaultOpenAiBaseUrl,
      useDefaultTemperature: (json['useDefaultTemperature'] as bool?) ?? true,
      temperature: ((json['temperature'] as num?) ?? 0.7).toDouble(),
      maxTokens: (json['maxTokens'] as int?) ?? 2048,
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == json['themeMode'],
        orElse: () => ThemeMode.system,
      ),
      userName: (json['userName'] as String?) ?? '',
      onboardingDone: (json['onboardingDone'] as bool?) ?? false,
    );
  }
}
