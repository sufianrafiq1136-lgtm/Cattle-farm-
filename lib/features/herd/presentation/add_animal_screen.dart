import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../farms/application/farm_providers.dart';
import '../application/herd_providers.dart';
import '../domain/animal.dart';
import 'animal_species_avatar.dart';

const _kCustomBreedOption = '__custom_breed__';

class AddAnimalScreen extends ConsumerStatefulWidget {
  const AddAnimalScreen({super.key, this.editingAnimal});

  final Animal? editingAnimal;

  @override
  ConsumerState<AddAnimalScreen> createState() => _AddAnimalScreenState();
}

class _AddAnimalScreenState extends ConsumerState<AddAnimalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tagController = TextEditingController();
  final _customSpeciesController = TextEditingController();
  final _customBreedController = TextEditingController();
  final _herdStallController = TextEditingController();
  final _purchasePriceController = TextEditingController();
  final _paidAmountController = TextEditingController();
  final _lactationController = TextEditingController();
  final _milkTeethController = TextEditingController();
  final _sireController = TextEditingController();
  final _damController = TextEditingController();
  final _notesController = TextEditingController();

  AnimalSpecies _species = AnimalSpecies.cow;
  String? _selectedBreed;
  AnimalSex _sex = AnimalSex.female;
  AnimalOrigin _origin = AnimalOrigin.bornOnFarm;
  AnimalHealthStatus _healthStatus = AnimalHealthStatus.healthy;
  ReproductiveStatus? _reproductiveStatus;
  DateTime? _dateOfBirth;
  DateTime? _purchaseDate;

  String? _tagDuplicateError;
  String? _breedError;
  String? _dateOfBirthError;
  String? _purchaseDateError;
  String? _formError;

  bool get _isEditMode => widget.editingAnimal != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.editingAnimal;
    if (existing != null) {
      _tagController.text = existing.tag;
      _species = existing.species;
      if (existing.species == AnimalSpecies.other &&
          existing.customSpecies != null) {
        _customSpeciesController.text = existing.customSpecies!;
      }
      if (existing.species.suggestedBreeds.contains(existing.breed)) {
        _selectedBreed = existing.breed;
      } else if (existing.breed.isNotEmpty) {
        _selectedBreed = _kCustomBreedOption;
        _customBreedController.text = existing.breed;
      }
      _sex = existing.sex;
      _herdStallController.text = existing.herdStall ?? '';
      _dateOfBirth = parseIsoDate(existing.dateOfBirth);
      _origin = existing.origin;
      _purchaseDate = parseIsoDate(existing.purchaseDate);
      if (existing.purchasePriceMinor != null) {
        _purchasePriceController.text = (existing.purchasePriceMinor! / 100)
            .toStringAsFixed(existing.purchasePriceMinor! % 100 == 0 ? 0 : 2);
      }
      if (existing.paidAmountMinor != null) {
        _paidAmountController.text = (existing.paidAmountMinor! / 100)
            .toStringAsFixed(existing.paidAmountMinor! % 100 == 0 ? 0 : 2);
      }
      _healthStatus = existing.healthStatus;
      _reproductiveStatus = existing.reproductiveStatus;
      if (existing.lactationNumber != null) {
        _lactationController.text = existing.lactationNumber.toString();
      }
      _milkTeethController.text = existing.milkTeeth ?? '';
      _sireController.text = existing.sireInfo ?? '';
      _damController.text = existing.damInfo ?? '';
      _notesController.text = existing.notes ?? '';
    }
  }

  static const _milkTeethPresets = <String>[
    'Milk teeth',
    '2 teeth',
    '4 teeth',
    '6 teeth',
    'Full mouth',
  ];

  @override
  void dispose() {
    _tagController.dispose();
    _customSpeciesController.dispose();
    _customBreedController.dispose();
    _herdStallController.dispose();
    _purchasePriceController.dispose();
    _paidAmountController.dispose();
    _lactationController.dispose();
    _milkTeethController.dispose();
    _sireController.dispose();
    _damController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  DateTime get _todayDate {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  int? _parseMoneyToMinor(String raw) {
    final trimmed = raw.trim().replaceAll(',', '');
    if (trimmed.isEmpty) return null;
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) return null;
    return (parsed * 100).round();
  }

  bool _isValidMoneyText(String raw) {
    final trimmed = raw.trim().replaceAll(',', '');
    if (trimmed.isEmpty) return true;
    final parsed = double.tryParse(trimmed);
    return parsed != null && !parsed.isNaN && !parsed.isInfinite && parsed >= 0;
  }

  String _formatMajorFromMinor(String currency, int minor) {
    final major = (minor / 100).round();
    final digits = major.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final rem = digits.length - i;
      buf.write(digits[i]);
      if (rem > 1 && rem % 3 == 1) buf.write(',');
    }
    return '$currency ${major < 0 ? '-' : ''}$buf';
  }

  String _formatDisplayDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String get _resolvedBreed {
    if (_selectedBreed == _kCustomBreedOption) {
      return _customBreedController.text.trim();
    }
    return (_selectedBreed ?? '').trim();
  }

  void _revalidateDates() {
    String? dobErr;
    String? purchaseErr;
    final today = _todayDate;

    if (_dateOfBirth != null) {
      final dob = DateTime(
        _dateOfBirth!.year,
        _dateOfBirth!.month,
        _dateOfBirth!.day,
      );
      if (dob.isAfter(today)) {
        dobErr = 'Date of birth cannot be in the future.';
      }
    }

    if (_origin == AnimalOrigin.purchased && _purchaseDate != null) {
      final pDate = DateTime(
        _purchaseDate!.year,
        _purchaseDate!.month,
        _purchaseDate!.day,
      );
      if (pDate.isAfter(today)) {
        purchaseErr = 'Purchase date cannot be in the future.';
      } else if (_dateOfBirth != null) {
        final dob = DateTime(
          _dateOfBirth!.year,
          _dateOfBirth!.month,
          _dateOfBirth!.day,
        );
        if (pDate.isBefore(dob)) {
          purchaseErr = kPurchaseBeforeBirthError;
        }
      }
    }

    _dateOfBirthError = dobErr;
    _purchaseDateError = purchaseErr;
  }

  void _onSpeciesChanged(AnimalSpecies nextSpecies) {
    if (nextSpecies == _species) return;
    setState(() {
      _species = nextSpecies;
      if (_species != AnimalSpecies.other) {
        _customSpeciesController.clear();
      }
      // Reset incompatible breed selection whenever species changes.
      if (_selectedBreed != null &&
          _selectedBreed != _kCustomBreedOption &&
          !_species.suggestedBreeds.contains(_selectedBreed)) {
        _selectedBreed = null;
      }
      _breedError = null;
    });
  }

  Future<void> _openBreedPicker() async {
    final breeds = _species.suggestedBreeds;
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _SearchableBreedSheet(
        species: _species,
        breeds: breeds,
        selectedBreed: _selectedBreed,
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _selectedBreed = selected;
      if (selected != _kCustomBreedOption) {
        _customBreedController.clear();
      }
      _breedError = null;
    });
  }

  Future<void> _pickDate({required bool isBirthDate}) async {
    final today = _todayDate;
    final minDate = DateTime(1995);

    if (isBirthDate) {
      final initial = _dateOfBirth != null && !_dateOfBirth!.isAfter(today)
          ? _dateOfBirth!
          : DateTime(today.year - 2, today.month, today.day);
      final picked = await showDatePicker(
        context: context,
        initialDate: initial.isBefore(minDate) ? minDate : initial,
        firstDate: minDate,
        lastDate: today,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _dateOfBirth = DateTime(picked.year, picked.month, picked.day);
        _revalidateDates();
      });
    } else {
      final lowerBound = _dateOfBirth != null && !_dateOfBirth!.isAfter(today)
          ? DateTime(_dateOfBirth!.year, _dateOfBirth!.month, _dateOfBirth!.day)
          : minDate;
      var initial = _purchaseDate ?? today;
      if (initial.isBefore(lowerBound)) initial = lowerBound;
      if (initial.isAfter(today)) initial = today;

      final picked = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: lowerBound,
        lastDate: today,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _purchaseDate = DateTime(picked.year, picked.month, picked.day);
        _revalidateDates();
      });
    }
  }

  Future<bool> _confirmSignificantEdit(
    Animal existing,
    CreateAnimalInput next,
  ) async {
    final significant = <String>[];
    if (existing.normalizedTag != next.normalizedTag) {
      significant.add('Tag number: ${existing.tag} → ${next.tag.trim()}');
    }
    if (existing.species != next.species || existing.breed != next.breed) {
      significant.add('Species/breed updated');
    }
    if (existing.sex != next.sex) {
      significant.add('Sex: ${existing.sex.label} → ${next.sex.label}');
    }
    if (existing.origin != next.origin) {
      significant.add(
        'Origin: ${existing.origin.label} → ${next.origin.label}',
      );
    }
    if (significant.isEmpty) return true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Confirm profile changes?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'You are updating important animal details:',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            for (final item in significant)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('• $item', style: const TextStyle(fontSize: 13)),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm-edit-save-button'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Save changes'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _submit() async {
    setState(() {
      _tagDuplicateError = null;
      _breedError = null;
      _formError = null;
      _revalidateDates();
    });

    final formValid = _formKey.currentState!.validate();
    final breed = _resolvedBreed;
    if (breed.isEmpty) {
      setState(() => _breedError = 'Select or enter the animal breed.');
    }
    if (!formValid ||
        breed.isEmpty ||
        _dateOfBirthError != null ||
        _purchaseDateError != null) {
      return;
    }

    int? purchasePriceMinor;
    int? paidAmountMinor;
    if (_origin == AnimalOrigin.purchased) {
      purchasePriceMinor = _parseMoneyToMinor(_purchasePriceController.text);
      final rawPaid = _paidAmountController.text.trim();
      paidAmountMinor = rawPaid.isEmpty
          ? (purchasePriceMinor != null ? 0 : null)
          : _parseMoneyToMinor(rawPaid);

      if (purchasePriceMinor == null &&
          paidAmountMinor != null &&
          paidAmountMinor > 0) {
        setState(
          () => _formError =
              'Enter a purchase price before entering a paid amount.',
        );
        return;
      }
      if (purchasePriceMinor != null &&
          paidAmountMinor != null &&
          paidAmountMinor > purchasePriceMinor) {
        setState(
          () => _formError = 'Paid amount cannot exceed purchase price.',
        );
        return;
      }
    }

    int? lactationNumber;
    if (_sex == AnimalSex.female &&
        _lactationController.text.trim().isNotEmpty) {
      lactationNumber = int.tryParse(_lactationController.text.trim());
    }

    final input = CreateAnimalInput(
      tag: _tagController.text.trim(),
      species: _species,
      customSpecies: _species == AnimalSpecies.other
          ? _customSpeciesController.text.trim()
          : null,
      sex: _sex,
      breed: breed,
      herdStall: _herdStallController.text.trim().isEmpty
          ? null
          : _herdStallController.text.trim(),
      dateOfBirth: _dateOfBirth != null ? formatIsoDate(_dateOfBirth!) : null,
      origin: _origin,
      purchaseDate: _origin == AnimalOrigin.purchased && _purchaseDate != null
          ? formatIsoDate(_purchaseDate!)
          : null,
      purchasePriceMinor: purchasePriceMinor,
      paidAmountMinor: paidAmountMinor,
      healthStatus: _healthStatus,
      reproductiveStatus: _sex == AnimalSex.female ? _reproductiveStatus : null,
      lactationNumber: _sex == AnimalSex.female ? lactationNumber : null,
      milkTeeth: _milkTeethController.text.trim().isEmpty
          ? null
          : _milkTeethController.text.trim(),
      sireInfo: _sireController.text.trim().isEmpty
          ? null
          : _sireController.text.trim(),
      damInfo: _damController.text.trim().isEmpty
          ? null
          : _damController.text.trim(),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );

    if (_isEditMode) {
      final existing = widget.editingAnimal!;
      final ok = await _confirmSignificantEdit(existing, input);
      if (!ok || !mounted) return;
      final updated = await ref
          .read(herdActionsProvider.notifier)
          .updateAnimal(existing: existing, input: input);
      if (!mounted) return;
      if (updated != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('Updated animal ${updated.tag}.')),
          );
        context.go(AppRoutes.animalProfilePath(updated.id));
        return;
      }
    } else {
      final created = await ref
          .read(herdActionsProvider.notifier)
          .createAnimal(input);
      if (!mounted) return;

      if (created != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Added animal ${created.tag} to your herd.'),
            ),
          );
        context.go(AppRoutes.herd);
        return;
      }
    }

    final actionState = ref.read(herdActionsProvider);
    if (actionState.hasError) {
      final err = actionState.error;
      final message = err is AppFailure
          ? err.message
          : 'Could not save animal. Please try again.';
      setState(() {
        if (message.toLowerCase().contains('already used')) {
          _tagDuplicateError = message;
        } else if (message == kPurchaseBeforeBirthError) {
          _purchaseDateError = message;
        } else {
          _formError = message;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final farm = ref.watch(activeFarmProvider);
    final currency = farm?.currency ?? 'PKR';
    final isSaving = ref.watch(herdActionsProvider).isLoading;

    final priceValid = _isValidMoneyText(_purchasePriceController.text);
    final paidValid = _isValidMoneyText(_paidAmountController.text);
    final priceMinor = priceValid
        ? _parseMoneyToMinor(_purchasePriceController.text)
        : null;
    final paidMinor = paidValid
        ? (_parseMoneyToMinor(_paidAmountController.text) ?? 0)
        : null;
    final outstandingMinor =
        (priceMinor != null && paidMinor != null && paidMinor <= priceMinor)
        ? priceMinor - paidMinor
        : null;

    final breedDisplay = _selectedBreed == null
        ? null
        : _selectedBreed == _kCustomBreedOption
        ? 'Custom Breed'
        : _selectedBreed;

    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                // Compact Top Bar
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
                                    context.go(AppRoutes.herd);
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
                          _isEditMode ? 'Edit animal' : 'Add animal',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                    ],
                  ),
                ),

                // Compact scrollable form body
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
                        // Automatic Species Emoji Banner (updates dynamically with selected species)
                        Center(
                          child: AnimalSpeciesAvatar(
                            key: const Key('animal-species-emoji-banner'),
                            species: _species,
                            width: 112,
                            height: 108,
                            borderRadius: 22,
                            emojiSize: 52,
                            label:
                                _species == AnimalSpecies.other &&
                                    _customSpeciesController.text
                                        .trim()
                                        .isNotEmpty
                                ? _customSpeciesController.text.trim()
                                : _species.label,
                            showSpeciesLabel: true,
                          ),
                        ),
                        const SizedBox(height: 14),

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

                        // Section 1: Identity
                        const _SectionHeader('Identity'),
                        const SizedBox(height: 10),

                        // Tag Number (primary identifier, preserves leading zeros)
                        AppTextField(
                          key: const Key('add-animal-tag-field'),
                          label: 'Tag number',
                          hintText: 'e.g. 001 or CF-014',
                          controller: _tagController,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) {
                            if (_tagDuplicateError != null) {
                              setState(() => _tagDuplicateError = null);
                            }
                          },
                          validator: (value) {
                            if (value == null ||
                                normalizeAnimalTag(value).isEmpty) {
                              return 'Enter a unique tag number.';
                            }
                            return null;
                          },
                        ),
                        if (_tagDuplicateError != null) ...[
                          const SizedBox(height: 5),
                          Text(
                            _tagDuplicateError!,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.danger,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),

                        // Species Dropdown with Emojis
                        const _FieldLabel('Species'),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<AnimalSpecies>(
                          key: const Key('species-dropdown'),
                          initialValue: _species,
                          isExpanded: true,
                          dropdownColor: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppColors.textSecondary,
                          ),
                          decoration: _dropdownDecoration(),
                          items: [
                            for (final species in AnimalSpecies.values)
                              DropdownMenuItem<AnimalSpecies>(
                                value: species,
                                child: Text(
                                  species.dropdownLabel,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                          ],
                          selectedItemBuilder: (context) => [
                            for (final species in AnimalSpecies.values)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  species.dropdownLabel,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                          ],
                          onChanged: (value) {
                            if (value != null) _onSpeciesChanged(value);
                          },
                        ),

                        // Custom species input when Other is selected
                        if (_species == AnimalSpecies.other) ...[
                          const SizedBox(height: 12),
                          AppTextField(
                            key: const Key('custom-species-field'),
                            label: 'Custom species',
                            hintText: 'Enter species name',
                            controller: _customSpeciesController,
                            textInputAction: TextInputAction.next,
                            validator: (value) {
                              if (_species == AnimalSpecies.other &&
                                  (value == null || value.trim().isEmpty)) {
                                return 'Specify the custom species.';
                              }
                              return null;
                            },
                          ),
                        ],
                        const SizedBox(height: 12),

                        // Dynamic Searchable Breed Dropdown
                        const _FieldLabel('Breed'),
                        const SizedBox(height: 6),
                        Material(
                          color: AppColors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: _breedError != null
                                  ? AppColors.danger
                                  : AppColors.border,
                            ),
                          ),
                          child: InkWell(
                            key: const Key('breed-dropdown'),
                            borderRadius: BorderRadius.circular(14),
                            onTap: _openBreedPicker,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      breedDisplay ??
                                          'Select ${_species.label.toLowerCase()} breed',
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: breedDisplay != null
                                            ? AppColors.textPrimary
                                            : AppColors.textSecondary,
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
                        if (_breedError != null) ...[
                          const SizedBox(height: 5),
                          Text(
                            _breedError!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.danger,
                            ),
                          ),
                        ],

                        if (_selectedBreed == _kCustomBreedOption) ...[
                          const SizedBox(height: 12),
                          AppTextField(
                            key: const Key('custom-breed-field'),
                            label: 'Custom breed',
                            hintText: 'Enter breed name',
                            controller: _customBreedController,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) {
                              if (_breedError != null) {
                                setState(() => _breedError = null);
                              }
                            },
                            validator: (value) {
                              if (_selectedBreed == _kCustomBreedOption &&
                                  (value == null || value.trim().isEmpty)) {
                                return 'Enter the custom breed name.';
                              }
                              return null;
                            },
                          ),
                        ],
                        const SizedBox(height: 12),

                        // Sex segmented buttons
                        const _FieldLabel('Sex'),
                        const SizedBox(height: 6),
                        _SegmentedChoiceRow<AnimalSex>(
                          values: AnimalSex.values,
                          selected: _sex,
                          labelOf: (v) => v.label,
                          keyOf: (v) => Key('sex-${v.value}'),
                          onSelected: (next) => setState(() {
                            _sex = next;
                            if (_sex == AnimalSex.male) {
                              _reproductiveStatus = null;
                              _lactationController.clear();
                            }
                          }),
                        ),
                        const SizedBox(height: 12),

                        AppTextField(
                          key: const Key('add-animal-stall-field'),
                          label: 'Herd / stall (optional)',
                          hintText: 'e.g. Shed A · Stall 4',
                          controller: _herdStallController,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 18),

                        // Section 2: Details
                        const _SectionHeader('Details'),
                        const SizedBox(height: 10),

                        _DatePickerField(
                          key: const Key('dob-picker-field'),
                          label: 'Date of birth (optional)',
                          valueText: _dateOfBirth != null
                              ? _formatDisplayDate(_dateOfBirth!)
                              : null,
                          hintText: 'Select date of birth',
                          errorText: _dateOfBirthError,
                          onTap: () => _pickDate(isBirthDate: true),
                          onClear: _dateOfBirth != null
                              ? () => setState(() {
                                  _dateOfBirth = null;
                                  _revalidateDates();
                                })
                              : null,
                        ),
                        const SizedBox(height: 12),

                        // Origin segmented buttons
                        const _FieldLabel('Origin'),
                        const SizedBox(height: 6),
                        _SegmentedChoiceRow<AnimalOrigin>(
                          values: AnimalOrigin.values,
                          selected: _origin,
                          labelOf: (v) => v.label,
                          keyOf: (v) => Key('origin-${v.value}'),
                          onSelected: (next) => setState(() {
                            _origin = next;
                            if (_origin != AnimalOrigin.purchased) {
                              _purchaseDate = null;
                              _purchaseDateError = null;
                              _purchasePriceController.clear();
                              _paidAmountController.clear();
                            } else {
                              _revalidateDates();
                            }
                          }),
                        ),

                        // Conditional purchase & financial section
                        if (_origin == AnimalOrigin.purchased) ...[
                          const SizedBox(height: 12),
                          _DatePickerField(
                            key: const Key('purchase-date-picker-field'),
                            label: 'Purchase date (optional)',
                            valueText: _purchaseDate != null
                                ? _formatDisplayDate(_purchaseDate!)
                                : null,
                            hintText: 'Select purchase date',
                            errorText: _purchaseDateError,
                            onTap: () => _pickDate(isBirthDate: false),
                            onClear: _purchaseDate != null
                                ? () => setState(() {
                                    _purchaseDate = null;
                                    _revalidateDates();
                                  })
                                : null,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: AppTextField(
                                  key: const Key('add-animal-price-field'),
                                  label: 'Purchase price ($currency)',
                                  hintText: '0',
                                  controller: _purchasePriceController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  textInputAction: TextInputAction.next,
                                  onChanged: (_) => setState(() {}),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return null;
                                    }
                                    if (!_isValidMoneyText(value)) {
                                      return 'Enter a valid non-negative amount.';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: AppTextField(
                                  key: const Key('add-animal-paid-field'),
                                  label: 'Paid amount ($currency)',
                                  hintText: '0',
                                  controller: _paidAmountController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  textInputAction: TextInputAction.next,
                                  onChanged: (_) => setState(() {}),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return null;
                                    }
                                    if (!_isValidMoneyText(value)) {
                                      return 'Enter a valid non-negative amount.';
                                    }
                                    final paid = _parseMoneyToMinor(value);
                                    final price = _parseMoneyToMinor(
                                      _purchasePriceController.text,
                                    );
                                    if (price == null &&
                                        paid != null &&
                                        paid > 0) {
                                      return 'Enter purchase price first.';
                                    }
                                    if (price != null &&
                                        paid != null &&
                                        paid > price) {
                                      return 'Paid amount cannot exceed purchase price.';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                          if (outstandingMinor != null) ...[
                            const SizedBox(height: 10),
                            Container(
                              key: const Key('add-animal-outstanding-card'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Outstanding amount',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  Text(
                                    _formatMajorFromMinor(
                                      currency,
                                      outstandingMinor,
                                    ),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: outstandingMinor > 0
                                          ? AppColors.warning
                                          : AppColors.success,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                        const SizedBox(height: 14),

                        // Health Status
                        const _FieldLabel('Health status'),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final status in AnimalHealthStatus.values)
                              _ChoicePill(
                                key: Key('health-${status.value}'),
                                label: status.label,
                                selected: _healthStatus == status,
                                onTap: () =>
                                    setState(() => _healthStatus = status),
                              ),
                          ],
                        ),

                        // Conditional Female-only Reproductive & Lactation fields
                        if (_sex == AnimalSex.female) ...[
                          const SizedBox(height: 14),
                          const _FieldLabel('Reproductive status (optional)'),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final status in ReproductiveStatus.values)
                                _ChoicePill(
                                  key: Key('repro-${status.value}'),
                                  label: status.label,
                                  selected: _reproductiveStatus == status,
                                  onTap: () => setState(() {
                                    _reproductiveStatus =
                                        _reproductiveStatus == status
                                        ? null
                                        : status;
                                  }),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          AppTextField(
                            key: const Key('add-animal-lactation-field'),
                            label: 'Lactation number (optional)',
                            hintText: 'e.g. 2',
                            controller: _lactationController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            textInputAction: TextInputAction.next,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return null;
                              }
                              final parsed = int.tryParse(value.trim());
                              if (parsed == null || parsed < 0 || parsed > 30) {
                                return 'Enter a number between 0 and 30.';
                              }
                              return null;
                            },
                          ),
                        ],
                        const SizedBox(height: 12),

                        AppTextField(
                          label: 'Milk teeth (optional)',
                          hintText: 'e.g. 2 teeth, Full mouth',
                          controller: _milkTeethController,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final preset in _milkTeethPresets)
                              ActionChip(
                                label: Text(
                                  preset,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                backgroundColor: AppColors.surface,
                                side: const BorderSide(color: AppColors.border),
                                visualDensity: VisualDensity.compact,
                                onPressed: () => setState(
                                  () => _milkTeethController.text = preset,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: AppTextField(
                                label: 'Sire / Father (optional)',
                                hintText: 'Tag',
                                controller: _sireController,
                                textInputAction: TextInputAction.next,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: AppTextField(
                                label: 'Dam / Mother (optional)',
                                hintText: 'Tag',
                                controller: _damController,
                                textInputAction: TextInputAction.next,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        AppTextField(
                          label: 'Notes (optional)',
                          hintText: 'Additional observations',
                          controller: _notesController,
                          maxLines: 3,
                          textInputAction: TextInputAction.done,
                        ),
                      ],
                    ),
                  ),
                ),

                // Sticky Save CTA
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
                    key: const Key('save-animal-button'),
                    label: _isEditMode ? 'Save changes' : 'Save animal',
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
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
    ),
  );
}

