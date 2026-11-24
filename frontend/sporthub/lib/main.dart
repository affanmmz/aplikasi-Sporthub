import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/constants/app_colors.dart';
import 'core/providers/app_state_provider.dart';
import 'core/router/app_router.dart';
import 'features/auth/presentation/auth_screen.dart';

void main() {
  runApp(const ProviderScope(child: SportHubApp()));
}

class SportHubApp extends ConsumerWidget {
  const SportHubApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAuthenticated = ref.watch(
      userProfileProvider.select((state) => state.isAuthenticated),
    );

    final theme = ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primaryRed,
        secondary: AppColors.accentOrange,
        surface: AppColors.cardSurface,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      useMaterial3: true,
    );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: isAuthenticated
          ? MaterialApp.router(
              key: const ValueKey('main_app'),
              title: 'SportHub',
              debugShowCheckedModeBanner: false,
              theme: theme,
              routerConfig: appRouter,
            )
          : MaterialApp(
              key: const ValueKey('auth_app'),
              title: 'SportHub - Masuk',
              debugShowCheckedModeBanner: false,
              theme: theme,
              home: const AuthScreen(),
            ),
    );
  }
}