import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../farms/application/farm_providers.dart';
import '../../herd/domain/animal.dart';
import '../application/milk_providers.dart';
import '../domain/milk_record.dart';

class MilkDashboardScreen extends ConsumerWidget {
  const MilkDashboardScreen({super.key});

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

  String _formatHeaderDate(DateTime d) =>
      '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final farm = ref.watch(activeFarmProvider);
    final recordsAsync = ref.watch(farmMilkRecordsProvider);
    final unit = switch ((farm?.milkDisplayUnit ?? 'Litres').toLowerCase()) {
      'kg' || 'kilograms' => 'kg',
      'gallons' => 'gal',
      _ => 'L',
    };

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    ref.invalidate(farmMilkRecordsProvider);
                    await ref.read(farmMilkRecordsProvider.future);
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    children: [
                      // Top Header
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Milk',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.headlineMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _formatHeaderDate(DateTime.now()),
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          Material(
                            color: AppColors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(color: AppColors.border),
                            ),
                            child: InkWell(
                              key: const Key('milk-analytics-button'),
                              borderRadius: BorderRadius.circular(14),
                              onTap: () =>
                                  context.push(AppRoutes.milkAnalytics),
                              child: const SizedBox(
                                width: 44,
                                height: 44,
                                child: Icon(
                                  Icons.bar_chart_rounded,
                                  color: AppColors.primary,
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      recordsAsync.when(
                        loading: () => const _MilkDashboardSkeleton(),
                        error: (error, _) => AppCard(
                          child: Column(
                            children: [
                              const Icon(
                                Icons.cloud_off_rounded,
                                size: 36,
                                color: AppColors.danger,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Could not load milk records',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                error is AppFailure
                                    ? error.message
                                    : 'Please try again.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 14),
                              AppButton(
                                label: 'Try again',
                                onPressed: () =>
                                    ref.invalidate(farmMilkRecordsProvider),
                              ),
                            ],
                          ),
                        ),
                        data: (records) {
                          final analytics = computeMilkAnalytics(records);
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Dark-Navy Hero Card (35 Milk Production Overview.pdf)
                              _MilkProductionHeroCard(
                                analytics: analytics,
                                unit: unit,
                              ),
                              const SizedBox(height: 14),

                              // 3-Column Metrics Strip
                              Row(
                                children: [
                                  Expanded(
                                    child: _MetricTile(
                                      label: 'Avg / animal',
                                      value: formatMlWithUnit(
                                        analytics.todayAveragePerAnimalMl,
                                        unit,
                                      ),
                                      subtitle: 'Today',
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _MetricTile(
                                      label: '7-day total',
                                      value: formatMlWithUnit(
                                        analytics.weeklyTotalMl,
                                        unit,
                                      ),
                                      subtitle: 'Last 7 days',
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _MetricTile(
                                      label: '30-day total',
                                      value: formatMlWithUnit(
                                        analytics.monthlyTotalMl,
                                        unit,
                                      ),
                                      subtitle: 'Last 30 days',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),

                              // Last 7 Days Chart Card
                              AppCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Last 7 days ($unit)',
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () => context.push(
                                            AppRoutes.milkAnalytics,
                                          ),
                                          child: const Text('Analytics'),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    _SevenDayBarChart(
                                      buckets: analytics.last7Days,
                                      shortWeekdays: _shortWeekdays,
                                    ),
                                    if (!analytics.hasAnyData) ...[
                                      const SizedBox(height: 10),
                                      const Text(
                                        'No milk entries recorded yet. Daily production bars will update automatically once you log milking sessions.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Recent Records Section
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Recent records',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  TextButton(
                                    key: const Key('milk-see-all-records'),
                                    onPressed: () =>
                                        context.push(AppRoutes.milkRecords),
                                    child: const Text('See all'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              if (records.isEmpty)
                                AppCard(
                                  child: Column(
                                    children: [
                                      const Icon(
                                        Icons.water_drop_outlined,
                                        size: 32,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'No milk records yet',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Tap "Add milk record" below to record your first morning or evening milking.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                Column(
                                  children: [
                                    for (final rec in records.take(5)) ...[
                                      _RecentMilkRow(record: rec, unit: unit),
                                      const SizedBox(height: 8),
                                    ],
                                  ],
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom CTA matching 35 Milk Production Overview.pdf
              Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  10,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: AppButton(
                  key: const Key('milk-add-record-button'),
                  label: '+ Add milk record',
                  onPressed: () => context.push(AppRoutes.addMilk),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MilkProductionHeroCard extends StatelessWidget {
  const _MilkProductionHeroCard({required this.analytics, required this.unit});

  final MilkAnalyticsSummary analytics;
  final String unit;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.textPrimary,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Today's production",
          style: TextStyle(fontSize: 13, color: Color(0xFFB6C5DE)),
        ),
        const SizedBox(height: 4),
        Text(
          formatMlWithUnit(analytics.todayTotalMl, unit),
          style: const TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w700,
            color: AppColors.surface,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          analytics.todayDeltaLabel,
          style: const TextStyle(fontSize: 12, color: Color(0xFFB6C5DE)),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _HeroStat(
                label: 'Morning',
                value: formatMlWithUnit(analytics.todayMorningMl, unit),
              ),
            ),
            Expanded(
              child: _HeroStat(
                label: 'Evening',
                value: formatMlWithUnit(analytics.todayEveningMl, unit),
              ),
            ),
            Expanded(
              child: _HeroStat(
                label: 'Producing',
                value: '${analytics.todayProducingAnimals}',
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 12, color: Color(0xFFB6C5DE)),
      ),
      const SizedBox(height: 2),
      Text(
        value,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.surface,
        ),
      ),
    ],
  );
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.subtitle,
  });

  final String label;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}

class _SevenDayBarChart extends StatelessWidget {
  const _SevenDayBarChart({required this.buckets, required this.shortWeekdays});

  final List<MilkDayBucket> buckets;
  final List<String> shortWeekdays;

  @override
  Widget build(BuildContext context) {
    final maxMl = buckets.fold<int>(0, (m, b) => math.max(m, b.totalMl));
    return SizedBox(
      height: 112,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < buckets.length; i++)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    formatMlValue(buckets[i].totalMl),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 22,
                    height: maxMl <= 0
                        ? 6
                        : math.max(6, (buckets[i].totalMl / maxMl) * 60),
                    decoration: BoxDecoration(
                      color: i == buckets.length - 1 && buckets[i].totalMl > 0
                          ? AppColors.primary
                          : buckets[i].totalMl > 0
                          ? const Color(0xFF60A5FA)
                          : AppColors.border,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    shortWeekdays[buckets[i].date.weekday - 1],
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
    );
  }
}

class _RecentMilkRow extends StatelessWidget {
  const _RecentMilkRow({required this.record, required this.unit});

  final MilkRecord record;
  final String unit;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: AppColors.border),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => context.push(AppRoutes.milkRecords),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.informationSurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  record.animalSpecies.emoji,
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.animalTag,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatDisplayIsoDate(record.localDate)} · ${record.session.label}'
                    '${record.milkingTime != null ? ' · ${record.milkingTime}' : ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              formatMlWithUnit(record.volumeMl, unit),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MilkDashboardSkeleton extends StatelessWidget {
  const _MilkDashboardSkeleton();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        height: 160,
        decoration: BoxDecoration(
          color: AppColors.border.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      const SizedBox(height: 14),
      Container(
        height: 140,
        decoration: BoxDecoration(
          color: AppColors.border.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ],
  );
}
