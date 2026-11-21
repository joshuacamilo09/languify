import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/application/auth_controller.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/conversations/presentation/chat_screen.dart';
import '../../features/conversations/presentation/conversation_detail_screen.dart';
import '../../features/conversations/presentation/conversations_screen.dart';
import '../../features/conversations/presentation/face_to_face_screen.dart';
import '../../features/conversations/presentation/new_conversation_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/home/home_shell.dart';
import '../../features/map/presentation/map_screen.dart';
import '../../features/onboarding/presentation/language_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/profile/presentation/privacy_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../storage/preferences.dart';

/// Rotas da app.
///
/// Sem sessão:   /welcome (onboarding, 3 passos) → /language → /login
/// Com sessão:   separadores /conversations · /map · /history · /profile
///               + /new-conversation, /chat/:id, /face-to-face/:id, /conversation/:id, /privacy
/// /language serve os dois casos (onboarding e «Língua nativa» no Perfil, com ?from=profile).
final routerProvider = Provider<GoRouter>((ref) {
  // O GoRouter volta a avaliar o redirect sempre que este "notifier" muda.
  final authState = ValueNotifier<AuthStatus>(ref.read(authControllerProvider).status);
  ref.listen(authControllerProvider.select((s) => s.status), (_, next) => authState.value = next);
  ref.onDispose(authState.dispose);

  const publicPages = {'/welcome', '/language', '/login'};

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: authState,
    redirect: (context, state) {
      final status = authState.value;
      final location = state.matchedLocation;

      if (status == AuthStatus.unknown) return location == '/splash' ? null : '/splash';

      if (status == AuthStatus.unauthenticated) {
        if (publicPages.contains(location)) return null;
        final seen = ref.read(onboardingProvider).seen;
        return seen ? '/login' : '/welcome';
      }

      // Autenticado: splash, onboarding e login já não fazem sentido.
      if (location == '/splash' || location == '/welcome' || location == '/login') {
        return '/conversations';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/welcome', builder: (_, __) => const OnboardingScreen()),
      GoRoute(
        path: '/language',
        builder: (_, state) => LanguageScreen(fromProfile: state.uri.queryParameters['from'] == 'profile'),
      ),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, __, navigationShell) => HomeShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/conversations', builder: (_, __) => const ConversationsScreen())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/map',
                builder: (_, state) {
                  final lat = double.tryParse(state.uri.queryParameters['lat'] ?? '');
                  final lng = double.tryParse(state.uri.queryParameters['lng'] ?? '');
                  return MapScreen(
                    key: ValueKey('map-$lat-$lng'),
                    focusLatitude: lat,
                    focusLongitude: lng,
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/history',
                builder: (_, state) {
                  final query = state.uri.queryParameters['q'];
                  return HistoryScreen(key: ValueKey('history-$query'), initialQuery: query);
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen())],
          ),
        ],
      ),
      GoRoute(path: '/new-conversation', builder: (_, __) => const NewConversationScreen()),
      GoRoute(path: '/privacy', builder: (_, __) => const PrivacyScreen()),
      GoRoute(
        path: '/chat/:id',
        builder: (_, state) => ChatScreen(
          conversationId: state.pathParameters['id']!,
          openAgent: state.uri.queryParameters['agent'] == '1',
        ),
      ),
      GoRoute(
        path: '/face-to-face/:id',
        builder: (_, state) => FaceToFaceScreen(conversationId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/conversation/:id',
        builder: (_, state) => ConversationDetailScreen(conversationId: state.pathParameters['id']!),
      ),
    ],
  );
});
