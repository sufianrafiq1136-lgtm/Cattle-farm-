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
import '../application/feed_providers.dart';
import '../domain/feed_models.dart';

class FeedHistoryAnalyticsScreen extends ConsumerStatefulWidget {
  const FeedHistoryAnalyticsScreen({super.key});

  @override
  ConsumerState<FeedHistoryAnalyticsScreen> createState() =>
      _FeedHistoryAnalyticsScreenState();
}

class _FeedHistoryAnalyticsScreenState
    extends ConsumerState<FeedHistoryAnalyticsScreen> {
  static const _shortWeekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  FeedTransactionType? _typeFilter;
  String? _itemIdFilter;
  DateTimeRange? _dateRange;

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: today,
      initialDateRange:
          _dateRange ??
          DateTimeRange(
            start: today.subtract(const Duration(days: 29)),
            end: today,
          ),
    );
    if (picked != null && mounted) {
      setState(() => _dateRange = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final farm = ref.watch(activeFarmProvider);
    final summaryAsync = ref.watch(feedDashboardSummaryProvider);
    final itemsAsync = ref.watch(farmFeedItemsProvider);
    final txsAsync = ref.watch(farmFeedTransactionsProvider);
    final currency = farm?.currency ?? 'PKR';

    final allItems = itemsAsync.asData?.value ?? const <FeedItem>[];
    final allTxs = txsAsync.asData?.value ?? const <FeedTransaction>[];

    final filteredTxs = allTxs
        .where((tx) {
          if (_typeFilter != null && tx.type != _typeFilter) return false;
          if (_itemIdFilter != null && tx.feedItemId != _itemIdFilter) {
            return false;
          }
          if (_dateRange != null) {
            final d = parseIsoDate(tx.localDate);
            if (d == null) return false;
            final s = DateTime(
              _dateRange!.start.year,
              _dateRange!.start.month,
              _dateRange!.start.day,
            );
            final e = DateTime(
              _dateRange!.end.year,
              _dateRange!.end.month,
              _dateRange!.end.day,
            );
            if (d.isBefore(s) || d.isAfter(e)) return false;
          }
          return true;
        })
        .toList(growable: false);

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
                            context.go(AppRoutes.feed);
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
                            'Feed history & analytics',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const Text(
                            'Consumption, purchases & audit ledger',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                summaryAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (err, _) => AppCard(
                    child: Column(
                      children: [
                        Text(AppFailure.from(err).message),
                        const SizedBox(height: 10),
                        AppButton(
                          label: 'Retry',
                          onPressed: () {
                            ref.invalidate(farmFeedItemsProvider);
                            ref.invalidate(farmFeedTransactionsProvider);
                          },
                        ),
                      ],
                    ),
                  ),
                  data: (summary) {
                    final maxConsumed = summary.last7Days.fold<int>(
                      0,
                      (m, d) => math.max(m, d.consumedMilli),
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Monthly KPI Row
                        Row(
                          children: [
                            Expanded(
                              child: _AnalyticsKpi(
                                label: 'Month fed',
                                value:
                                    '${formatFeedQuantityValue(summary.monthlyConsumptionMilli)} units',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _AnalyticsKpi(
                                label: 'Month feed cost',
                                value: formatFeedMoney(
                                  currency,
                                  summary.monthlyPurchaseCostMinor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // 7-day Consumption Chart
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.textPrimary,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Daily consumption (last 7 days)',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.surface,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  for (final b in summary.last7Days)
                                    Expanded(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          Text(
                                            formatFeedQuantityValue(
                                              b.consumedMilli,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color: Color(0xFFB6C5DE),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Container(
                                            width: 20,
                                            height: maxConsumed <= 0
                                                ? 6
                                                : math.max(
                                                    6,
                                                    (b.consumedMilli /
                                                            maxConsumed) *
                                                        50,
                                                  ),
                                            decoration: BoxDecoration(
                                              color: b.consumedMilli > 0
                                                  ? const Color(0xFF60A5FA)
                                                  : const Color(0xFF2B3F5E),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            _shortWeekdays[b.date.weekday - 1],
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
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Feed-wise 30-day Report
                        if (summary.itemReports.isNotEmpty) ...[
                          const Text(
                            'Feed-wise report (30 days)',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final r in summary.itemReports.take(6)) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          r.item.name,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Bought ${formatFeedQuantity(r.purchasedMilli30d, r.item.unit)} · Used ${formatFeedQuantity(r.consumedMilli30d, r.item.unit)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    formatFeedMoney(
                                      currency,
                                      r.purchaseCostMinor30d,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          const SizedBox(height: 10),
                        ],

                        // History Filters
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'Transaction history',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _pickRange,
                              icon: const Icon(
                                Icons.date_range_rounded,
                                size: 16,
                              ),
                              label: Text(
                                _dateRange == null
                                    ? 'Date range'
                                    : '${_dateRange!.start.day}/${_dateRange!.start.month}–${_dateRange!.end.day}/${_dateRange!.end.month}',
                              ),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            ChoiceChip(
                              label: const Text('All'),
                              selected: _typeFilter == null,
                              onSelected: (_) =>
                                  setState(() => _typeFilter = null),
                              selectedColor: AppColors.primary,
                              labelStyle: TextStyle(
                                color: _typeFilter == null
                                    ? AppColors.surface
                                    : AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                            for (final t in FeedTransactionType.values)
                              ChoiceChip(
                                key: Key('history-filter-${t.value}'),
                                label: Text(t.label),
                                selected: _typeFilter == t,
                                onSelected: (_) =>
                                    setState(() => _typeFilter = t),
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color: _typeFilter == t
                                      ? AppColors.surface
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            if (_dateRange != null || _itemIdFilter != null)
                              ActionChip(
                                label: const Text('Clear'),
                                onPressed: () => setState(() {
                                  _dateRange = null;
                                  _itemIdFilter = null;
                                }),
                              ),
                          ],
                        ),
                        if (allItems.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String?>(
                            isExpanded: true,
                            initialValue: _itemIdFilter,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppColors.surface,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                            ),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('All feed items'),
                              ),
                              for (final i in allItems)
                                DropdownMenuItem<String?>(
                                  value: i.id,
                                  child: Text(i.name),
                                ),
                            ],
                            onChanged: (v) => setState(() => _itemIdFilter = v),
                          ),
                        ],
                        const SizedBox(height: 12),

                        if (filteredTxs.isEmpty)
                          const AppCard(
                            child: Text(
                              'No matching feed transactions in this range.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          )
                        else
                          for (final tx in filteredTxs) ...[
                            _LedgerCard(tx: tx, currency: currency),
                            const SizedBox(height: 8),
                          ],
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

class _AnalyticsKpi extends StatelessWidget {
  const _AnalyticsKpi({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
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
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
      ],
    ),
  );
}

class _LedgerCard extends StatelessWidget {
  const _LedgerCard({required this.tx, required this.currency});
  final FeedTransaction tx;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final isPos = tx.quantityDeltaMilli > 0;
    final sign = isPos ? '+' : '';
    final detailLine = switch (tx.type) {
      FeedTransactionType.purchase =>
        '${tx.paymentMethod?.label ?? 'Purchase'}${tx.supplier != null ? ' · ${tx.supplier}' : ''}',
      FeedTransactionType.consumption =>
        '${tx.feedingSession?.label ?? 'Feeding'}${tx.animalTag != null ? ' · Tag ${tx.animalTag}' : (tx.targetGroup != null ? ' · ${tx.targetGroup}' : '')}',
      FeedTransactionType.adjustment =>
        '${tx.adjustmentType?.label ?? 'Adjustment'}: ${tx.reason ?? ''}',
    };

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${tx.feedItemName} · ${tx.type.label}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                '$sign${formatFeedQuantity(tx.quantityDeltaMilli, tx.unit)}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isPos ? AppColors.success : AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${formatDisplayIsoDate(tx.localDate)} · $detailLine',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Stock: ${formatFeedQuantity(tx.stockBeforeMilli, tx.unit)} → ${formatFeedQuantity(tx.stockAfterMilli, tx.unit)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              if (tx.totalPriceMinor != null && tx.totalPriceMinor! > 0) ...[
                const SizedBox(width: 8),
                Text(
                  formatFeedMoney(currency, tx.totalPriceMinor!),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
