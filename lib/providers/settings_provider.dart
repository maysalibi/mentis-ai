import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/app_settings.dart';
import 'providers.dart';

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(storageServiceProvider).loadSettings();

  Future<void> _set(AppSettings next) async {
    state = next;
    await ref.read(storageServiceProvider).saveSettings(next);
  }

  Future<void> setProvider(AiProvider p) => _set(state.copyWith(provider: p));

  Future<void> setModel(String value) => _set(
        state.copyWith(models: {...state.models, state.provider.name: value.trim()}),
      );

  Future<void> setBaseUrl(String value) => _set(state.copyWith(openAiBaseUrl: value.trim()));

  Future<void> setUseDefaultTemperature(bool v) =>
      _set(state.copyWith(useDefaultTemperature: v));

  Future<void> setTemperature(double v) => _set(state.copyWith(temperature: v));

  Future<void> setMaxTokens(int v) => _set(state.copyWith(maxTokens: v));

  Future<void> setThemeMode(ThemeMode m) => _set(state.copyWith(themeMode: m));

  Future<void> setUserName(String v) => _set(state.copyWith(userName: v.trim()));

  Future<void> completeOnboarding({
    required String userName,
    required AiProvider provider,
  }) =>
      _set(state.copyWith(
        onboardingDone: true,
        userName: userName.trim(),
        provider: provider,
      ));
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
