import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/application/auth_providers.dart';
import '../../farms/application/farm_providers.dart';

class MoreMenuScreen extends ConsumerWidget {
  const MoreMenuScreen({super.key});

  void _showUpcomingNotice(BuildContext context, String module) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$module will be available in an upcoming phase.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final farm = ref.watch(activeFarmProvider);
    final authActions = ref.watch(authActionsProvider);

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Text('More', style: Theme.of(context).textTheme.titleLarge),
              if (farm != null) ...[
                const SizedBox(height: 2),
                Text(
                  '${farm.name} · ${farm.cityDistrict}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              _MoreTile(
                icon: Icons.eco_outlined,
                title: 'Feed',
                subtitle: 'Stock, purchases and feeding',
                onTap: () => context.push(AppRoutes.feed),
              ),
              const SizedBox(height: 12),
              _MoreTile(
                icon: Icons.warehouse_outlined,
                title: 'Farm overview',
                subtitle: 'Animals and farm details',
                onTap: () => _showUpcomingNotice(context, 'Farm overview'),
              ),
              const SizedBox(height: 12),
              _MoreTile(
                icon: Icons.notifications_none_rounded,
                title: 'Notifications',
                subtitle: '0 unread',
                onTap: () => _showUpcomingNotice(context, 'Notifications'),
              ),
              const SizedBox(height: 12),
              _MoreTile(
                icon: Icons.add_rounded,
                title: 'Quick actions',
                subtitle: 'Record daily work',
                onTap: () => _showUpcomingNotice(context, 'Quick actions'),
              ),
              const SizedBox(height: 12),
              _MoreTile(
                icon: Icons.home_outlined,
                title: 'Choose farm',
                subtitle: 'Switch between farms',
                onTap: () => _showUpcomingNotice(context, 'Farm switching'),
              ),
              const SizedBox(height: 20),
              _MoreTile(
                icon: Icons.logout_rounded,
                title: 'Sign out',
                subtitle: 'Switch account or sign out',
                destructive: true,
                onTap: authActions.isLoading
                    ? null
                    : () => ref.read(authActionsProvider.notifier).signOut(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoreTile extends StatelessWidget {
  const _MoreTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: AppColors.border),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: destructive
                    ? const Color(0xFFFEF2F2)
                    : AppColors.informationSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: destructive ? AppColors.danger : AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: destructive
                          ? AppColors.danger
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    ),
  );
}
