import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/presentation/auth_layout.dart';
import '../../farms/application/farm_providers.dart';

/// Phase 2 Checkpoint 2 verified post-login placeholder.
/// Full Dashboard and Navigation belong to Phase 3 after user approval.
class DashboardPlaceholderScreen extends ConsumerWidget {
  const DashboardPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final farm = ref.watch(activeFarmProvider);
    final authActions = ref.watch(authActionsProvider);

    return AuthLayout(
      safeBottom: false,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const CowMascot(width: 48, mark: true),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    farm?.name ?? AppConstants.appName,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                  if (farm != null)
                                    Text(
                                      farm.cityDistrict,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w400,
                                            color: AppColors.textSecondary,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.successSurface,
                                  borderRadius: BorderRadius.circular(100),
                                ),
                                child: const Text(
                                  'Farm ready',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.success,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                'Dashboard placeholder',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'Authentication and farm setup are complete. The full Dashboard and bottom navigation will be implemented in Phase 3 after your approval.',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: AppColors.textSecondary),
                              ),
                              if (farm != null) ...[
                                const SizedBox(height: AppSpacing.lg),
                                const Divider(color: AppColors.border),
                                const SizedBox(height: AppSpacing.md),
                                _DetailRow(
                                  label: 'Owner',
                                  value: farm.ownerName,
                                ),
                                const SizedBox(height: 6),
                                _DetailRow(
                                  label: 'Milk unit',
                                  value: farm.milkDisplayUnit,
                                ),
                                const SizedBox(height: 6),
                                _DetailRow(
                                  label: 'Currency',
                                  value: farm.currency,
                                ),
                                if (farm.estimatedAnimalCount != null) ...[
                                  const SizedBox(height: 6),
                                  _DetailRow(
                                    label: 'Estimated animals',
                                    value: '${farm.estimatedAnimalCount}',
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        const AuthNotice(
                          'Temporary platform font. Exact Figma font identification remains pending.',
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                  const Spacer(),
                  AuthFooter(
                    child: AppButton(
                      label: 'Sign out',
                      variant: AppButtonVariant.secondary,
                      isLoading: authActions.isLoading,
                      onPressed: authActions.isLoading
                          ? null
                          : () => ref
                                .read(authActionsProvider.notifier)
                                .signOut(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
      ),
      Flexible(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    ],
  );
}
