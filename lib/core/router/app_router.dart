import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/chat_launch.dart';
import '../../features/chat/chat_screen.dart';
import '../../features/documents/document_detail_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/learn/learn_screen.dart';
import '../../features/learn/practice_screen.dart';
import '../../features/library/library_screen.dart';
import '../../features/modes/persona_editor_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/research/research_screen.dart';
import '../../features/settings/settings_page.dart';
import '../../features/shell/main_shell.dart';
import '../../features/workspace/workspace_screen.dart';
import '../../providers/settings_provider.dart';

CustomTransitionPage<void> _page(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
          child: child,
        ),
      );
    },
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(
    settingsProvider.select((s) => s.onboardingDone),
    (previous, next) => refresh.value++,
  );
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final done = ref.read(settingsProvider).onboardingDone;
      final atOnboarding = state.matchedLocation == '/onboarding';
      if (!done && !atOnboarding) return '/onboarding';
      if (done && atOnboarding) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) => _page(state, const OnboardingScreen()),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/workspace', builder: (context, state) => const WorkspaceScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/research', builder: (context, state) => const ResearchScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/library', builder: (context, state) => const LibraryScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/learn', builder: (context, state) => const LearnScreen()),
          ]),
        ],
      ),
      GoRoute(
        path: '/chat/:id',
        pageBuilder: (context, state) => _page(
          state,
          ChatScreen(
            conversationId: state.pathParameters['id']!,
            launch: state.extra is ChatLaunch ? state.extra as ChatLaunch : null,
          ),
        ),
      ),
      GoRoute(
        path: '/document/:id',
        pageBuilder: (context, state) =>
            _page(state, DocumentDetailScreen(documentId: state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/learn/practice',
        pageBuilder: (context, state) => _page(state, const PracticeScreen()),
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (context, state) => _page(state, const SettingsPage()),
      ),
      GoRoute(
        path: '/persona/new',
        pageBuilder: (context, state) => _page(state, const PersonaEditorScreen()),
      ),
      GoRoute(
        path: '/persona/:id/edit',
        pageBuilder: (context, state) =>
            _page(state, PersonaEditorScreen(personaId: state.pathParameters['id'])),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
