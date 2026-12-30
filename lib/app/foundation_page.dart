import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/config/app_constants.dart';
import '../core/errors/app_failure.dart';
import '../core/services/firebase_providers.dart';
import '../core/theme/app_spacing.dart';
import '../core/widgets/app_button.dart';
import '../core/widgets/app_card.dart';
import '../core/widgets/app_scaffold.dart';
import '../features/auth/application/auth_providers.dart';

/// Temporary development surface, not a Figma application screen.
class FoundationPage extends ConsumerWidget {
  const FoundationPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initialization = ref.watch(firebaseInitializationProvider);
    return AppScaffold(
      title: AppConstants.appName,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Project foundation',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Authentication complete. Farm setup is reserved for the next approved checkpoint.',
          ),
          const SizedBox(height: AppSpacing.xl),
          AppCard(
            child: initialization.when(
              skipLoadingOnRefresh: false,
              loading: () => const Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: AppSpacing.lg),
                  Text('Initializing Firebase…'),
                ],
              ),
              error: (error, stack) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(AppFailure.from(error).message),
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: 'Try again',
                    onPressed: () =>
                        ref.invalidate(firebaseInitializationProvider),
                  ),
                ],
              ),
              data: (_) => const _InitializedStatus(),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: 'Sign out',
            onPressed: ref.watch(authActionsProvider).isLoading
                ? null
                : () => ref.read(authActionsProvider.notifier).signOut(),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Text(
            'Temporary platform font. Exact Figma font identification is still required.',
          ),
        ],
      ),
    );
  }
}

class _InitializedStatus extends ConsumerWidget {
  const _InitializedStatus();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Firebase initialized',
          key: const Key('firebase-ready'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        const Text(
          'Android configuration loaded. This does not verify sign-in or Firestore permissions.',
        ),
        const SizedBox(height: AppSpacing.lg),
        session.when(
          loading: () => const Text('Checking saved authentication state…'),
          error: (error, stack) => Text(AppFailure.from(error).message),
          data: (user) => Text(
            user == null
                ? 'No saved session.'
                : user.emailVerified
                ? 'Saved session restored; email verified.'
                : 'Saved session restored; email verification required.',
          ),
        ),
      ],
    );
  }
}
