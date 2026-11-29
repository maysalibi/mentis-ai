import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/services/workspace_storage.dart';
import 'providers/providers.dart';
import 'providers/workspace_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final workspace = WorkspaceStorage();
  await workspace.init();
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        workspaceStorageProvider.overrideWithValue(workspace),
      ],
      child: const MentisApp(),
    ),
  );
}
