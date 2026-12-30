import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../herd/domain/animal.dart';
import '../application/feed_providers.dart';
import '../domain/feed_models.dart';

class FeedAdjustmentScreen extends ConsumerStatefulWidget {
  const FeedAdjustmentScreen({super.key, this.preselectedItemId});

  final String? preselectedItemId;

  @override
  ConsumerState<FeedAdjustmentScreen> createState() =>
      _FeedAdjustmentScreenState();
}

class _FeedAdjustmentScreenState extends ConsumerState<FeedAdjustmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _qtyController = TextEditingController();
  final _reasonController = TextEditingController();
  final _notesController = TextEditingController();

  FeedItem? _selectedItem;
  FeedAdjustmentType _adjustmentType = FeedAdjustmentType.correction;
  bool _isIncrease = false;
  DateTime _date = DateTime.now();
  bool _initialized = false;
  String? _formError;

  @override
  void dispose() {
    _qtyController.dispose();
    _reasonController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  bool get _effectiveIncrease => _adjustmentType.forcesIncrease ?? _isIncrease;

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(_today) ? _today : _date,
      firstDate: DateTime(2020),
      lastDate: _today,
    );
    if (picked != null && mounted) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _submit() async {
    setState(() => _formError = null);
    if (_selectedItem == null) {
      setState(() => _formError = 'Select a feed item.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final absMilli = parseFeedQuantityMilli(_qtyController.text);
    if (absMilli == null) {
      setState(() => _formError = 'Enter a valid adjustment quantity > 0.');
      return;
    }
    final deltaMilli = _effectiveIncrease ? absMilli : -absMilli;
    if (_selectedItem!.currentStockMilli + deltaMilli < 0) {
      setState(
        () => _formError =
            'Adjustment would result in negative stock. Available: ${formatFeedQuantity(_selectedItem!.currentStockMilli, _selectedItem!.unit)}.',
      );
      return;
    }

    final input = FeedAdjustmentInput(
      feedItemId: _selectedItem!.id,
      localDate: formatIsoDate(_date),
      adjustmentType: _adjustmentType,
      quantityDeltaMilli: deltaMilli,
      reason: _reasonController.text.trim(),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );

    final tx = await ref
        .read(feedActionsProvider.notifier)
        .recordAdjustment(input);
    if (!mounted) return;
    if (tx != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Adjusted ${tx.feedItemName} stock to ${formatFeedQuantity(tx.stockAfterMilli, tx.unit)}.',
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
          : 'Could not save stock adjustment.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(farmFeedItemsProvider);
    final isSaving = ref.watch(feedActionsProvider).isLoading;

    final activeItems = (itemsAsync.asData?.value ?? const <FeedItem>[])
        .where((i) => i.isActive)
        .toList(growable: false);

    if (!_initialized && itemsAsync.hasValue && activeItems.isNotEmpty) {
      _initialized = true;
      _selectedItem = activeItems.firstWhere(
        (i) => i.id == widget.preselectedItemId,
        orElse: () => activeItems.first,
      );
    }

    final absMilli = parseFeedQuantityMilli(_qtyController.text) ?? 0;
    final deltaMilli = _effectiveIncrease ? absMilli : -absMilli;
    final currentMilli = _selectedItem?.currentStockMilli ?? 0;
    final afterMilli = currentMilli + deltaMilli;
    final invalidNegative = afterMilli < 0;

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
                              'Stock adjustment',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const Text(
                              'Audited stock correction',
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
                          key: const Key('adjust-feed-item-dropdown'),
                          isExpanded: true,
                          initialValue: _selectedItem?.id,
                          decoration: _dropdownDecoration(),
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
                            setState(() {
                              _selectedItem = activeItems.firstWhere(
                                (i) => i.id == id,
                              );
                            });
                          },
                        ),
                        const SizedBox(height: 12),

                        const Text(
                          'Adjustment type',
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
                            for (final t in FeedAdjustmentType.values)
                              ChoiceChip(
                                key: Key('adjust-type-${t.value}'),
                                label: Text(t.label),
                                selected: _adjustmentType == t,
                                onSelected: (_) =>
                                    setState(() => _adjustmentType = t),
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color: _adjustmentType == t
                                      ? AppColors.surface
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                              ),
                          ],
                        ),
                        if (_adjustmentType.forcesIncrease == null) ...[
                          const SizedBox(height: 12),
                          const Text(
                            'Direction',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: ChoiceChip(
                                  key: const Key('adjust-dir-decrease'),
                                  label: const Center(
                                    child: Text('Decrease (-)'),
                                  ),
                                  selected: !_isIncrease,
                                  onSelected: (_) =>
                                      setState(() => _isIncrease = false),
                                  selectedColor: AppColors.primary,
                                  labelStyle: TextStyle(
                                    color: !_isIncrease
                                        ? AppColors.surface
                                        : AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ChoiceChip(
                                  key: const Key('adjust-dir-increase'),
                                  label: const Center(
                                    child: Text('Increase (+)'),
                                  ),
                                  selected: _isIncrease,
                                  onSelected: (_) =>
                                      setState(() => _isIncrease = true),
                                  selectedColor: AppColors.primary,
                                  labelStyle: TextStyle(
                                    color: _isIncrease
                                        ? AppColors.surface
                                        : AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),

                        AppTextField(
                          key: const Key('adjust-quantity-field'),
                          label:
                              'Adjustment quantity (${_selectedItem?.unit.shortLabel ?? 'kg'})',
                          hintText: 'e.g. 15',
                          controller: _qtyController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setState(() {}),
                          validator: (v) {
                            final parsed = parseFeedQuantityMilli(v ?? '');
                            if (parsed == null) return 'Enter quantity > 0.';
                            if (!_effectiveIncrease &&
                                _selectedItem != null &&
                                parsed > _selectedItem!.currentStockMilli) {
                              return 'Cannot reduce stock below zero.';
                            }
                            return null;
                          },
                        ),
                        if (_selectedItem != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: invalidNegative
                                  ? const Color(0xFFFEF2F2)
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: invalidNegative
                                    ? const Color(0xFFFECACA)
                                    : AppColors.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Stock after adjustment',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: invalidNegative
                                          ? AppColors.danger
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    invalidNegative
                                        ? 'Invalid (negative)'
                                        : '${formatFeedQuantity(currentMilli, _selectedItem!.unit)} → ${formatFeedQuantity(afterMilli, _selectedItem!.unit)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: invalidNegative
                                          ? AppColors.danger
                                          : AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),

                        AppTextField(
                          key: const Key('adjust-reason-field'),
                          label: 'Reason (required)',
                          hintText: 'e.g. Rain damage in storage shed',
                          controller: _reasonController,
                          validator: (v) => (v == null || v.trim().length < 3)
                              ? 'Enter a reason (at least 3 characters).'
                              : null,
                        ),
                        const SizedBox(height: 12),

                        const Text(
                          'Adjustment date',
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
                                    formatDisplayIsoDate(formatIsoDate(_date)),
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
                          key: const Key('adjust-notes-field'),
                          label: 'Additional notes (optional)',
                          hintText: 'Extra audit details',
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
                    key: const Key('adjust-save-button'),
                    label: 'Save adjustment',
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