class _SearchableBreedSheet extends StatefulWidget {
  const _SearchableBreedSheet({
    required this.species,
    required this.breeds,
    required this.selectedBreed,
  });

  final AnimalSpecies species;
  final List<String> breeds;
  final String? selectedBreed;

  @override
  State<_SearchableBreedSheet> createState() => _SearchableBreedSheetState();
}

class _SearchableBreedSheetState extends State<_SearchableBreedSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final matches = widget.breeds
        .where((b) => q.isEmpty || b.toLowerCase().contains(q))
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
              'Select ${widget.species.dropdownLabel} breed',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('breed-search-field'),
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search breed...',
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                filled: true,
                fillColor: AppColors.background,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final breed in matches)
                    ListTile(
                      dense: true,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      title: Text(
                        breed,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      trailing: widget.selectedBreed == breed
                          ? const Icon(
                              Icons.check_rounded,
                              color: AppColors.primary,
                              size: 20,
                            )
                          : null,
                      onTap: () => Navigator.of(context).pop(breed),
                    ),
                  const Divider(height: 12, color: AppColors.border),
                  ListTile(
                    key: const Key('breed-option-custom'),
                    dense: true,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    leading: const Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    title: const Text(
                      'Custom Breed',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    trailing: widget.selectedBreed == _kCustomBreedOption
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppColors.primary,
                            size: 20,
                          )
                        : null,
                    onTap: () => Navigator.of(context).pop(_kCustomBreedOption),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentedChoiceRow<T> extends StatelessWidget {
  const _SegmentedChoiceRow({
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.keyOf,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final Key Function(T) keyOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.informationSurface,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        for (final item in values)
          Expanded(
            child: Material(
              color: selected == item ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                key: keyOf(item),
                borderRadius: BorderRadius.circular(10),
                onTap: () => onSelected(item),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    labelOf(item),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected == item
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
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: const TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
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

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppColors.primary : AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(999),
      side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.surface : AppColors.textPrimary,
          ),
        ),
      ),
    ),
  );
}

class _DatePickerField extends StatelessWidget {
  const _DatePickerField({
    super.key,
    required this.label,
    required this.hintText,
    required this.onTap,
    this.valueText,
    this.errorText,
    this.onClear,
  });

  final String label;
  final String hintText;
  final String? valueText;
  final String? errorText;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _FieldLabel(label),
      const SizedBox(height: 6),
      Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: errorText != null ? AppColors.danger : AppColors.border,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: errorText != null
                      ? AppColors.danger
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    valueText ?? hintText,
                    style: TextStyle(
                      fontSize: 15,
                      color: valueText != null
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
                if (onClear != null)
                  InkWell(
                    onTap: onClear,
                    child: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      if (errorText != null) ...[
        const SizedBox(height: 5),
        Text(
          errorText!,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.danger,
          ),
        ),
      ],
    ],
  );
}
