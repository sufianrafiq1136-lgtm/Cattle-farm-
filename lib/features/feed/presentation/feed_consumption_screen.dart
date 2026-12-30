import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../herd/application/herd_providers.dart';
import '../../herd/domain/animal.dart';
import '../application/feed_providers.dart';
import '../domain/feed_models.dart';

class FeedConsumptionScreen extends ConsumerStatefulWidget {
  const FeedConsumptionScreen({super.key, this.preselectedItemId});

  final String? preselectedItemId;

  @override
  ConsumerState<FeedConsumptionScreen> createState() =>
      _FeedConsumptionScreenState();
}

class _FeedConsumptionScreenState extends ConsumerState<FeedConsumptionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _qtyController = TextEditingController();
  final _groupController = TextEditingController(text: 'Whole herd');
  final _notesController = TextEditingController();

  FeedItem? _selectedItem;
  Animal? _selectedAnimal;
  DateTime _date = DateTime.now();
  FeedingSession _session = FeedingSession.morning;
  bool _initialized = false;
  String? _formError;

  @override
  void dispose() {
    _qtyController.dispose();
    _groupController.dispose();
    _notesController.dispose();
    super.dispose();
  }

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

    final qtyMilli = parseFeedQuantityMilli(_qtyController.text);
    if (qtyMilli == null) {
      setState(() => _formError = 'Enter a valid quantity greater than zero.');
      return;
    }
    if (qtyMilli > _selectedItem!.currentStockMilli) {
      setState(
        () => _formError =
            'Insufficient stock. Available: ${formatFeedQuantity(_selectedItem!.currentStockMilli, _selectedItem!.unit)}.',
      );
      return;
    }

    final input = FeedConsumptionInput(
      feedItemId: _selectedItem!.id,
      localDate: formatIsoDate(_date),
      quantityMilli: qtyMilli,
      feedingSession: _session,
      animalId: _selectedAnimal?.id,
      animalTag: _selectedAnimal?.tag,
      targetGroup:
          _selectedAnimal == null && _groupController.text.trim().isNotEmpty
          ? _groupController.text.trim()
          : null,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );

    final tx = await ref
        .read(feedActionsProvider.notifier)
        .recordConsumption(input);
    if (!mounted) return;
    if (tx != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Recorded ${formatFeedQuantity(tx.quantityAbsMilli, tx.unit)} of ${tx.feedItemName}.',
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
          : 'Could not save feeding record.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(farmFeedItemsProvider);
    final animalsAsync = ref.watch(farmAnimalsProvider);
    final isSaving = ref.watch(feedActionsProvider).isLoading;

    final activeItems = (itemsAsync.asData?.value ?? const <FeedItem>[])
        .where((i) => i.isActive)
        .toList(growable: false);
    final activeAnimals = (animalsAsync.asData?.value ?? const <Animal>[])
        .where((a) => a.isActive)
        .toList(growable: false);

    if (!_initialized && itemsAsync.hasValue && activeItems.isNotEmpty) {
      _initialized = true;
      _selectedItem = activeItems.firstWhere(
        (i) => i.id == widget.preselectedItemId,
        orElse: () => activeItems.first,
      );
    }

    final qtyMilli = parseFeedQuantityMilli(_qtyController.text) ?? 0;
    final currentMilli = _selectedItem?.currentStockMilli ?? 0;
    final remainingMilli = currentMilli - qtyMilli;
    final exceedsStock = _selectedItem != null && qtyMilli > currentMilli;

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
                              'Record feeding',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const Text(
                              'Deducts from available stock',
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
                          key: const Key('consume-feed-item-dropdown'),
                          isExpanded: true,
                          initialValue: _selectedItem?.id,
                          decoration: _dropdownDecoration(),
                          hint: Text(
                            activeItems.isEmpty
                                ? 'No active feed items'
                                : 'Select feed item',
                            overflow: TextOverflow.ellipsis,
                          ),
                          items: [
                            for (final item in activeItems)
                              DropdownMenuItem(
                                value: item.id,
                                child: Text(
                                  '${item.name} (${formatFeedQuantity(item.currentStockMilli, item.unit)} left)',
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

                        AppTextField(
                          key: const Key('consume-quantity-field'),
                          label:
                              'Quantity consumed (${_selectedItem?.unit.shortLabel ?? 'kg'})',
                          hintText: 'e.g. 45',
                          controller: _qtyController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setState(() {}),
                          validator: (v) {
                            final parsed = parseFeedQuantityMilli(v ?? '');
                            if (parsed == null) return 'Enter quantity > 0.';
                            if (_selectedItem != null &&
                                parsed > _selectedItem!.currentStockMilli) {
                              return 'Exceeds available stock (${formatFeedQuantity(_selectedItem!.currentStockMilli, _selectedItem!.unit)}).';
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
                              color: exceedsStock
                                  ? const Color(0xFFFEF2F2)
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: exceedsStock
                                    ? const Color(0xFFFECACA)
                                    : AppColors.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Stock after feeding',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: exceedsStock
                                          ? AppColors.danger
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    exceedsStock
                                        ? 'Insufficient stock'
                                        : formatFeedQuantity(
                                            remainingMilli,
                                            _selectedItem!.unit,
                                          ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: exceedsStock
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

                        const Text(
                          'Feeding session',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final s in FeedingSession.values)
                              ChoiceChip(
                                key: Key('consume-session-${s.value}'),
                                label: Text(s.label),
                                selected: _session == s,
                                onSelected: (_) => setState(() => _session = s),
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color: _session == s
                                      ? AppColors.surface
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        const Text(
                          'Animal (optional — leave blank for group)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String?>(
                          key: const Key('consume-animal-dropdown'),
                          isExpanded: true,
                          initialValue: _selectedAnimal?.id,
                          decoration: _dropdownDecoration(),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text(
                                'Herd / Group (no specific animal)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            for (final a in activeAnimals)
                              DropdownMenuItem<String?>(
                                value: a.id,
                                child: Text(
                                  '${a.species.emoji} ${a.tag} · ${a.breed}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (id) {
                            setState(() {
                              _selectedAnimal = id == null
                                  ? null
                                  : activeAnimals.firstWhere((a) => a.id == id);
                            });
                          },
                        ),
                        if (_selectedAnimal == null) ...[
                          const SizedBox(height: 12),
                          AppTextField(
                            key: const Key('consume-group-field'),
                            label: 'Target group (optional)',
                            hintText: 'e.g. Whole herd, Milking cows, Stall A',
                            controller: _groupController,
                          ),
                        ],
                        const SizedBox(height: 12),

                        const Text(
                          'Feeding date',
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
                          key: const Key('consume-notes-field'),
                          label: 'Notes (optional)',
                          hintText: 'Ration mix or feeding observations',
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
                    key: const Key('consume-save-button'),
                    label: 'Save feeding',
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
