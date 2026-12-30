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
import '../application/milk_providers.dart';
import '../domain/milk_record.dart';

class AddMilkScreen extends ConsumerStatefulWidget {
  const AddMilkScreen({
    super.key,
    this.preselectedAnimalId,
    this.editingRecord,
  });

  final String? preselectedAnimalId;
  final MilkRecord? editingRecord;

  @override
  ConsumerState<AddMilkScreen> createState() => _AddMilkScreenState();
}

class _AddMilkScreenState extends ConsumerState<AddMilkScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _notesController = TextEditingController();

  Animal? _selectedAnimal;
  MilkingSession _session = MilkingSession.morning;
  DateTime _milkDate = DateTime.now();
  TimeOfDay? _milkingTime;
  String? _animalError;
  String? _dateError;
  String? _formError;
  bool _initializedFromAnimals = false;

  bool get _isEditMode => widget.editingRecord != null;

  @override
  void initState() {
    super.initState();
    final edit = widget.editingRecord;
    if (edit != null) {
      _session = edit.session;
      _milkDate = parseIsoDate(edit.localDate) ?? DateTime.now();
      _quantityController.text = formatMlValue(edit.volumeMl);
      _notesController.text = edit.notes ?? '';
      if (edit.milkingTime != null && edit.milkingTime!.contains(':')) {
        final parts = edit.milkingTime!.split(':');
        final h = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        if (h != null && m != null) {
          _milkingTime = TimeOfDay(hour: h, minute: m);
        }
      }
    }
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _pickDate() async {
    final today = _today;
    final initial = _milkDate.isAfter(today) ? today : _milkDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: today,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _milkDate = DateTime(picked.year, picked.month, picked.day);
      _dateError = null;
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime:
          _milkingTime ??
          (_session == MilkingSession.morning
              ? const TimeOfDay(hour: 6, minute: 0)
              : const TimeOfDay(hour: 18, minute: 0)),
    );
    if (picked == null || !mounted) return;
    setState(() => _milkingTime = picked);
  }

  Future<void> _openAnimalPicker(List<Animal> eligible) async {
    final selected = await showModalBottomSheet<Animal>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _EligibleAnimalPickerSheet(
        animals: eligible,
        selectedId: _selectedAnimal?.id,
      ),
    );
    if (selected != null && mounted) {
      setState(() {
        _selectedAnimal = selected;
        _animalError = null;
      });
    }
  }

  Future<void> _submit() async {
    setState(() {
      _animalError = null;
      _dateError = null;
      _formError = null;
    });

    final valid = _formKey.currentState!.validate();
    if (_selectedAnimal == null) {
      setState(() => _animalError = 'Select an eligible active female animal.');
    }
    final pickedDay = DateTime(_milkDate.year, _milkDate.month, _milkDate.day);
    if (pickedDay.isAfter(_today)) {
      setState(() => _dateError = 'Milk date cannot be in the future.');
    }
    if (!valid || _selectedAnimal == null || _dateError != null) return;

    final volumeMl = parseLitresToMl(_quantityController.text);
    if (volumeMl == null) {
      setState(
        () =>
            _formError = 'Enter a valid milk quantity between 0.01 and 200 L.',
      );
      return;
    }

    final input = MilkRecordInput(
      animalId: _selectedAnimal!.id,
      animalTag: _selectedAnimal!.tag,
      animalSpecies: _selectedAnimal!.species,
      localDate: formatIsoDate(pickedDay),
      session: _session,
      volumeMl: volumeMl,
      milkingTime: _milkingTime != null ? _formatTime(_milkingTime!) : null,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );

    final notifier = ref.read(milkActionsProvider.notifier);
    final saved = _isEditMode
        ? await notifier.updateRecord(
            existing: widget.editingRecord!,
            animal: _selectedAnimal!,
            input: input,
          )
        : await notifier.createRecord(animal: _selectedAnimal!, input: input);

    if (!mounted) return;
    if (saved != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _isEditMode
                  ? 'Updated milk record for ${saved.animalTag}.'
                  : 'Saved ${formatMlWithUnit(saved.volumeMl)} for ${saved.animalTag}.',
            ),
          ),
        );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.milk);
      }
      return;
    }

    final err = ref.read(milkActionsProvider).error;
    setState(() {
      _formError = err is AppFailure
          ? err.message
          : 'Could not save milk record. Please try again.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final animalsAsync = ref.watch(farmAnimalsProvider);
    final isSaving = ref.watch(milkActionsProvider).isLoading;
    final allAnimals = animalsAsync.asData?.value ?? const <Animal>[];
    final eligible = allAnimals.where(isMilkEligibleAnimal).toList();

    if (!_initializedFromAnimals && animalsAsync.hasValue) {
      _initializedFromAnimals = true;
      final targetId =
          widget.editingRecord?.animalId ?? widget.preselectedAnimalId;
      if (targetId != null) {
        for (final a in eligible) {
          if (a.id == targetId) {
            _selectedAnimal = a;
            break;
          }
        }
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                // Top Bar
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
                        child: Text(
                          _isEditMode ? 'Edit milk record' : 'Add milk record',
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

                        // Animal Selector
                        const _Label('Animal (active female)'),
                        const SizedBox(height: 6),
                        Material(
                          color: AppColors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: _animalError != null
                                  ? AppColors.danger
                                  : AppColors.border,
                            ),
                          ),
                          child: InkWell(
                            key: const Key('milk-animal-picker'),
                            borderRadius: BorderRadius.circular(14),
                            onTap: eligible.isEmpty
                                ? null
                                : () => _openAnimalPicker(eligible),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  if (_selectedAnimal != null) ...[
                                    Text(
                                      _selectedAnimal!.species.emoji,
                                      style: const TextStyle(fontSize: 18),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _selectedAnimal!.tag,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            '${_selectedAnimal!.breed} ${_selectedAnimal!.speciesDisplayLabel}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ] else
                                    Expanded(
                                      child: Text(
                                        animalsAsync.isLoading
                                            ? 'Loading eligible animals...'
                                            : eligible.isEmpty
                                            ? 'No active female animals found'
                                            : 'Select animal',
                                        style: const TextStyle(
                                          fontSize: 15,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: AppColors.textSecondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (_animalError != null) ...[
                          const SizedBox(height: 5),
                          Text(
                            _animalError!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.danger,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),

                        // Session Selector
                        const _Label('Milking session'),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.informationSurface,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              for (final s in MilkingSession.values)
                                Expanded(
                                  child: Material(
                                    color: _session == s
                                        ? AppColors.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                    child: InkWell(
                                      key: Key('milk-session-${s.value}'),
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: () => setState(() => _session = s),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                        child: Text(
                                          s.label,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: _session == s
                                                ? AppColors.surface
                                                : AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Quantity (Litres)
                        AppTextField(
                          key: const Key('milk-quantity-field'),
                          label: 'Quantity (litres)',
                          hintText: 'e.g. 8.5',
                          controller: _quantityController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Enter milk quantity in litres.';
                            }
                            final parsed = double.tryParse(
                              value.trim().replaceAll(',', ''),
                            );
                            if (parsed == null ||
                                parsed.isNaN ||
                                parsed.isInfinite) {
                              return 'Enter a valid number.';
                            }
                            if (parsed <= 0) {
                              return 'Quantity must be greater than zero.';
                            }
                            if (parsed > 200) {
                              return 'Quantity exceeds realistic limit (200 L).';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),

                        // Date + Optional Time
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const _Label('Date'),
                                  const SizedBox(height: 6),
                                  Material(
                                    color: AppColors.surface,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      side: BorderSide(
                                        color: _dateError != null
                                            ? AppColors.danger
                                            : AppColors.border,
                                      ),
                                    ),
                                    child: InkWell(
                                      key: const Key('milk-date-picker'),
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: _pickDate,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 13,
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.calendar_today_outlined,
                                              size: 16,
                                              color: AppColors.textSecondary,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                formatDisplayIsoDate(
                                                  formatIsoDate(_milkDate),
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  color: AppColors.textPrimary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (_dateError != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      _dateError!,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.danger,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const _Label('Time (optional)'),
                                  const SizedBox(height: 6),
                                  Material(
                                    color: AppColors.surface,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      side: const BorderSide(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: InkWell(
                                      key: const Key('milk-time-picker'),
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: _pickTime,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 13,
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.schedule_rounded,
                                              size: 16,
                                              color: AppColors.textSecondary,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                _milkingTime != null
                                                    ? _formatTime(_milkingTime!)
                                                    : 'Optional',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  color: _milkingTime != null
                                                      ? AppColors.textPrimary
                                                      : AppColors.textSecondary,
                                                ),
                                              ),
                                            ),
                                            if (_milkingTime != null)
                                              InkWell(
                                                onTap: () => setState(
                                                  () => _milkingTime = null,
                                                ),
                                                child: const Icon(
                                                  Icons.close_rounded,
                                                  size: 16,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Notes
                        AppTextField(
                          key: const Key('milk-notes-field'),
                          label: 'Notes (optional)',
                          hintText: 'Any observations about this milking',
                          controller: _notesController,
                          maxLines: 3,
                          textInputAction: TextInputAction.done,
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
                    key: const Key('milk-save-button'),
                    label: _isEditMode ? 'Save changes' : 'Save record',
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
}

class _EligibleAnimalPickerSheet extends StatefulWidget {
  const _EligibleAnimalPickerSheet({required this.animals, this.selectedId});
  final List<Animal> animals;
  final String? selectedId;

  @override
  State<_EligibleAnimalPickerSheet> createState() =>
      _EligibleAnimalPickerSheetState();
}

class _EligibleAnimalPickerSheetState
    extends State<_EligibleAnimalPickerSheet> {
  final _searchController = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final filtered = widget.animals
        .where(
          (a) =>
              q.isEmpty ||
              a.tag.toLowerCase().contains(q) ||
              a.breed.toLowerCase().contains(q) ||
              a.speciesDisplayLabel.toLowerCase().contains(q),
        )
        .toList(growable: false);

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Select milking animal',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('milk-animal-search'),
              controller: _searchController,
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: 'Search by tag or breed...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final a = filtered[index];
                  return ListTile(
                    key: Key('milk-animal-option-${a.id}'),
                    leading: Text(
                      a.species.emoji,
                      style: const TextStyle(fontSize: 22),
                    ),
                    title: Text(
                      a.tag,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('${a.breed} ${a.speciesDisplayLabel}'),
                    trailing: widget.selectedId == a.id
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppColors.primary,
                          )
                        : null,
                    onTap: () => Navigator.of(context).pop(a),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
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
