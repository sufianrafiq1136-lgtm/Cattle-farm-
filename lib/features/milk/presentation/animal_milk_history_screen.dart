import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../farms/application/farm_providers.dart';
import '../../herd/application/herd_providers.dart';
import '../../herd/domain/animal.dart';
import '../application/milk_providers.dart';
import '../domain/milk_record.dart';

enum _HistoryRange { days7, days30, all }

class AnimalMilkHistoryScreen extends ConsumerStatefulWidget {
  const AnimalMilkHistoryScreen({super.key, required this.animalId});
  final String animalId;

  @override
  ConsumerState<AnimalMilkHistoryScreen> createState() =>
      _AnimalMilkHistoryScreenState();
}

class _AnimalMilkHistoryScreenState
    extends ConsumerState<AnimalMilkHistoryScreen> {
  _HistoryRange _range = _HistoryRange.days7;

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
    final animal = ref.watch(animalByIdProvider(widget.animalId)).asData?.value;
    final recordsAsync = ref.watch(animalMilkRecordsProvider(widget.animalId));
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
            child: Column(
              children: [
                Expanded(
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
                                  context.go(
                                    AppRoutes.animalProfilePath(
                                      widget.animalId,
                                    ),
                                  );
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
                            child: Text(
                              'Milk history',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      if (animal != null) ...[
                        AppCard(
                          child: Row(
                            children: [
                              Text(
                                animal.species.emoji,
                                style: const TextStyle(fontSize: 24),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      animal.tag,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      '${animal.breed} ${animal.speciesDisplayLabel}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Range chips (23 Animal Milk History.pdf)
                      Row(
                        children: [
                          for (final r in [
                            (_HistoryRange.days7, '7 days'),
                            (_HistoryRange.days30, '30 days'),
                            (_HistoryRange.all, 'All records'),
                          ]) ...[
                            Expanded(
                              child: Material(
                                color: _range == r.$1
                                    ? AppColors.primary
                                    : AppColors.surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                  side: BorderSide(
                                    color: _range == r.$1
                                        ? AppColors.primary
                                        : AppColors.border,
                                  ),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () => setState(() => _range = r.$1),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 9,
                                    ),
                                    child: Text(
                                      r.$2,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: _range == r.$1
                                            ? AppColors.surface
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (r.$1 != _HistoryRange.all)
                              const SizedBox(width: 8),
                          ],
                        ],
                      ),
                      const SizedBox(height: 14),

                      recordsAsync.when(
                        loading: () => const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: CircularProgressIndicator(),
                          ),
                        ),
                        error: (_, _) => const AppCard(
                          child: Text('Could not load milk history.'),
                        ),
                        data: (records) {
                          final analytics = computeMilkAnalytics(records);
                          final now = DateTime.now();
                          final today = DateTime(now.year, now.month, now.day);
                          final filtered = records.where((r) {
                            if (_range == _HistoryRange.all) return true;
                            final d = parseIsoDate(r.localDate);
                            if (d == null) return false;
                            final days = _range == _HistoryRange.days7 ? 6 : 29;
                            return !d.isBefore(
                              today.subtract(Duration(days: days)),
                            );
                          }).toList();

                          // Group by date: Morning / Evening / Total table
                          final byDate = <String, ({int m, int e, int t})>{};
                          for (final r in filtered) {
                            final prev =
                                byDate[r.localDate] ?? (m: 0, e: 0, t: 0);
                            byDate[r.localDate] = (
                              m:
                                  prev.m +
                                  (r.session == MilkingSession.morning
                                      ? r.volumeMl
                                      : 0),
                              e:
                                  prev.e +
                                  (r.session == MilkingSession.evening
                                      ? r.volumeMl
                                      : 0),
                              t: prev.t + r.volumeMl,
                            );
                          }
                          final dates = byDate.keys.toList()
                            ..sort((a, b) => b.compareTo(a));
                          final maxMl = analytics.last7Days.fold<int>(
                            0,
                            (m, d) => math.max(m, d.totalMl),
                          );

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Daily yield ($unit · last 7 days)',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      height: 112,
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          for (
                                            var i = 0;
                                            i < analytics.last7Days.length;
                                            i++
                                          )
                                            Expanded(
                                              child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.end,
                                                children: [
                                                  Text(
                                                    formatMlValue(
                                                      analytics
                                                          .last7Days[i]
                                                          .totalMl,
                                                    ),
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: AppColors
                                                          .textSecondary,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Container(
                                                    width: 22,
                                                    height: maxMl <= 0
                                                        ? 6
                                                        : math.max(
                                                            6,
                                                            (analytics
                                                                        .last7Days[i]
                                                                        .totalMl /
                                                                    maxMl) *
                                                                60,
                                                          ),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          i ==
                                                                  analytics
                                                                          .last7Days
                                                                          .length -
                                                                      1 &&
                                                              analytics
                                                                      .last7Days[i]
                                                                      .totalMl >
                                                                  0
                                                          ? AppColors.primary
                                                          : analytics
                                                                    .last7Days[i]
                                                                    .totalMl >
                                                                0
                                                          ? const Color(
                                                              0xFF60A5FA,
                                                            )
                                                          : AppColors.border,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            6,
                                                          ),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    _shortWeekdays[analytics
                                                            .last7Days[i]
                                                            .date
                                                            .weekday -
                                                        1],
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: AppColors
                                                          .textSecondary,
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

                              if (dates.isEmpty)
                                const AppCard(
                                  child: Text(
                                    'No milk records in this period yet.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                )
                              else
                                AppCard(
                                  child: Column(
                                    children: [
                                      const Row(
                                        children: [
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                              'Date',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              'Morning',
                                              textAlign: TextAlign.end,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              'Evening',
                                              textAlign: TextAlign.end,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              'Total',
                                              textAlign: TextAlign.end,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const Divider(
                                        height: 18,
                                        color: AppColors.border,
                                      ),
                                      for (final d in dates) ...[
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 6,
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                flex: 2,
                                                child: Text(
                                                  formatDisplayIsoDate(d),
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                child: Text(
                                                  formatMlValue(byDate[d]!.m),
                                                  textAlign: TextAlign.end,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                child: Text(
                                                  formatMlValue(byDate[d]!.e),
                                                  textAlign: TextAlign.end,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                child: Text(
                                                  formatMlValue(byDate[d]!.t),
                                                  textAlign: TextAlign.end,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors.primary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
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

                if (animal != null && isMilkEligibleAnimal(animal))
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
                      label: '+ Add milk for ${animal.tag}',
                      onPressed: () => context.push(
                        '${AppRoutes.addMilk}?animalId=${animal.id}',
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
