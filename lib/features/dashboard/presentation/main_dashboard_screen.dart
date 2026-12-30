import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../auth/application/auth_providers.dart';
import '../../farms/application/farm_providers.dart';
import '../../farms/domain/farm.dart';
import '../application/dashboard_providers.dart';
import '../domain/dashboard_summary.dart';

class MainDashboardScreen extends ConsumerWidget {
  const MainDashboardScreen({super.key});

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _shortWeekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _formatDateHeader(DateTime now) =>
      '${_weekdays[now.weekday - 1]}, ${now.day} ${_months[now.month - 1]}';

  String _formatVolume(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(1);

  String _formatMoney(String currency, int minorUnits) {
    final major = (minorUnits / 100).round();
    final digits = major.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) buffer.write(',');
    }
    final sign = major < 0 ? '-' : '';
    return '$currency $sign$buffer';
  }

  void _showUpcomingNotice(BuildContext context, String feature) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$feature will be available in an upcoming phase.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeFarm = ref.watch(activeFarmProvider);
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final now = DateTime.now();

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              ref.invalidate(dashboardSummaryProvider);
              await ref.read(dashboardSummaryProvider.future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                _DashboardHeader(
                  dateLabel: _formatDateHeader(now),
                  farmName: activeFarm?.name ?? 'Your Farm',
                  onFarmTap: activeFarm == null
                      ? null
                      : () => _showFarmContextSheet(context, activeFarm),
                  onNotificationsTap: () =>
                      _showUpcomingNotice(context, 'Notifications'),
                ),
                const SizedBox(height: 16),
                summaryAsync.when(
                  loading: () => const _DashboardLoadingBody(),
                  error: (error, _) => _DashboardErrorBody(
                    message: AppFailure.from(error).message,
                    onRetry: () => ref.invalidate(dashboardSummaryProvider),
                    onSignOut: () =>
                        ref.read(authActionsProvider.notifier).signOut(),
                  ),
                  data: (summary) {
                    if (summary == null) {
                      return const _DashboardLoadingBody();
                    }
                    final monthShort = _shortMonths[now.month - 1];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _MilkHeroCard(
                          summary: summary,
                          formatVolume: _formatVolume,
                          shortWeekdays: _shortWeekdays,
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _MetricTile(
                                title: 'Total animals',
                                value: '${summary.totalAnimals}',
                                subtitle: summary.speciesSummaryLabel,
                                onTap: () => context.go(AppRoutes.herd),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _MetricTile(
                                title: 'Lactating',
                                value: '${summary.lactatingAnimals}',
                                subtitle: summary.totalAnimals == 0
                                    ? '0% of herd'
                                    : '${summary.lactatingPercent}% of herd',
                                onTap: () => context.go(AppRoutes.milk),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _MetricTile(
                                title: 'Healthy',
                                value: '${summary.healthyAnimals}',
                                subtitle: '${summary.sickAnimals} sick',
                                subtitleColor: summary.sickAnimals > 0
                                    ? AppColors.destructiveAction
                                    : AppColors.textSecondary,
                                onTap: () => context.go(AppRoutes.herd),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _FinanceSummaryCard(
                          monthShort: monthShort,
                          incomeText: _formatMoney(
                            summary.farm.currency,
                            summary.monthlyIncomeMinor,
                          ),
                          expensesText: _formatMoney(
                            summary.farm.currency,
                            summary.monthlyExpensesMinor,
                          ),
                          onTap: () => context.go(AppRoutes.finance),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _QuickActionTile(
                              key: const Key('quick-action-add-milk'),
                              label: 'Add milk',
                              svgAssetPath:
                                  'assets/icons/quick_actions/add_milk.svg',
                              onTap: () => context.push(AppRoutes.addMilk),
                            ),
                            _QuickActionTile(
                              key: const Key('quick-action-add-animal'),
                              label: 'Add animal',
                              svgAssetPath:
                                  'assets/icons/quick_actions/add_animal.svg',
                              onTap: () => context.push(AppRoutes.addAnimal),
                            ),
                            _QuickActionTile(
                              key: const Key('quick-action-feed'),
                              label: 'Feed',
                              svgAssetPath:
                                  'assets/icons/quick_actions/feed_stock.svg',
                              onTap: () => context.push(AppRoutes.feed),
                            ),
                            _QuickActionTile(
                              key: const Key('quick-action-health'),
                              label: 'Health',
                              svgAssetPath:
                                  'assets/icons/quick_actions/veterinary_health.svg',
                              onTap: () => _showUpcomingNotice(
                                context,
                                'Health management',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        _AlertsSectionCard(alerts: summary.alerts),
                        const SizedBox(height: 14),
                        _RecentActivityCard(items: summary.recentActivity),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showFarmContextSheet(BuildContext context, Farm farm) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(farm.name, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                '${farm.cityDistrict} · Owner: ${farm.ownerName}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              const Divider(color: AppColors.border),
              const SizedBox(height: 12),
              _SheetRow(label: 'Milk unit', value: farm.milkDisplayUnit),
              const SizedBox(height: 8),
              _SheetRow(label: 'Currency', value: farm.currency),
              if (farm.estimatedAnimalCount != null) ...[
                const SizedBox(height: 8),
                _SheetRow(
                  label: 'Initial estimate (not registered count)',
                  value: '${farm.estimatedAnimalCount}',
                ),
              ],
              const SizedBox(height: 16),
              AppButton(
                label: 'Close',
                variant: AppButtonVariant.secondary,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetRow extends StatelessWidget {
  const _SheetRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Expanded(
        child: Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
      ),
      Text(
        value,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    ],
  );
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.dateLabel,
    required this.farmName,
    required this.onFarmTap,
    required this.onNotificationsTap,
  });

  final String dateLabel;
  final String farmName;
  final VoidCallback? onFarmTap;
  final VoidCallback onNotificationsTap;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onFarmTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dateLabel,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        farmName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 22,
                      color: AppColors.textPrimary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(width: 12),
      SizedBox(
        width: 44,
        height: 44,
        child: Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onNotificationsTap,
            child: const Tooltip(
              message: 'Notifications',
              child: Center(
                child: Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.textPrimary,
                  size: 22,
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _MilkHeroCard extends StatelessWidget {
  const _MilkHeroCard({
    required this.summary,
    required this.formatVolume,
    required this.shortWeekdays,
  });

  final DashboardSummary summary;
  final String Function(double) formatVolume;
  final List<String> shortWeekdays;

  @override
  Widget build(BuildContext context) {
    final unit = summary.milkUnitShort;
    final points = summary.last7DaysMilk.isNotEmpty
        ? summary.last7DaysMilk
        : List<DailyMilkPoint>.generate(7, (i) {
            final now = DateTime.now();
            return DailyMilkPoint(
              date: DateTime(now.year, now.month, now.day - (6 - i)),
              volume: 0,
            );
          });
    final maxVol = points.fold<double>(0, (m, p) => math.max(m, p.volume));

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.textPrimary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Today's milk",
                      style: TextStyle(fontSize: 13, color: Color(0xFFB6C5DE)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatVolume(summary.todayMilk)} $unit',
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        color: AppColors.surface,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Morning  ${formatVolume(summary.morningMilk)} $unit',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.surface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Evening  ${formatVolume(summary.eveningMilk)} $unit',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.surface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      summary.milkDeltaLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFB6C5DE),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${summary.farm.milkDisplayUnit} per day',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFFB6C5DE),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Last 7 days',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 86),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < points.length; i++)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          formatVolume(points[i].volume),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFFB6C5DE),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: 22,
                          height: maxVol <= 0
                              ? 6
                              : math.max(6, (points[i].volume / maxVol) * 44),
                          decoration: BoxDecoration(
                            color:
                                i == points.length - 1 && points[i].volume > 0
                                ? AppColors.surface
                                : points[i].volume > 0
                                ? const Color(0xFF60A5FA)
                                : const Color(0xFF2B3F5E),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          shortWeekdays[points[i].date.weekday - 1],
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFFB6C5DE),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (!summary.hasAnyMilkData) ...[
            const SizedBox(height: 10),
            const Text(
              'No milk records yet — daily production trends will appear once milking records are added.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.title,
    required this.value,
    required this.subtitle,
    this.subtitleColor = AppColors.textSecondary,
    this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final Color subtitleColor;
  final VoidCallback? onTap;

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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 14,
                  color: AppColors.primary,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(value, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: subtitleColor),
            ),
          ],
        ),
      ),
    ),
  );
}

class _FinanceSummaryCard extends StatelessWidget {
  const _FinanceSummaryCard({
    required this.monthShort,
    required this.incomeText,
    required this.expensesText,
    this.onTap,
  });

  final String monthShort;
  final String incomeText;
  final String expensesText;
  final VoidCallback? onTap;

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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Income · $monthShort',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    incomeText,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Expenses · $monthShort',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    expensesText,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    super.key,
    required this.label,
    required this.onTap,
    this.svgAssetPath,
    this.icon,
  }) : assert(svgAssetPath != null || icon != null);

  final String label;
  final String? svgAssetPath;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: SizedBox(
        width: 76,
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF3B82F6), AppColors.primary],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x332563EB),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: svgAssetPath != null
                  ? SvgPicture.asset(
                      svgAssetPath!,
                      width: 34,
                      height: 34,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                      colorFilter: const ColorFilter.mode(
                        AppColors.surface,
                        BlendMode.srcIn,
                      ),
                    )
                  : Icon(icon, color: AppColors.surface, size: 26),
            ),
            const SizedBox(height: 8),
            ExcludeSemantics(
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AlertsSectionCard extends StatelessWidget {
  const _AlertsSectionCard({required this.alerts});
  final List<DashboardAlert> alerts;

  Color _dotColor(DashboardAlertSeverity severity) => switch (severity) {
    DashboardAlertSeverity.urgent => AppColors.destructiveAction,
    DashboardAlertSeverity.warning => AppColors.warning,
    DashboardAlertSeverity.info => AppColors.primary,
  };

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Alerts and upcoming',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        if (alerts.isEmpty)
          const Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                size: 18,
                color: AppColors.success,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'All clear — no animals needing attention or upcoming alerts.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          )
        else
          for (var i = 0; i < alerts.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _dotColor(alerts[i].severity),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    alerts[i].title,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  alerts[i].trailing,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
      ],
    ),
  );
}

class _RecentActivityCard extends StatelessWidget {
  const _RecentActivityCard({required this.items});
  final List<DashboardActivityItem> items;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Recent activity', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        if (items.isEmpty)
          const Text(
            'No activity recorded yet. New milk, animal, feed, and health entries will appear here.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          )
        else
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(color: AppColors.border, height: 20),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        items[i].title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        items[i].subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  items[i].timeLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
      ],
    ),
  );
}

class _DashboardLoadingBody extends StatelessWidget {
  const _DashboardLoadingBody();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        height: 220,
        decoration: BoxDecoration(
          color: AppColors.border.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: Container(
                height: 92,
                decoration: BoxDecoration(
                  color: AppColors.border.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 14),
      Container(
        height: 72,
        decoration: BoxDecoration(
          color: AppColors.border.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ],
  );
}

class _DashboardErrorBody extends StatelessWidget {
  const _DashboardErrorBody({
    required this.message,
    required this.onRetry,
    required this.onSignOut,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.cloud_off_rounded, size: 36, color: AppColors.danger),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Could not load dashboard',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(label: 'Try again', onPressed: onRetry),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'Sign out',
          variant: AppButtonVariant.secondary,
          onPressed: onSignOut,
        ),
      ],
    ),
  );
}
