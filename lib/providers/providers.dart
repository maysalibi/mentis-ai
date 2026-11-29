import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/services/ai_service.dart';
import '../data/services/storage_service.dart';
import 'settings_provider.dart';

/// Overridden in main() with the loaded instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

final secureStorageProvider = Provider<FlutterSecureStorage>(
  (ref) => const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  ),
);

final storageServiceProvider = Provider<StorageService>(
  (ref) => StorageService(
    ref.watch(sharedPreferencesProvider),
    ref.watch(secureStorageProvider),
  ),
);

final dioProvider = Provider<Dio>(
  (ref) => Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 120),
    ),
  ),
);

final aiServiceProvider = Provider<AiService>(
  (ref) => AiService(ref.watch(dioProvider)),
);

/// The stored API key for the currently selected provider (or null).
/// Invalidate after saving or removing a key.
final apiKeyProvider = FutureProvider<String?>((ref) async {
  final provider = ref.watch(settingsProvider.select((s) => s.provider));
  return ref.read(storageServiceProvider).readApiKey(provider);
});
