import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_card.dart';
import '../../farms/application/farm_providers.dart';
import '../../herd/domain/animal.dart';
import '../application/milk_providers.dart';
import '../domain/milk_record.dart';

enum _AnalyticsPeriod { daily, weekly, monthly }

class MilkAnalyticsScreen extends ConsumerStatefulWidget {
  const MilkAnalyticsScreen({super.key});

  @override
  ConsumerState<MilkAnalyticsScreen> createState() =>
      _MilkAnalyticsScreenState();
}

class _MilkAnalyticsScreenState extends ConsumerState<MilkAnalyticsScreen> {
  _AnalyticsPeriod _period = _AnalyticsPeriod.daily;

  static const _shortWeekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    final farm = ref.watch(activeFarmProvider);
    final analyticsAsync = ref.watch(milkAnalyticsProvider);
    final unit = switch ((farm?.milkDisplayUnit ?? 'Litres').toLowerCase()) {
      'kg' || 'kilograms' => 'kg',
      'gallons' => 'gal',
      _ => 'L',
    };

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              children: [
                // Header
                Row(
                  children: [
                    Material(
                      color: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(AppRoutes.milk);
                          }
                        },
                        child: const SizedBox(
                          width: 40,
                          height: 40,
                          child: Icon(
                            Icons.chevron_left_rounded,
                            color: AppColors.primary,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Milk analytics',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const Text(
                            'Production trends & comparisons',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Period Pills
                Row(
                  children: [
                    for (final item in [
                      (_AnalyticsPeriod.daily, 'Daily (7d)'),
                      (_AnalyticsPeriod.weekly, 'Weekly (4w)'),
                      (_AnalyticsPeriod.monthly, 'Monthly (6m)'),
                    ]) ...[
                      Expanded(
                        child: Material(
                          color: _period == item.$1
                              ? AppColors.primary
                              : AppColors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                            side: BorderSide(
                              color: _period == item.$1
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                          ),
                          child: InkWell(
                            key: Key('analytics-period-${item.$1.name}'),
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => setState(() => _period = item.$1),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              child: Text(
                                item.$2,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: _period == item.$1
                                      ? AppColors.surface
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (item.$1 != _AnalyticsPeriod.monthly)
                        const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 14),

                analyticsAsync.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  error: (_, _) => const AppCard(
                    child: Text('Could not load milk analytics.'),
                  ),
                  data: (analytics) {
                    final bars = switch (_period) {
                      _AnalyticsPeriod.daily =>
                        analytics.last7Days
                            .map(
                              (d) => (
                                label: _shortWeekdays[d.date.weekday - 1],
                                ml: d.totalMl,
                              ),
                            )
                            .toList(),
                      _AnalyticsPeriod.weekly =>
                        analytics.last4Weeks
                            .map((w) => (label: w.label, ml: w.totalMl))
                            .toList(),
                      _AnalyticsPeriod.monthly =>
                        analytics.last6Months
                            .map((m) => (label: m.label, ml: m.totalMl))
                            .toList(),
                    };
                    final chartTitle = switch (_period) {
                      _AnalyticsPeriod.daily => 'Daily production ($unit)',
                      _AnalyticsPeriod.weekly => 'Weekly totals ($unit)',
                      _AnalyticsPeriod.monthly => 'Monthly totals ($unit)',
                    };
                    final maxMl = bars.fold<int>(
                      0,
                      (m, b) => math.max(m, b.ml),
                    );
                    final sessionSum =
                        analytics.totalMorningMl7d +
                        analytics.totalEveningMl7d +
                        analytics.totalOtherMl7d;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Summary Pair
                        Row(
                          children: [
                            Expanded(
                              child: AppCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '30-day total',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      formatMlWithUnit(
                                        analytics.monthlyTotalMl,
                                        unit,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: AppCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '7-day total',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      formatMlWithUnit(
                                        analytics.weeklyTotalMl,
                                        unit,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Bar Chart Card
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                chartTitle,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                height: 124,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    for (var i = 0; i < bars.length; i++)
                                      Expanded(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            Text(
                                              formatMlValue(bars[i].ml),
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Container(
                                              width: 24,
                                              height: maxMl <= 0
                                                  ? 6
                                                  : math.max(
                                                      6,
                                                      (bars[i].ml / maxMl) * 72,
                                                    ),
                                              decoration: BoxDecoration(
                                                color:
                                                    i == bars.length - 1 &&
                                                        bars[i].ml > 0
                                                    ? AppColors.primary
                                                    : bars[i].ml > 0
                                                    ? const Color(0xFF60A5FA)
                                                    : AppColors.border,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              bars[i].label,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Morning vs Evening Comparison
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Morning vs evening (7 days)',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _ShareBar(
                                label: 'Morning',
                                valueText: formatMlWithUnit(
                                  analytics.totalMorningMl7d,
                                  unit,
                                ),
                                fraction: sessionSum <= 0
                                    ? 0
                                    : analytics.totalMorningMl7d / sessionSum,
                                color: AppColors.primary,
                              ),
                              const SizedBox(height: 10),
                              _ShareBar(
                                label: 'Evening',
                                valueText: formatMlWithUnit(
                                  analytics.totalEveningMl7d,
                                  unit,
                                ),
                                fraction: sessionSum <= 0
                                    ? 0
                                    : analytics.totalEveningMl7d / sessionSum,
                                color: const Color(0xFF60A5FA),
                              ),
                              if (analytics.totalOtherMl7d > 0) ...[
                                const SizedBox(height: 10),
                                _ShareBar(
                                  label: 'Other',
                                  valueText: formatMlWithUnit(
                                    analytics.totalOtherMl7d,
                                    unit,
                                  ),
                                  fraction: sessionSum <= 0
                                      ? 0
                                      : analytics.totalOtherMl7d / sessionSum,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Animal-wise Production Comparison
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Animal-wise production (30 days)',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              if (analytics.animalTotals.isEmpty)
                                const Text(
                                  'No animal milk records in the last 30 days.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                )
                              else
                                Column(
                                  children: [
                                    for (final item
                                        in analytics.animalTotals.take(6)) ...[
                                      _ShareBar(
                                        label:
                                            '${item.species.emoji} ${item.animalTag}',
                                        valueText: formatMlWithUnit(
                                          item.totalMl,
                                          unit,
                                        ),
                                        fraction:
                                            analytics
                                                    .animalTotals
                                                    .first
                                                    .totalMl <=
                                                0
                                            ? 0
                                            : item.totalMl /
                                                  analytics
                                                      .animalTotals
                                                      .first
                                                      .totalMl,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(height: 10),
                                    ],
                                  ],
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Insights Card
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Insights (7 days)',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _InsightRow(
                                'Best day',
                                analytics.bestDay != null
                                    ? '${formatDisplayIsoDate(formatIsoDate(analytics.bestDay!.date))} · ${formatMlWithUnit(analytics.bestDay!.totalMl, unit)}'
                                    : 'No records yet',
                                color: AppColors.success,
                              ),
                              const SizedBox(height: 8),
                              _InsightRow(
                                'Lowest recorded day',
                                analytics.lowestDay != null
                                    ? '${formatDisplayIsoDate(formatIsoDate(analytics.lowestDay!.date))} · ${formatMlWithUnit(analytics.lowestDay!.totalMl, unit)}'
                                    : 'No records yet',
                                color: AppColors.warning,
                              ),
                              const SizedBox(height: 8),
                              _InsightRow(
                                'Today avg per animal',
                                formatMlWithUnit(
                                  analytics.todayAveragePerAnimalMl,
                                  unit,
                                ),
                              ),
                            ],
                          ),
                        ),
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
}

class _ShareBar extends StatelessWidget {
  const _ShareBar({
    required this.label,
    required this.valueText,
    required this.fraction,
    required this.color,
  });

  final String label;
  final String valueText;
  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            valueText,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: LinearProgressIndicator(
          value: fraction.clamp(0.0, 1.0),
          minHeight: 7,
          backgroundColor: AppColors.informationSurface,
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      ),
    ],
  );
}

class _InsightRow extends StatelessWidget {
  const _InsightRow(this.label, this.value, {this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
      ),
      const SizedBox(width: 8),
      Flexible(
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.end,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: color ?? AppColors.textPrimary,
          ),
        ),
      ),
    ],
  );
}
