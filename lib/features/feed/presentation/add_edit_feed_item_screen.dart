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
import '../application/feed_providers.dart';
import '../domain/feed_models.dart';

class AddEditFeedItemScreen extends ConsumerStatefulWidget {
  const AddEditFeedItemScreen({super.key, this.editingItem});

  final FeedItem? editingItem;

  @override
  ConsumerState<AddEditFeedItemScreen> createState() =>
      _AddEditFeedItemScreenState();
}

class _AddEditFeedItemScreenState extends ConsumerState<AddEditFeedItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _customCategoryController = TextEditingController();
  final _typeController = TextEditingController();
  final _initialStockController = TextEditingController();
  final _minThresholdController = TextEditingController();
  final _unitCostController = TextEditingController();
  final _supplierController = TextEditingController();
  final _notesController = TextEditingController();

  FeedCategory _category = FeedCategory.wanda;
  FeedUnit _unit = FeedUnit.kg;
  String? _formError;

  bool get _isEdit => widget.editingItem != null;

  @override
  void initState() {
    super.initState();
    final edit = widget.editingItem;
    if (edit != null) {
      _nameController.text = edit.name;
      _category = edit.category;
      _customCategoryController.text = edit.customCategory ?? '';
      _typeController.text = edit.feedType;
      _unit = edit.unit;
      _initialStockController.text = formatFeedQuantityValue(
        edit.currentStockMilli,
      );
      _minThresholdController.text = formatFeedQuantityValue(
        edit.minStockThresholdMilli,
      );
      _unitCostController.text = (edit.unitPurchaseCostMinor / 100)
          .toStringAsFixed(edit.unitPurchaseCostMinor % 100 == 0 ? 0 : 2);
      _supplierController.text = edit.supplier ?? '';
      _notesController.text = edit.notes ?? '';
    } else {
      _typeController.text = _category.defaultType;
      _initialStockController.text = '0';
      _minThresholdController.text = '50';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _customCategoryController.dispose();
    _typeController.dispose();
    _initialStockController.dispose();
    _minThresholdController.dispose();
    _unitCostController.dispose();
    _supplierController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _formError = null);
    if (!_formKey.currentState!.validate()) return;

    final initialMilli = _isEdit
        ? widget.editingItem!.currentStockMilli
        : (parseFeedQuantityMilli(
                _initialStockController.text,
                allowZero: true,
              ) ??
              -1);
    final minMilli = parseFeedQuantityMilli(
      _minThresholdController.text,
      allowZero: true,
    );
    final costMinor = parseCurrencyMinor(
      _unitCostController.text,
      allowZero: true,
    );

    if (initialMilli < 0 || minMilli == null || costMinor == null) {
      setState(() => _formError = 'Enter valid non-negative numeric values.');
      return;
    }

    final input = FeedItemInput(
      name: _nameController.text.trim(),
      category: _category,
      customCategory: _category == FeedCategory.custom
          ? _customCategoryController.text.trim()
          : null,
      feedType: _typeController.text.trim(),
      unit: _unit,
      initialStockMilli: initialMilli,
      minStockThresholdMilli: minMilli,
      unitPurchaseCostMinor: costMinor,
      supplier: _supplierController.text.trim().isEmpty
          ? null
          : _supplierController.text.trim(),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );

    final notifier = ref.read(feedActionsProvider.notifier);
    final saved = _isEdit
        ? await notifier.updateFeedItem(
            existing: widget.editingItem!,
            input: input,
          )
        : await notifier.createFeedItem(input);

    if (!mounted) return;
    if (saved != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _isEdit
                  ? 'Updated "${saved.name}".'
                  : 'Added "${saved.name}" to feed inventory.',
            ),
          ),
        );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.feedInventory);
      }
      return;
    }

    final err = ref.read(feedActionsProvider).error;
    setState(() {
      _formError = err is AppFailure
          ? err.message
          : 'Could not save feed item. Please try again.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(feedActionsProvider).isLoading;
    final currency = ref.watch(activeFarmProvider)?.currency ?? 'PKR';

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
                                    context.go(AppRoutes.feedInventory);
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
                          _isEdit ? 'Edit feed item' : 'Add feed item',
                          style: Theme.of(context).textTheme.headlineSmall,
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

                        AppTextField(
                          key: const Key('feed-name-field'),
                          label: 'Feed name',
                          hintText: 'e.g. Cattle Wanda, Green Berseem',
                          controller: _nameController,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Enter a feed name.'
                              : null,
                        ),
                        const SizedBox(height: 12),

                        const _FieldLabel('Category'),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<FeedCategory>(
                          key: const Key('feed-category-dropdown'),
                          isExpanded: true,
                          initialValue: _category,
                          decoration: _dropdownDecoration(),
                          items: [
                            for (final cat in FeedCategory.values)
                              DropdownMenuItem(
                                value: cat,
                                child: Text(
                                  cat.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (val) {
                            if (val == null) return;
                            setState(() {
                              _category = val;
                              _typeController.text = val.defaultType;
                            });
                          },
                        ),
                        if (_category == FeedCategory.custom) ...[
                          const SizedBox(height: 12),
                          AppTextField(
                            key: const Key('feed-custom-category-field'),
                            label: 'Custom category',
                            hintText: 'e.g. Cottonseed cake',
                            controller: _customCategoryController,
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Specify custom category.'
                                : null,
                          ),
                        ],
                        const SizedBox(height: 12),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: AppTextField(
                                key: const Key('feed-type-field'),
                                label: 'Feed type',
                                hintText: 'e.g. Concentrate',
                                controller: _typeController,
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                    ? 'Enter feed type.'
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const _FieldLabel('Unit'),
                                  const SizedBox(height: 6),
                                  DropdownButtonFormField<FeedUnit>(
                                    key: const Key('feed-unit-dropdown'),
                                    isExpanded: true,
                                    initialValue: _unit,
                                    decoration: _dropdownDecoration(),
                                    items: [
                                      for (final u in FeedUnit.values)
                                        DropdownMenuItem(
                                          value: u,
                                          child: Text(
                                            u.shortLabel,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                    ],
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _unit = val);
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!_isEdit) ...[
                              Expanded(
                                child: AppTextField(
                                  key: const Key('feed-initial-stock-field'),
                                  label: 'Opening stock (${_unit.shortLabel})',
                                  hintText: '0',
                                  controller: _initialStockController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  validator: (v) =>
                                      parseFeedQuantityMilli(
                                            v ?? '',
                                            allowZero: true,
                                          ) ==
                                          null
                                      ? 'Invalid stock.'
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 12),
                            ],
                            Expanded(
                              child: AppTextField(
                                key: const Key('feed-min-threshold-field'),
                                label: 'Low-stock alert (${_unit.shortLabel})',
                                hintText: '50',
                                controller: _minThresholdController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                validator: (v) =>
                                    parseFeedQuantityMilli(
                                          v ?? '',
                                          allowZero: true,
                                        ) ==
                                        null
                                    ? 'Invalid threshold.'
                                    : null,
                              ),
                            ),
                          ],
                        ),
                        if (_isEdit) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Current stock (${formatFeedQuantity(widget.editingItem!.currentStockMilli, widget.editingItem!.unit)}) is updated only through Purchase, Feeding, or Stock Adjustment for audit integrity.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),

                        AppTextField(
                          key: const Key('feed-unit-cost-field'),
                          label:
                              'Unit purchase cost ($currency / ${_unit.shortLabel})',
                          hintText: 'e.g. 200',
                          controller: _unitCostController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          validator: (v) =>
                              parseCurrencyMinor(v ?? '', allowZero: true) ==
                                  null
                              ? 'Enter a valid non-negative cost.'
                              : null,
                        ),
                        const SizedBox(height: 12),

                        AppTextField(
                          key: const Key('feed-supplier-field'),
                          label: 'Supplier (optional)',
                          hintText: 'e.g. Al-Rehman Feeds',
                          controller: _supplierController,
                        ),
                        const SizedBox(height: 12),

                        AppTextField(
                          key: const Key('feed-notes-field'),
                          label: 'Notes (optional)',
                          hintText: 'Storage or feeding notes',
                          controller: _notesController,
                          maxLines: 3,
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
                    key: const Key('feed-save-item-button'),
                    label: _isEdit ? 'Save changes' : 'Save feed item',
                    isLoading: isSaving,
                    onPressed: _submit,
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

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    ),
  );
}
