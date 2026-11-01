import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:go_router/go_router.dart";
import "core/theme/theme.dart";
import "features/auth/auth_controller.dart";
import "features/auth/login_screen.dart";
import "features/auth/deboarded_screen.dart";
import "features/home/main_shell_screen.dart";

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: PartnerApp()));
}

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authControllerProvider);

  return GoRouter(
    initialLocation: "/login",
    redirect: (context, state) {
      // If user account is deboarded/demoted, strictly route to deboarded screen
      if (authState.isDeboarded) {
        return "/deboarded";
      }

      final isLoggingIn = state.matchedLocation == "/login";
      final isDeboardedScreen = state.matchedLocation == "/deboarded";

      if (!authState.isAuthenticated && !isDeboardedScreen) {
        return isLoggingIn ? null : "/login";
      }
      if (isLoggingIn && authState.isAuthenticated) {
        return "/home";
      }
      return null;
    },
    routes: [
      GoRoute(
        path: "/login",
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: "/home",
        builder: (context, state) => const MainShellScreen(),
      ),
      GoRoute(
        path: "/deboarded",
        builder: (context, state) => const DeboardedScreen(),
      ),
    ],
  );
});

class PartnerApp extends ConsumerWidget {
  const PartnerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: "777 Partner VIP",
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.noScaling,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
