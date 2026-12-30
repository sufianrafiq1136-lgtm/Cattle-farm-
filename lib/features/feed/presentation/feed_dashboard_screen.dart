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

class FeedDashboardScreen extends ConsumerWidget {
  const FeedDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final farm = ref.watch(activeFarmProvider);
    final summaryAsync = ref.watch(feedDashboardSummaryProvider);
    final currency = farm?.currency ?? 'PKR';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                ref.invalidate(farmFeedItemsProvider);
                ref.invalidate(farmFeedTransactionsProvider);
                await Future.wait([
                  ref.read(farmFeedItemsProvider.future),
                  ref.read(farmFeedTransactionsProvider.future),
                ]);
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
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
                              context.go(AppRoutes.dashboard);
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
                              'Feed',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const Text(
                              'Stock and feeding',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Material(
                        color: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: InkWell(
                          key: const Key('feed-analytics-icon-button'),
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => context.push(AppRoutes.feedAnalytics),
                          child: const SizedBox(
                            width: 40,
                            height: 40,
                            child: Icon(
                              Icons.bar_chart_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  summaryAsync.when(
                    loading: () => const _FeedDashboardSkeleton(),
                    error: (error, _) => AppCard(
                      child: Column(
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            size: 36,
                            color: AppColors.danger,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Could not load feed data',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppFailure.from(error).message,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          AppButton(
                            label: 'Try again',
                            onPressed: () {
                              ref.invalidate(farmFeedItemsProvider);
                              ref.invalidate(farmFeedTransactionsProvider);
                            },
                          ),
                        ],
                      ),
                    ),
                    data: (summary) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Dark-navy Hero Card (Figma 47 Feed Dashboard)
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: AppColors.textPrimary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Stock value',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFFB6C5DE),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                formatFeedMoney(
                                  currency,
                                  summary.totalStockValueMinor,
                                ),
                                style: const TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.surface,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${summary.activeItemCount} feed ${summary.activeItemCount == 1 ? 'item' : 'items'} · ${formatFeedQuantityValue(summary.totalAvailableStockMilli)} total units',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFFB6C5DE),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: _HeroStat(
                                      label: 'Low stock',
                                      value:
                                          '${summary.alertCount} ${summary.alertCount == 1 ? 'item' : 'items'}',
                                    ),
                                  ),
                                  Expanded(
                                    child: _HeroStat(
                                      label: 'Fed today',
                                      value: summary.todayConsumptionMilli > 0
                                          ? '${formatFeedQuantityValue(summary.todayConsumptionMilli)} u'
                                          : '0',
                                    ),
                                  ),
                                  Expanded(
                                    child: _HeroStat(
                                      label: 'Month cost',
                                      value: formatFeedMoney(
                                        currency,
                                        summary.monthlyPurchaseCostMinor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Low-stock & Out-of-stock alert banners
                        if (summary.allAlertItems.isNotEmpty) ...[
                          Container(
                            key: const Key('feed-low-stock-banner'),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFFFECACA),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (
                                  var i = 0;
                                  i < summary.allAlertItems.take(3).length;
                                  i++
                                ) ...[
                                  if (i > 0) const SizedBox(height: 6),
                                  _AlertLine(item: summary.allAlertItems[i]),
                                ],
                                if (summary.allAlertItems.length > 3) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    '+${summary.allAlertItems.length - 3} more low-stock items',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.danger,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],

                        // Primary Action Tiles: Buy feed & Record feeding
                        Row(
                          children: [
                            Expanded(
                              child: _FeedActionCard(
                                key: const Key('feed-buy-action'),
                                icon: Icons.inventory_2_outlined,
                                title: 'Buy feed',
                                subtitle: 'Adds to stock',
                                onTap: () =>
                                    context.push(AppRoutes.feedPurchase),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _FeedActionCard(
                                key: const Key('feed-consume-action'),
                                icon: Icons.eco_outlined,
                                title: 'Record feeding',
                                subtitle: 'Uses stock',
                                onTap: () =>
                                    context.push(AppRoutes.feedConsume),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Quick monthly consumption summary strip
                        Row(
                          children: [
                            Expanded(
                              child: _MiniMetricCard(
                                label: 'Month fed',
                                value:
                                    '${formatFeedQuantityValue(summary.monthlyConsumptionMilli)} units',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _MiniMetricCard(
                                label: 'Out of stock',
                                value: '${summary.outOfStockItems.length}',
                                valueColor: summary.outOfStockItems.isNotEmpty
                                    ? AppColors.danger
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Stock & Management Navigation Section
                        const Text(
                          'Stock & Operations',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _FeedNavTile(
                          key: const Key('feed-nav-inventory'),
                          icon: Icons.inventory_2_outlined,
                          title: 'Feed inventory',
                          subtitle: 'Quantities, thresholds & unit costs',
                          onTap: () => context.push(AppRoutes.feedInventory),
                        ),
                        const SizedBox(height: 10),
                        _FeedNavTile(
                          key: const Key('feed-nav-adjust'),
                          icon: Icons.tune_rounded,
                          title: 'Stock adjustment',
                          subtitle: 'Opening stock, wastage, spoilage & fixes',
                          onTap: () => context.push(AppRoutes.feedAdjust),
                        ),
                        const SizedBox(height: 10),
                        _FeedNavTile(
                          key: const Key('feed-nav-analytics'),
                          icon: Icons.receipt_long_outlined,
                          title: 'History & analytics',
                          subtitle: 'Purchases, consumption & cost reports',
                          onTap: () => context.push(AppRoutes.feedAnalytics),
                        ),
                        const SizedBox(height: 18),

                        // Recent Feed Transactions
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'Recent transactions',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            if (summary.recentTransactions.isNotEmpty)
                              TextButton(
                                onPressed: () =>
                                    context.push(AppRoutes.feedAnalytics),
                                child: const Text('See all'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (summary.recentTransactions.isEmpty)
                          AppCard(
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.eco_outlined,
                                  size: 36,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'No feed transactions yet',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Add a feed item, then record purchases or daily feedings to track stock automatically.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                AppButton(
                                  key: const Key('feed-empty-add-item-button'),
                                  label: 'Add feed item',
                                  onPressed: () =>
                                      context.push(AppRoutes.addFeedItem),
                                ),
                              ],
                            ),
                          )
                        else
                          for (final tx in summary.recentTransactions.take(
                            5,
                          )) ...[
                            _TransactionRow(tx: tx, currency: currency),
                            const SizedBox(height: 8),
                          ],
                      ],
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
        style: const TextStyle(fontSize: 11.5, color: Color(0xFFB6C5DE)),
      ),
      const SizedBox(height: 3),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.surface,
        ),
      ),
    ],
  );
}

class _AlertLine extends StatelessWidget {
  const _AlertLine({required this.item});
  final FeedItem item;

  @override
  Widget build(BuildContext context) {
    final isOut = item.stockLevel == FeedStockLevel.outOfStock;
    return Row(
      children: [
        Icon(
          isOut ? Icons.error_outline_rounded : Icons.warning_amber_rounded,
          size: 18,
          color: AppColors.danger,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            isOut
                ? '${item.name} is out of stock (0 ${item.unit.shortLabel})'
                : '${item.name} is low: ${formatFeedQuantity(item.currentStockMilli, item.unit)} left',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF991B1B),
            ),
          ),
        ),
      ],
    );
  }
}

class _FeedActionCard extends StatelessWidget {
  const _FeedActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: AppColors.border),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.surface, size: 22),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MiniMetricCard extends StatelessWidget {
  const _MiniMetricCard({
    required this.label,
    required this.value,
    this.valueColor = AppColors.textPrimary,
  });
  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    ),
  );
}

class _FeedNavTile extends StatelessWidget {
  const _FeedNavTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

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
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.informationSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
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

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.tx, required this.currency});
  final FeedTransaction tx;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final isPositive = tx.quantityDeltaMilli > 0;
    final sign = isPositive ? '+' : '';
    final color = switch (tx.type) {
      FeedTransactionType.purchase => AppColors.success,
      FeedTransactionType.consumption => AppColors.primary,
      FeedTransactionType.adjustment => AppColors.warning,
    };

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              switch (tx.type) {
                FeedTransactionType.purchase => Icons.add_shopping_cart_rounded,
                FeedTransactionType.consumption => Icons.eco_outlined,
                FeedTransactionType.adjustment => Icons.tune_rounded,
              },
              color: color,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.feedItemName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${tx.type.label} · ${formatDisplayIsoDate(tx.localDate)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$sign${formatFeedQuantity(tx.quantityDeltaMilli, tx.unit)}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isPositive ? AppColors.success : AppColors.textPrimary,
                ),
              ),
              if (tx.totalPriceMinor != null && tx.totalPriceMinor! > 0)
                Text(
                  formatFeedMoney(currency, tx.totalPriceMinor!),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeedDashboardSkeleton extends StatelessWidget {
  const _FeedDashboardSkeleton();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        height: 168,
        decoration: BoxDecoration(
          color: const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: Container(
              height: 110,
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              height: 110,
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
        ],
      ),
    ],
  );
}
