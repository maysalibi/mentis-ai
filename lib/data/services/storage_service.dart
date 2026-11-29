import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/conversation.dart';
import '../models/persona.dart';

/// All persistence lives here. Preferences and conversations use
/// SharedPreferences; API keys use Android encrypted secure storage.
class StorageService {
  StorageService(this._prefs, this._secure);

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secure;

  static const _settingsKey = 'settings_v1';
  static const _personasKey = 'custom_personas_v1';
  static const _convoIdsKey = 'conversation_ids_v1';

  static String _convoKey(String id) => 'conversation_$id';
  static String _apiKeyName(AiProvider p) => 'api_key_${p.name}';

  // ---- Settings ----------------------------------------------------------

  AppSettings loadSettings() {
    final raw = _prefs.getString(_settingsKey);
    if (raw == null) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) =>
      _prefs.setString(_settingsKey, jsonEncode(settings.toJson()));

  // ---- Custom personas ---------------------------------------------------

  List<Persona> loadCustomPersonas() {
    final raw = _prefs.getString(_personasKey);
    if (raw == null) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return [
        for (final item in list)
          if (item is Map) Persona.fromJson(Map<String, dynamic>.from(item)),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveCustomPersonas(List<Persona> personas) => _prefs.setString(
        _personasKey,
        jsonEncode(personas.map((p) => p.toJson()).toList()),
      );

  // ---- Conversations -----------------------------------------------------

  List<Conversation> loadConversations() {
    final ids = _prefs.getStringList(_convoIdsKey) ?? const <String>[];
    final result = <Conversation>[];
    for (final id in ids) {
      final raw = _prefs.getString(_convoKey(id));
      if (raw == null) continue;
      try {
        result.add(Conversation.fromJson(jsonDecode(raw) as Map<String, dynamic>));
      } catch (_) {
        // Skip a corrupted record instead of failing the whole history.
      }
    }
    return result;
  }

  Future<void> saveConversation(Conversation c) async {
    final ids = [...(_prefs.getStringList(_convoIdsKey) ?? <String>[])];
    if (!ids.contains(c.id)) {
      ids.add(c.id);
      await _prefs.setStringList(_convoIdsKey, ids);
    }
    await _prefs.setString(_convoKey(c.id), jsonEncode(c.toJson()));
  }

  Future<void> deleteConversation(String id) async {
    final ids = [...(_prefs.getStringList(_convoIdsKey) ?? <String>[])];
    ids.remove(id);
    await _prefs.setStringList(_convoIdsKey, ids);
    await _prefs.remove(_convoKey(id));
  }

  Future<void> clearConversations() async {
    final ids = _prefs.getStringList(_convoIdsKey) ?? const <String>[];
    for (final id in ids) {
      await _prefs.remove(_convoKey(id));
    }
    await _prefs.setStringList(_convoIdsKey, <String>[]);
  }

  // ---- API keys (secure) -------------------------------------------------

  Future<String?> readApiKey(AiProvider provider) async {
    try {
      return await _secure.read(key: _apiKeyName(provider));
    } catch (_) {
      // A corrupted keystore should not crash the app; treat as "no key".
      return null;
    }
  }

  Future<void> writeApiKey(AiProvider provider, String key) =>
      _secure.write(key: _apiKeyName(provider), value: key.trim());

  Future<void> deleteApiKey(AiProvider provider) =>
      _secure.delete(key: _apiKeyName(provider));
}
