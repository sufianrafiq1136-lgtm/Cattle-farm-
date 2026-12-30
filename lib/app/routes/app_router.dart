import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/firebase_providers.dart';
import '../../features/auth/application/auth_providers.dart';
import '../../features/auth/presentation/email_verification_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/reset_password_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/auth/presentation/welcome_screen.dart';
import '../../features/dashboard/presentation/app_navigation_shell.dart';
import '../../features/dashboard/presentation/main_dashboard_screen.dart';
import '../../features/dashboard/presentation/module_placeholder_screen.dart';
import '../../features/dashboard/presentation/more_menu_screen.dart';
import '../../features/farms/application/farm_providers.dart';
import '../../features/farms/presentation/farm_setup_screen.dart';
import '../../features/feed/presentation/add_edit_feed_item_screen.dart';
import '../../features/feed/presentation/feed_adjustment_screen.dart';
import '../../features/feed/presentation/feed_consumption_screen.dart';
import '../../features/feed/presentation/feed_dashboard_screen.dart';
import '../../features/feed/presentation/feed_history_analytics_screen.dart';
import '../../features/feed/presentation/feed_inventory_screen.dart';
import '../../features/feed/presentation/feed_purchase_screen.dart';
import '../../features/herd/presentation/add_animal_screen.dart';
import '../../features/herd/presentation/animal_history_screen.dart';
import '../../features/herd/presentation/animal_profile_screen.dart';
import '../../features/herd/presentation/edit_animal_screen.dart';
import '../../features/herd/presentation/herd_screen.dart';
import '../../features/milk/presentation/add_milk_screen.dart';
import '../../features/milk/presentation/animal_milk_history_screen.dart';
import '../../features/milk/presentation/milk_analytics_screen.dart';
import '../../features/milk/presentation/milk_dashboard_screen.dart';
import '../../features/milk/presentation/milk_records_screen.dart';
import 'app_routes.dart';

const _signedOutRoutes = <String>{
  AppRoutes.welcome,
  AppRoutes.login,
  AppRoutes.register,
  AppRoutes.forgotPassword,
  AppRoutes.resetPassword,
};

const _shellRoutes = <String>{
  AppRoutes.dashboard,
  AppRoutes.herd,
  AppRoutes.addAnimal,
  AppRoutes.milk,
  AppRoutes.finance,
  AppRoutes.more,
};

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    redirect: (context, state) {
      final initialization = ref.read(firebaseInitializationProvider);
      if (initialization.isLoading ||
          initialization.hasError ||
          !initialization.hasValue) {
        return state.matchedLocation == AppRoutes.splash
            ? null
            : AppRoutes.splash;
      }

      final session = ref.read(authSessionProvider);
      if (session.isLoading || session.hasError || !session.hasValue) {
        return state.matchedLocation == AppRoutes.splash
            ? null
            : AppRoutes.splash;
      }

      final location = state.matchedLocation;
      final user = session.value;
      if (user == null) {
        if (_signedOutRoutes.contains(location)) {
          return null;
        }
        return AppRoutes.welcome;
      }

      if (!user.emailVerified) {
        return location == AppRoutes.verification
            ? null
            : AppRoutes.verification;
      }

      final farms = ref.read(userFarmsProvider);
      if (farms.isLoading || farms.hasError || !farms.hasValue) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      if (farms.value!.isEmpty) {
        return location == AppRoutes.farmSetup ? null : AppRoutes.farmSetup;
      }

      final isAllowed =
          _shellRoutes.contains(location) ||
          location.startsWith('/herd/animal/') ||
          location.startsWith('/milk/') ||
          location == AppRoutes.feed ||
          location.startsWith('/feed/');
      return isAllowed ? null : AppRoutes.dashboard;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (context, state) => ResetPasswordScreen(
          actionCode: state.uri.queryParameters['oobCode'],
        ),
      ),
      GoRoute(
        path: AppRoutes.verification,
        builder: (context, state) => const EmailVerificationScreen(),
      ),
      GoRoute(
        path: AppRoutes.farmSetup,
        builder: (context, state) => const FarmSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.addAnimal,
        builder: (context, state) => const AddAnimalScreen(),
      ),
      GoRoute(
        path: AppRoutes.animalProfile,
        builder: (context, state) => AnimalProfileScreen(
          animalId: state.pathParameters['animalId'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.editAnimal,
        builder: (context, state) =>
            EditAnimalScreen(animalId: state.pathParameters['animalId'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.animalHistory,
        builder: (context, state) => AnimalHistoryScreen(
          animalId: state.pathParameters['animalId'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.animalMilkHistory,
        builder: (context, state) => AnimalMilkHistoryScreen(
          animalId: state.pathParameters['animalId'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.addMilk,
        builder: (context, state) => AddMilkScreen(
          preselectedAnimalId: state.uri.queryParameters['animalId'],
        ),
      ),
      GoRoute(
        path: AppRoutes.milkRecords,
        builder: (context, state) => const MilkRecordsScreen(),
      ),
      GoRoute(
        path: AppRoutes.milkAnalytics,
        builder: (context, state) => const MilkAnalyticsScreen(),
      ),
      GoRoute(
        path: AppRoutes.feed,
        builder: (context, state) => const FeedDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.feedInventory,
        builder: (context, state) => const FeedInventoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.addFeedItem,
        builder: (context, state) => const AddEditFeedItemScreen(),
      ),
      GoRoute(
        path: AppRoutes.feedPurchase,
        builder: (context, state) => FeedPurchaseScreen(
          preselectedItemId: state.uri.queryParameters['itemId'],
        ),
      ),
      GoRoute(
        path: AppRoutes.feedConsume,
        builder: (context, state) => FeedConsumptionScreen(
          preselectedItemId: state.uri.queryParameters['itemId'],
        ),
      ),
      GoRoute(
        path: AppRoutes.feedAdjust,
        builder: (context, state) => FeedAdjustmentScreen(
          preselectedItemId: state.uri.queryParameters['itemId'],
        ),
      ),
      GoRoute(
        path: AppRoutes.feedAnalytics,
        builder: (context, state) => const FeedHistoryAnalyticsScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppNavigationShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.dashboard,
                builder: (context, state) => const MainDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.herd,
                builder: (context, state) => const HerdScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.milk,
                builder: (context, state) => const MilkDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.finance,
                builder: (context, state) => const ModulePlaceholderScreen(
                  title: 'Finance',
                  subtitle: 'Income & expenses',
                  description:
                      'Farm income, expenses, and financial ledger will be implemented in an upcoming approved phase.',
                  icon: Icons.credit_card_outlined,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.more,
                builder: (context, state) => const MoreMenuScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
    // No raw route/exception text or personal data in error pages/logging.
    errorBuilder: (context, state) => const SplashScreen(),
    debugLogDiagnostics: false,
  );
  ref.listen(
    firebaseInitializationProvider,
    (previous, next) => router.refresh(),
  );
  ref.listen(authSessionProvider, (previous, next) => router.refresh());
  ref.listen(userFarmsProvider, (previous, next) => router.refresh());
  ref.onDispose(router.dispose);
  return router;
});
