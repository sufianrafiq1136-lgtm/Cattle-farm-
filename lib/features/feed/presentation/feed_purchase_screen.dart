import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../farms/application/farm_providers.dart';
import '../../herd/domain/animal.dart';
import '../application/feed_providers.dart';
import '../domain/feed_models.dart';

class FeedPurchaseScreen extends ConsumerStatefulWidget {
  const FeedPurchaseScreen({super.key, this.preselectedItemId});

  final String? preselectedItemId;

  @override
  ConsumerState<FeedPurchaseScreen> createState() => _FeedPurchaseScreenState();
}

class _FeedPurchaseScreenState extends ConsumerState<FeedPurchaseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _qtyController = TextEditingController();
  final _unitPriceController = TextEditingController();
  final _totalPriceController = TextEditingController();
  final _paidController = TextEditingController();
  final _supplierController = TextEditingController();
  final _notesController = TextEditingController();

  FeedItem? _selectedItem;
  DateTime _purchaseDate = DateTime.now();
  FeedPaymentMethod _paymentMethod = FeedPaymentMethod.cash;
  bool _initialized = false;
  bool _syncingPrice = false;
  String? _formError;

  @override
  void dispose() {
    _qtyController.dispose();
    _unitPriceController.dispose();
    _totalPriceController.dispose();
    _paidController.dispose();
    _supplierController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  void _recalcTotalFromUnit() {
    if (_syncingPrice) return;
    final qty = parseFeedQuantityMilli(_qtyController.text);
    final unitMinor = parseCurrencyMinor(_unitPriceController.text);
    if (qty != null && unitMinor != null) {
      _syncingPrice = true;
      final totalMinor = ((qty * unitMinor) / 1000).round();
      _totalPriceController.text = (totalMinor / 100).toStringAsFixed(
        totalMinor % 100 == 0 ? 0 : 2,
      );
      _syncingPrice = false;
    }
    setState(() {});
  }

  void _recalcUnitFromTotal() {
    if (_syncingPrice) return;
    final qty = parseFeedQuantityMilli(_qtyController.text);
    final totalMinor = parseCurrencyMinor(_totalPriceController.text);
    if (qty != null && qty > 0 && totalMinor != null) {
      _syncingPrice = true;
      final unitMinor = ((totalMinor * 1000) / qty).round();
      _unitPriceController.text = (unitMinor / 100).toStringAsFixed(
        unitMinor % 100 == 0 ? 0 : 2,
      );
      _syncingPrice = false;
    }
    setState(() {});
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _purchaseDate.isAfter(_today) ? _today : _purchaseDate,
      firstDate: DateTime(2020),
      lastDate: _today,
    );
    if (picked != null && mounted) {
      setState(
        () => _purchaseDate = DateTime(picked.year, picked.month, picked.day),
      );
    }
  }

  Future<void> _submit() async {
    setState(() => _formError = null);
    if (_selectedItem == null) {
      setState(() => _formError = 'Select a feed item first.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final qtyMilli = parseFeedQuantityMilli(_qtyController.text);
    final unitMinor = parseCurrencyMinor(_unitPriceController.text);
    final totalMinor = parseCurrencyMinor(_totalPriceController.text);
    final paidMinor = _paidController.text.trim().isEmpty
        ? (totalMinor ?? 0)
        : parseCurrencyMinor(_paidController.text);

    if (qtyMilli == null ||
        unitMinor == null ||
        totalMinor == null ||
        paidMinor == null) {
      setState(() => _formError = 'Enter valid quantity and price amounts.');
      return;
    }
    if (paidMinor > totalMinor) {
      setState(() => _formError = 'Paid amount cannot exceed total price.');
      return;
    }

    final input = FeedPurchaseInput(
      feedItemId: _selectedItem!.id,
      localDate: formatIsoDate(_purchaseDate),
      quantityMilli: qtyMilli,
      unitPriceMinor: unitMinor,
      totalPriceMinor: totalMinor,
      paidAmountMinor: paidMinor,
      paymentMethod: _paymentMethod,
      supplier: _supplierController.text.trim().isEmpty
          ? null
          : _supplierController.text.trim(),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );

    final tx = await ref
        .read(feedActionsProvider.notifier)
        .recordPurchase(input);
    if (!mounted) return;
    if (tx != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Added ${formatFeedQuantity(tx.quantityAbsMilli, tx.unit)} of ${tx.feedItemName} to stock.',
            ),
          ),
        );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.feed);
      }
      return;
    }

    final err = ref.read(feedActionsProvider).error;
    setState(() {
      _formError = err is AppFailure
          ? err.message
          : 'Could not save feed purchase.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(farmFeedItemsProvider);
    final isSaving = ref.watch(feedActionsProvider).isLoading;
    final currency = ref.watch(activeFarmProvider)?.currency ?? 'PKR';

    final activeItems = (itemsAsync.asData?.value ?? const <FeedItem>[])
        .where((i) => i.isActive)
        .toList(growable: false);

    if (!_initialized && itemsAsync.hasValue && activeItems.isNotEmpty) {
      _initialized = true;
      _selectedItem = activeItems.firstWhere(
        (i) => i.id == widget.preselectedItemId,
        orElse: () => activeItems.first,
      );
      if (_selectedItem!.unitPurchaseCostMinor > 0) {
        _unitPriceController.text = (_selectedItem!.unitPurchaseCostMinor / 100)
            .toStringAsFixed(
              _selectedItem!.unitPurchaseCostMinor % 100 == 0 ? 0 : 2,
            );
      }
      if (_selectedItem!.supplier != null) {
        _supplierController.text = _selectedItem!.supplier!;
      }
    }

    final qtyMilli = parseFeedQuantityMilli(_qtyController.text) ?? 0;
    final totalMinor = parseCurrencyMinor(_totalPriceController.text) ?? 0;
    final paidMinor = _paidController.text.trim().isEmpty
        ? totalMinor
        : (parseCurrencyMinor(_paidController.text) ?? 0);
    final outstandingMinor = (totalMinor - paidMinor).clamp(0, totalMinor);
    final unitMinor = parseCurrencyMinor(_unitPriceController.text) ?? 0;
    final stockAfterMilli = (_selectedItem?.currentStockMilli ?? 0) + qtyMilli;

    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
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
                          onTap: isSaving
                              ? null
                              : () {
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
                              'Buy feed',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const Text(
                              'Adds to your stock',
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
                ),

                Expanded(
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.sm,
                        AppSpacing.lg,
                        AppSpacing.xl,
                      ),
                      children: [
                        if (_formError != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _formError!,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.danger,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],

                        const Text(
                          'Feed item',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          key: const Key('purchase-feed-item-dropdown'),
                          isExpanded: true,
                          initialValue: _selectedItem?.id,
                          decoration: _dropdownDecoration(),
                          hint: Text(
                            activeItems.isEmpty
                                ? 'Add a feed item first'
                                : 'Select feed item',
                            overflow: TextOverflow.ellipsis,
                          ),
                          items: [
                            for (final item in activeItems)
                              DropdownMenuItem(
                                value: item.id,
                                child: Text(
                                  '${item.name} (${formatFeedQuantity(item.currentStockMilli, item.unit)})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (id) {
                            if (id == null) return;
                            final found = activeItems.firstWhere(
                              (i) => i.id == id,
                            );
                            setState(() {
                              _selectedItem = found;
                              if (found.unitPurchaseCostMinor > 0) {
                                _unitPriceController.text =
                                    (found.unitPurchaseCostMinor / 100)
                                        .toStringAsFixed(
                                          found.unitPurchaseCostMinor % 100 == 0
                                              ? 0
                                              : 2,
                                        );
                              }
                              _supplierController.text = found.supplier ?? '';
                            });
                            _recalcTotalFromUnit();
                          },
                        ),
                        const SizedBox(height: 12),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: AppTextField(
                                key: const Key('purchase-quantity-field'),
                                label:
                                    'Quantity (${_selectedItem?.unit.shortLabel ?? 'kg'})',
                                hintText: 'e.g. 100',
                                controller: _qtyController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                onChanged: (_) => _recalcTotalFromUnit(),
                                validator: (v) =>
                                    parseFeedQuantityMilli(v ?? '') == null
                                    ? 'Enter qty > 0.'
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: AppTextField(
                                key: const Key('purchase-total-field'),
                                label: 'Total cost ($currency)',
                                hintText: 'e.g. 20000',
                                controller: _totalPriceController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                onChanged: (_) => _recalcUnitFromTotal(),
                                validator: (v) =>
                                    parseCurrencyMinor(v ?? '') == null
                                    ? 'Invalid total.'
                                    : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Dark-navy Unit Cost Preview Card (Figma 52 Purchase Feed Stock)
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
                                'Unit cost, calculated',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFFB6C5DE),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${formatFeedMoney(currency, unitMinor)}/${_selectedItem?.unit.shortLabel ?? 'kg'}',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.surface,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Stock after purchase: ${_selectedItem != null ? formatFeedQuantity(stockAfterMilli, _selectedItem!.unit) : '-'}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF93C5FD),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: AppTextField(
                                key: const Key('purchase-unit-price-field'),
                                label: 'Unit price ($currency)',
                                hintText: 'e.g. 200',
                                controller: _unitPriceController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                onChanged: (_) => _recalcTotalFromUnit(),
                                validator: (v) =>
                                    parseCurrencyMinor(v ?? '') == null
                                    ? 'Invalid price.'
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: AppTextField(
                                key: const Key('purchase-paid-field'),
                                label: 'Paid amount ($currency)',
                                hintText: 'Leave blank if full',
                                controller: _paidController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ],
                        ),
                        if (outstandingMinor > 0) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFFDE68A),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Outstanding balance',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF92400E),
                                  ),
                                ),
                                Text(
                                  formatFeedMoney(currency, outstandingMinor),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF92400E),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),

                        const Text(
                          'Payment method',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final pm in FeedPaymentMethod.values)
                              ChoiceChip(
                                label: Text(pm.label),
                                selected: _paymentMethod == pm,
                                onSelected: (_) =>
                                    setState(() => _paymentMethod = pm),
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color: _paymentMethod == pm
                                      ? AppColors.surface
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        AppTextField(
                          key: const Key('purchase-supplier-field'),
                          label: 'Supplier (optional)',
                          hintText: 'e.g. Al-Rehman Feeds',
                          controller: _supplierController,
                        ),
                        const SizedBox(height: 12),

                        const Text(
                          'Purchase date',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Material(
                          color: AppColors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: const BorderSide(color: AppColors.border),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: _pickDate,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.calendar_today_outlined,
                                    size: 16,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    formatDisplayIsoDate(
                                      formatIsoDate(_purchaseDate),
                                    ),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        AppTextField(
                          key: const Key('purchase-notes-field'),
                          label: 'Notes (optional)',
                          hintText: 'Invoice or delivery details',
                          controller: _notesController,
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                ),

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
                    key: const Key('purchase-save-button'),
                    label: 'Save purchase',
                    isLoading: isSaving,
                    onPressed: activeItems.isEmpty ? null : _submit,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _dropdownDecoration() => InputDecoration(
    filled: true,
    fillColor: AppColors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.border),
    ),
  );
}
