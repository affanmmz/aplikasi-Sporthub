import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/app_state_provider.dart';
import '../../features/auth/presentation/onboarding_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/admin/venue_admin_dashboard.dart';
import '../../shared/widgets/main_scaffold.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/home',
  routes: [
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => Consumer(
        builder: (context, ref, _) {
          final role = ref.watch(userProfileProvider.select((u) => u.role));
          if (role == 'venue_admin') {
            return const VenueAdminDashboard();
          }
          return const MainScaffold();
        },
      ),
    ),
  ],
);