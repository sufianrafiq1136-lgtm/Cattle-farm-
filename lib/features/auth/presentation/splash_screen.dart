import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/firebase_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../farms/application/farm_providers.dart';
import '../application/auth_providers.dart';
import 'auth_layout.dart';

class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initialization = ref.watch(firebaseInitializationProvider);
    final session = ref.watch(authSessionProvider);
    final verifiedUser = session.asData?.value?.emailVerified == true;
    final farms = verifiedUser ? ref.watch(userFarmsProvider) : null;
    final failure = initialization.hasError
        ? AppFailure.from(initialization.error!)
        : session.hasError
        ? AppFailure.from(session.error!)
        : (farms != null && farms.hasError)
        ? AppFailure.from(farms.error!)
        : null;
    return AuthLayout(
      key: const Key('splash-screen'),
      dark: true,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Column(
              children: [
                SizedBox(height: math.max(24, box.maxHeight * .27)),
                const CowMascot(width: 204.6),
                Text(
                  AppConstants.appName,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: AppColors.surface),
                ),
                const SizedBox(height: 22),
                Text(
                  'Your herd, milk and feed in one place',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: const Color(0xFFB6C5DE),
                  ),
                ),
                const SizedBox(height: 32),
                if (failure == null)
                  const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      color: AppColors.surface,
                      strokeWidth: 2,
                    ),
                  )
                else ...[
                  Text(
                    failure.message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.surface),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    children: [
                      TextButton(
                        onPressed: () {
                          ref.invalidate(firebaseInitializationProvider);
                          ref.invalidate(authSessionProvider);
                          ref.invalidate(userFarmsProvider);
                        },
                        child: const Text(
                          'Try again',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                      if (verifiedUser)
                        TextButton(
                          onPressed: () =>
                              ref.read(authActionsProvider.notifier).signOut(),
                          child: const Text(
                            'Sign out',
                            style: TextStyle(color: Color(0xFFB6C5DE)),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
