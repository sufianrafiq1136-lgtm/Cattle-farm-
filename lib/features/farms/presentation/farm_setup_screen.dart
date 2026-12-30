import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/presentation/auth_layout.dart';
import '../application/farm_providers.dart';
import '../domain/farm.dart';

class FarmSetupScreen extends ConsumerStatefulWidget {
  const FarmSetupScreen({super.key});

  @override
  ConsumerState<FarmSetupScreen> createState() => _FarmSetupScreenState();
}

class _FarmSetupScreenState extends ConsumerState<FarmSetupScreen> {
  static const _milkUnits = ['Litres', 'Kg', 'Gallons'];
  static const _currencies = ['PKR', 'USD', 'INR', 'GBP', 'EUR', 'AED', 'SAR'];

  final _formKey = GlobalKey<FormState>();
  final _farmNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _cityController = TextEditingController();
  final _animalsController = TextEditingController();

  // Stable ID per form session so retries are idempotent and never duplicate farms.
  late final String _pendingFarmId = _generateFarmId();

  String _milkUnit = 'Litres';
  String _currency = 'PKR';
  bool _canSubmit = false;
  bool _prefilledOwner = false;

  static String _generateFarmId() {
    final random = math.Random.secure();
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final suffix = List.generate(
      12,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
    return 'farm_${DateTime.now().millisecondsSinceEpoch}_$suffix';
  }

  @override
  void dispose() {
    _farmNameController.dispose();
    _ownerNameController.dispose();
    _cityController.dispose();
    _animalsController.dispose();
    super.dispose();
  }

  void _updateSubmitEnabled() {
    final enabled =
        FarmValidators.farmName(_farmNameController.text) == null &&
        FarmValidators.ownerName(_ownerNameController.text) == null &&
        FarmValidators.cityDistrict(_cityController.text) == null &&
        FarmValidators.estimatedAnimals(_animalsController.text) == null;
    if (enabled != _canSubmit) setState(() => _canSubmit = enabled);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final animalsText = _animalsController.text.trim();
    final estimated = animalsText.isEmpty ? null : int.tryParse(animalsText);
    await ref
        .read(farmSetupActionsProvider.notifier)
        .createFarm(
          CreateFarmInput(
            farmId: _pendingFarmId,
            name: _farmNameController.text,
            ownerName: _ownerNameController.text,
            cityDistrict: _cityController.text,
            estimatedAnimalCount: estimated,
            milkDisplayUnit: _milkUnit,
            currency: _currency,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authSessionProvider).asData?.value;
    if (!_prefilledOwner &&
        user?.displayName != null &&
        user!.displayName!.trim().isNotEmpty &&
        _ownerNameController.text.isEmpty) {
      _prefilledOwner = true;
      _ownerNameController.text = user.displayName!.trim();
    }

    final setupActions = ref.watch(farmSetupActionsProvider);
    final authActions = ref.watch(authActionsProvider);
    final isLoading = setupActions.isLoading || authActions.isLoading;
    final setupError = setupActions.hasError
        ? AppFailure.from(setupActions.error!).message
        : null;

    return AuthLayout(
      safeBottom: false,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Set up your farm',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'You can change this later',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w400,
                                          color: AppColors.textSecondary,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: isLoading
                                  ? null
                                  : () => ref
                                        .read(authActionsProvider.notifier)
                                        .signOut(),
                              child: const Text('Sign out'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppTextField(
                                label: 'Farm name',
                                controller: _farmNameController,
                                validator: FarmValidators.farmName,
                                enabled: !isLoading,
                                onChanged: (_) => _updateSubmitEnabled(),
                                onFieldSubmitted: (_) =>
                                    FocusScope.of(context).nextFocus(),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              AppTextField(
                                label: 'Owner name',
                                controller: _ownerNameController,
                                validator: FarmValidators.ownerName,
                                enabled: !isLoading,
                                onChanged: (_) => _updateSubmitEnabled(),
                                onFieldSubmitted: (_) =>
                                    FocusScope.of(context).nextFocus(),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              AppTextField(
                                label: 'City / District',
                                controller: _cityController,
                                validator: FarmValidators.cityDistrict,
                                enabled: !isLoading,
                                onChanged: (_) => _updateSubmitEnabled(),
                                onFieldSubmitted: (_) =>
                                    FocusScope.of(context).nextFocus(),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: AppTextField(
                                      label: 'Animals (optional)',
                                      hintText: 'e.g. 50',
                                      controller: _animalsController,
                                      validator:
                                          FarmValidators.estimatedAnimals,
                                      keyboardType: TextInputType.number,
                                      enabled: !isLoading,
                                      onChanged: (_) => _updateSubmitEnabled(),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _LabeledDropdown(
                                      label: 'Milk unit',
                                      value: _milkUnit,
                                      items: _milkUnits,
                                      enabled: !isLoading,
                                      onChanged: (value) {
                                        if (value != null) {
                                          setState(() => _milkUnit = value);
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              _LabeledDropdown(
                                label: 'Currency',
                                value: _currency,
                                items: _currencies,
                                enabled: !isLoading,
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _currency = value);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                        if (setupError != null) ...[
                          const SizedBox(height: AppSpacing.lg),
                          AuthNotice(setupError, error: true),
                        ],
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                  const Spacer(),
                  AuthFooter(
                    child: AppButton(
                      label: 'Create farm',
                      isLoading: setupActions.isLoading,
                      onPressed: _canSubmit && !isLoading ? _submit : null,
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

class _LabeledDropdown extends StatelessWidget {
  const _LabeledDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> items;
  final bool enabled;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelMedium),
      const SizedBox(height: AppSpacing.sm),
      DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        style: Theme.of(context).textTheme.bodyLarge,
        items: [
          for (final item in items)
            DropdownMenuItem(value: item, child: Text(item)),
        ],
        onChanged: enabled ? onChanged : null,
      ),
    ],
  );
}
