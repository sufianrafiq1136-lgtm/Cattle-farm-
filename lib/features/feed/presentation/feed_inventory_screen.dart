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
import '../application/feed_providers.dart';
import '../domain/feed_models.dart';
import 'add_edit_feed_item_screen.dart';

enum _InventoryFilter {
  all,
  lowStock,
  fodder,
  concentrate,
  supplement,
  archived,
}

class FeedInventoryScreen extends ConsumerStatefulWidget {
  const FeedInventoryScreen({super.key});

  @override
  ConsumerState<FeedInventoryScreen> createState() =>
      _FeedInventoryScreenState();
}

class _FeedInventoryScreenState extends ConsumerState<FeedInventoryScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  _InventoryFilter _filter = _InventoryFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<FeedItem> _applyFilters(List<FeedItem> items) {
    final q = _query.trim().toLowerCase();
    return items
        .where((item) {
          if (_filter == _InventoryFilter.archived) {
            if (item.isActive) return false;
          } else {
            if (!item.isActive) return false;
          }
          if (_filter == _InventoryFilter.lowStock && !item.isLowOrOutOfStock) {
            return false;
          }
          if (_filter == _InventoryFilter.fodder &&
              item.category != FeedCategory.greenFodder &&
              item.category != FeedCategory.dryFodder &&
              item.category != FeedCategory.silage) {
            return false;
          }
          if (_filter == _InventoryFilter.concentrate &&
              item.category != FeedCategory.concentrate &&
              item.category != FeedCategory.wanda) {
            return false;
          }
          if (_filter == _InventoryFilter.supplement &&
              item.category != FeedCategory.mineralMixture &&
              item.category != FeedCategory.custom) {
            return false;
          }
          if (q.isNotEmpty) {
            final matchName = item.name.toLowerCase().contains(q);
            final matchSupplier =
                item.supplier?.toLowerCase().contains(q) ?? false;
            final matchCat = item.categoryDisplayLabel.toLowerCase().contains(
              q,
            );
            if (!matchName && !matchSupplier && !matchCat) return false;
          }
          return true;
        })
        .toList(growable: false);
  }

  Future<void> _confirmArchive(FeedItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Archive feed item?'),
        content: Text(
          'Archive "${item.name}"? Past purchase and feeding history will remain preserved, and the item will no longer appear in active stock.',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm-archive-feed-button'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.destructiveAction,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final ok = await ref
        .read(feedActionsProvider.notifier)
        .archiveFeedItem(item);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok ? 'Archived "${item.name}".' : 'Could not archive feed item.',
          ),
        ),
      );
  }

  void _openItemDetails(FeedItem item, String currency) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  _StockStatusBadge(level: item.stockLevel),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${item.categoryDisplayLabel} · ${item.feedType}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              const Divider(color: AppColors.border),
              const SizedBox(height: 10),
              _DetailRow(
                'Current stock',
                formatFeedQuantity(item.currentStockMilli, item.unit),
              ),
              const SizedBox(height: 6),
              _DetailRow(
                'Minimum threshold',
                formatFeedQuantity(item.minStockThresholdMilli, item.unit),
              ),
              const SizedBox(height: 6),
              _DetailRow(
                'Unit purchase cost',
                '${formatFeedMoney(currency, item.unitPurchaseCostMinor)}/${item.unit.shortLabel}',
              ),
              const SizedBox(height: 6),
              _DetailRow(
                'Estimated stock value',
                formatFeedMoney(currency, item.stockValueMinor),
              ),
              if (item.supplier != null && item.supplier!.isNotEmpty) ...[
                const SizedBox(height: 6),
                _DetailRow('Supplier', item.supplier!),
              ],
              if (item.notes != null && item.notes!.isNotEmpty) ...[
                const SizedBox(height: 6),
                _DetailRow('Notes', item.notes!),
              ],
              const SizedBox(height: 16),
              if (item.isActive) ...[
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Buy stock',
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          context.push(
                            '${AppRoutes.feedPurchase}?itemId=${item.id}',
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppButton(
                        label: 'Record feeding',
                        variant: AppButtonVariant.secondary,
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          context.push(
                            '${AppRoutes.feedConsume}?itemId=${item.id}',
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('feed-detail-edit-button'),
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  AddEditFeedItemScreen(editingItem: item),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('feed-detail-archive-button'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                        ),
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          _confirmArchive(item);
                        },
                        icon: const Icon(Icons.archive_outlined, size: 18),
                        label: const Text('Archive'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final farm = ref.watch(activeFarmProvider);
    final itemsAsync = ref.watch(farmFeedItemsProvider);
    final currency = farm?.currency ?? 'PKR';

    final allItems = itemsAsync.asData?.value ?? const <FeedItem>[];
    final totalValue = allItems
        .where((i) => i.isActive)
        .fold<int>(0, (acc, i) => acc + i.stockValueMinor);
    final filtered = _applyFilters(allItems);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.xs,
                  ),
                  child: Row(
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
                              'Feed inventory',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            Text(
                              'Value ${formatFeedMoney(currency, totalValue)}',
                              style: const TextStyle(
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
                          key: const Key('feed-add-item-button'),
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => context.push(AppRoutes.addFeedItem),
                          child: const SizedBox(
                            width: 40,
                            height: 40,
                            child: Icon(
                              Icons.add_rounded,
                              color: AppColors.primary,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Search & Filter Chips
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.xs,
                  ),
                  child: TextField(
                    key: const Key('feed-inventory-search'),
                    controller: _searchController,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Search feed or supplier...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      filled: true,
                      fillColor: AppColors.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 42,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    children: [
                      for (final f in _InventoryFilter.values) ...[
                        ChoiceChip(
                          key: Key('feed-filter-${f.name}'),
                          label: Text(switch (f) {
                            _InventoryFilter.all => 'All',
                            _InventoryFilter.lowStock => 'Low stock',
                            _InventoryFilter.fodder => 'Fodder',
                            _InventoryFilter.concentrate => 'Concentrate',
                            _InventoryFilter.supplement => 'Supplement',
                            _InventoryFilter.archived => 'Archived',
                          }),
                          selected: _filter == f,
                          onSelected: (_) => setState(() => _filter = f),
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: _filter == f
                                ? AppColors.surface
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 6),

                // Inventory List
                Expanded(
                  child: itemsAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (err, _) => Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: AppCard(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(AppFailure.from(err).message),
                            const SizedBox(height: 10),
                            AppButton(
                              label: 'Retry',
                              onPressed: () =>
                                  ref.invalidate(farmFeedItemsProvider),
                            ),
                          ],
                        ),
                      ),
                    ),
                    data: (_) => filtered.isEmpty
                        ? ListView(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            children: [
                              AppCard(
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.inventory_2_outlined,
                                      size: 36,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      allItems.isEmpty
                                          ? 'No feed items yet'
                                          : 'No matching feed items',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      allItems.isEmpty
                                          ? 'Add green fodder, wanda, silage, or mineral mixes to begin tracking inventory.'
                                          : 'Try clearing your search or switching filter tabs.',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    if (allItems.isEmpty) ...[
                                      const SizedBox(height: 12),
                                      AppButton(
                                        label: 'Add feed item',
                                        onPressed: () =>
                                            context.push(AppRoutes.addFeedItem),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          )
                        : RefreshIndicator(
                            onRefresh: () async {
                              ref.invalidate(farmFeedItemsProvider);
                              await ref.read(farmFeedItemsProvider.future);
                            },
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                4,
                                AppSpacing.lg,
                                AppSpacing.lg,
                              ),
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final item = filtered[index];
                                return Material(
                                  color: AppColors.surface,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    side: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                  ),
                                  child: InkWell(
                                    key: Key('feed-item-card-${item.id}'),
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () =>
                                        _openItemDetails(item, currency),
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 42,
                                            height: 42,
                                            decoration: BoxDecoration(
                                              color:
                                                  AppColors.informationSurface,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Icon(
                                              item.category ==
                                                      FeedCategory
                                                          .mineralMixture
                                                  ? Icons.inventory_2_outlined
                                                  : Icons.eco_outlined,
                                              color: AppColors.primary,
                                              size: 20,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.name,
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w700,
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  '${formatFeedMoney(currency, item.unitPurchaseCostMinor)}/${item.unit.shortLabel} · ${formatFeedMoney(currency, item.stockValueMinor)}',
                                                  style: const TextStyle(
                                                    fontSize: 12.5,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                formatFeedQuantity(
                                                  item.currentStockMilli,
                                                  item.unit,
                                                ),
                                                style: const TextStyle(
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              _StockStatusBadge(
                                                level: item.stockLevel,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                  ),
                ),

                // Sticky Bottom CTA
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
                    key: const Key('feed-inventory-buy-button'),
                    label: 'Buy feed (add stock)',
                    onPressed: () => context.push(AppRoutes.feedPurchase),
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

class _StockStatusBadge extends StatelessWidget {
  const _StockStatusBadge({required this.level});
  final FeedStockLevel level;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (level) {
      FeedStockLevel.inStock => ('In stock', AppColors.success),
      FeedStockLevel.lowStock => ('Low stock', AppColors.danger),
      FeedStockLevel.outOfStock => ('Out of stock', AppColors.danger),
    };
    return Text(
      label,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
      ),
      Flexible(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    ],
  );
}
