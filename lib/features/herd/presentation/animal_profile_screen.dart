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
import '../../milk/application/milk_providers.dart';
import '../../milk/domain/milk_record.dart';
import '../application/herd_providers.dart';
import '../domain/animal.dart';
import '../domain/animal_history_event.dart';
import 'animal_species_avatar.dart';

class AnimalProfileScreen extends ConsumerWidget {
  const AnimalProfileScreen({super.key, required this.animalId});

  final String animalId;

  String _formatTimestamp(DateTime? dt) {
    if (dt == null) return '—';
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
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $h:$m';
  }

  Future<void> _confirmLifecycleChange(
    BuildContext context,
    WidgetRef ref,
    Animal animal,
    AnimalLifecycleStatus targetStatus,
  ) async {
    var reasonDraft = '';
    final isRestoring = targetStatus == AnimalLifecycleStatus.active;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isRestoring
              ? 'Restore ${animal.tag} to Active?'
              : 'Mark ${animal.tag} as ${targetStatus.label}?',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isRestoring
                  ? 'This animal will return to your active herd list and dashboard statistics.'
                  : 'This animal will be moved out of your active herd. Its record and history will be preserved in Firestore.',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('lifecycle-reason-field'),
              onChanged: (value) => reasonDraft = value,
              decoration: InputDecoration(
                hintText: 'Optional note or reason',
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm-lifecycle-button'),
            style: FilledButton.styleFrom(
              backgroundColor: targetStatus == AnimalLifecycleStatus.deceased
                  ? AppColors.destructiveAction
                  : AppColors.primary,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(isRestoring ? 'Restore' : 'Confirm'),
          ),
        ],
      ),
    );
    final reason = reasonDraft.trim();

    if (confirmed != true || !context.mounted) return;
    final updated = await ref
        .read(herdActionsProvider.notifier)
        .updateLifecycleStatus(
          existing: animal,
          newStatus: targetStatus,
          reason: reason.isEmpty ? null : reason,
        );
    if (!context.mounted) return;

    if (updated != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Updated ${updated.tag} status to ${updated.lifecycleStatus.label}.',
            ),
          ),
        );
    } else {
      final err = ref.read(herdActionsProvider).error;
      final msg = err is AppFailure
          ? err.message
          : 'Could not update lifecycle status.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> _openLifecycleSheet(
    BuildContext context,
    WidgetRef ref,
    Animal animal,
  ) async {
    final options = AnimalLifecycleStatus.values
        .where((s) => s != animal.lifecycleStatus)
        .toList(growable: false);

    final selected = await showModalBottomSheet<AnimalLifecycleStatus>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
              const SizedBox(height: 14),
              Text(
                'Change lifecycle status',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              const Text(
                'Animals are never permanently deleted. Inactive records remain accessible in Herd filters.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              for (final status in options)
                ListTile(
                  key: Key('lifecycle-option-${status.value}'),
                  leading: Icon(
                    switch (status) {
                      AnimalLifecycleStatus.active =>
                        Icons.check_circle_outline_rounded,
                      AnimalLifecycleStatus.sold => Icons.sell_outlined,
                      AnimalLifecycleStatus.deceased =>
                        Icons.heart_broken_outlined,
                      AnimalLifecycleStatus.archived => Icons.archive_outlined,
                    },
                    color: status == AnimalLifecycleStatus.deceased
                        ? AppColors.danger
                        : AppColors.primary,
                  ),
                  title: Text('Mark as ${status.label}'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () => Navigator.of(context).pop(status),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected != null && context.mounted) {
      await _confirmLifecycleChange(context, ref, animal, selected);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final animalAsync = ref.watch(animalByIdProvider(animalId));
    final historyAsync = ref.watch(animalHistoryProvider(animalId));
    final farm = ref.watch(activeFarmProvider);
    final currency = farm?.currency ?? 'PKR';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: animalAsync.when(
              loading: () => const _ProfileLoadingState(),
              error: (error, _) => Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppCard(
                      child: Column(
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            size: 36,
                            color: AppColors.danger,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Could not load animal profile',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            error is AppFailure
                                ? error.message
                                : 'Please try again.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          AppButton(
                            label: 'Try again',
                            onPressed: () =>
                                ref.invalidate(animalByIdProvider(animalId)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              data: (animal) {
                if (animal == null) {
                  return Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppCard(
                          child: Column(
                            children: [
                              const Icon(
                                Icons.search_off_rounded,
                                size: 36,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Animal not found',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 14),
                              AppButton(
                                label: 'Back to Herd',
                                onPressed: () => context.go(AppRoutes.herd),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final ageText = animal.ageLabel() ?? '—';
                final history =
                    historyAsync.asData?.value ?? const <AnimalHistoryEvent>[];

                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    ref.invalidate(animalByIdProvider(animalId));
                    ref.invalidate(animalHistoryProvider(animalId));
                    await ref.read(animalByIdProvider(animalId).future);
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
                      // Top Bar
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
                              'Animal profile',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                          Material(
                            color: AppColors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(color: AppColors.border),
                            ),
                            child: InkWell(
                              key: const Key('profile-edit-button'),
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => context.push(
                                AppRoutes.editAnimalPath(animal.id),
                              ),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.edit_outlined,
                                      size: 16,
                                      color: AppColors.primary,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'Edit',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Material(
                            color: AppColors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(color: AppColors.border),
                            ),
                            child: InkWell(
                              key: const Key('profile-lifecycle-button'),
                              borderRadius: BorderRadius.circular(12),
                              onTap: () =>
                                  _openLifecycleSheet(context, ref, animal),
                              child: const SizedBox(
                                width: 40,
                                height: 40,
                                child: Icon(
                                  Icons.more_horiz_rounded,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Species Emoji Hero Banner
                      AnimalSpeciesAvatar(
                        key: const Key('profile-species-emoji-banner'),
                        species: animal.species,
                        width: double.infinity,
                        height: 156,
                        borderRadius: 18,
                        emojiSize: 68,
                        label: animal.speciesDisplayLabel,
                        showSpeciesLabel: true,
                      ),
                      const SizedBox(height: 14),

                      // Title & Badges
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  animal.tag,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.headlineMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${animal.breed} ${animal.speciesDisplayLabel} · ${animal.sex.label}'
                                  '${animal.legacyName != null ? ' · ${animal.legacyName}' : ''}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _StatusBadge.health(animal.healthStatus),
                              if (!animal.isActive) ...[
                                const SizedBox(height: 6),
                                _StatusBadge.lifecycle(animal.lifecycleStatus),
                              ],
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Quick Summary Strip (matching 22 Animal Profile.pdf)
                      AppCard(
                        child: Row(
                          children: [
                            _StatCell(label: 'Age', value: ageText),
                            _StatCell(label: 'Sex', value: animal.sex.label),
                            if (animal.sex == AnimalSex.female)
                              _StatCell(
                                label: 'Lactation',
                                value: animal.lactationNumber != null
                                    ? '#${animal.lactationNumber}'
                                    : '—',
                              ),
                            _StatCell(
                              label: 'Stall',
                              value: animal.herdStall ?? '—',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Identity & Details Card
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _CardTitle('Identity & details'),
                            const SizedBox(height: 10),
                            _DetailRow('Tag number', animal.tag),
                            _DetailRow('Species', animal.speciesDisplayLabel),
                            _DetailRow('Breed', animal.breed),
                            _DetailRow('Sex', animal.sex.label),
                            _DetailRow(
                              'Date of birth',
                              animal.dateOfBirth != null
                                  ? '${formatDisplayIsoDate(animal.dateOfBirth)} ($ageText)'
                                  : 'Not recorded',
                            ),
                            _DetailRow(
                              'Herd / stall',
                              animal.herdStall ?? 'Unassigned',
                            ),
                            _DetailRow(
                              'Health status',
                              animal.healthStatus.label,
                            ),
                            _DetailRow(
                              'Lifecycle status',
                              animal.lifecycleStatus.label,
                            ),
                            if (animal.sex == AnimalSex.female) ...[
                              _DetailRow(
                                'Reproductive status',
                                animal.reproductiveStatus?.label ??
                                    'Not recorded',
                              ),
                              _DetailRow(
                                'Lactation number',
                                animal.lactationNumber?.toString() ??
                                    'Not recorded',
                              ),
                            ],
                            _DetailRow(
                              'Milk teeth',
                              animal.milkTeeth ?? 'Not recorded',
                            ),
                            _DetailRow(
                              'Sire / Father',
                              animal.sireInfo ?? 'Not recorded',
                            ),
                            _DetailRow(
                              'Dam / Mother',
                              animal.damInfo ?? 'Not recorded',
                            ),
                            if (animal.notes != null &&
                                animal.notes!.trim().isNotEmpty)
                              _DetailRow('Notes', animal.notes!.trim()),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Origin & Purchase Card
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _CardTitle('Origin & purchase'),
                            const SizedBox(height: 10),
                            _DetailRow('Origin', animal.origin.label),
                            if (animal.origin == AnimalOrigin.purchased) ...[
                              _DetailRow(
                                'Purchase date',
                                animal.purchaseDate != null
                                    ? formatDisplayIsoDate(animal.purchaseDate)
                                    : 'Not recorded',
                              ),
                              _DetailRow(
                                'Purchase price',
                                animal.purchasePriceMinor != null
                                    ? formatCurrencyMinor(
                                        currency,
                                        animal.purchasePriceMinor!,
                                      )
                                    : 'Not recorded',
                              ),
                              _DetailRow(
                                'Paid amount',
                                animal.paidAmountMinor != null
                                    ? formatCurrencyMinor(
                                        currency,
                                        animal.paidAmountMinor!,
                                      )
                                    : 'Not recorded',
                              ),
                              if (animal.outstandingAmountMinor != null)
                                _DetailRow(
                                  'Outstanding amount',
                                  formatCurrencyMinor(
                                    currency,
                                    animal.outstandingAmountMinor!,
                                  ),
                                  valueColor: animal.outstandingAmountMinor! > 0
                                      ? AppColors.warning
                                      : AppColors.success,
                                ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Milk Production Section (Female animals only)
                      if (animal.sex == AnimalSex.female) ...[
                        _AnimalProfileMilkCard(
                          animalId: animal.id,
                          unit: switch ((farm?.milkDisplayUnit ?? 'Litres')
                              .toLowerCase()) {
                            'kg' || 'kilograms' => 'kg',
                            'gallons' => 'gal',
                            _ => 'L',
                          },
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Activity & History Preview Card
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const _CardTitle('Recent activity'),
                                TextButton(
                                  key: const Key('profile-view-history-button'),
                                  onPressed: () => context.push(
                                    AppRoutes.animalHistoryPath(animal.id),
                                  ),
                                  child: const Text('Full history'),
                                ),
                              ],
                            ),
                            if (historyAsync.isLoading)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Center(
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ),
                              )
                            else if (history.isEmpty)
                              const Padding(
                                padding: EdgeInsets.only(top: 4, bottom: 4),
                                child: Text(
                                  'No activity recorded yet. Future edits and status updates will appear here.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              )
                            else
                              Column(
                                children: [
                                  for (final item in history.take(3))
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            margin: const EdgeInsets.only(
                                              top: 5,
                                              right: 10,
                                            ),
                                            decoration: const BoxDecoration(
                                              color: AppColors.primary,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              item.description,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: AppColors.textPrimary,
                                              ),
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
                      const SizedBox(height: 14),

                      // Record Timestamps
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _CardTitle('Record info'),
                            const SizedBox(height: 10),
                            _DetailRow(
                              'Created',
                              _formatTimestamp(animal.createdAt),
                            ),
                            _DetailRow(
                              'Last updated',
                              _formatTimestamp(animal.updatedAt),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value, {this.valueColor});
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 132,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ),
      ],
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  factory _StatusBadge.health(AnimalHealthStatus status) {
    final (bg, fg) = switch (status) {
      AnimalHealthStatus.healthy => (
        AppColors.successSurface,
        AppColors.success,
      ),
      AnimalHealthStatus.sick => (const Color(0xFFFEE2E2), AppColors.danger),
      AnimalHealthStatus.recovering => (
        const Color(0xFFFEF3C7),
        AppColors.warning,
      ),
      AnimalHealthStatus.quarantine => (
        AppColors.informationSurface,
        AppColors.primary,
      ),
    };
    return _StatusBadge(label: status.label, bg: bg, fg: fg);
  }

  factory _StatusBadge.lifecycle(AnimalLifecycleStatus status) {
    final (bg, fg) = switch (status) {
      AnimalLifecycleStatus.active => (
        AppColors.successSurface,
        AppColors.success,
      ),
      AnimalLifecycleStatus.sold => (
        const Color(0xFFFEF3C7),
        AppColors.warning,
      ),
      AnimalLifecycleStatus.deceased => (
        const Color(0xFFFEE2E2),
        AppColors.danger,
      ),
      AnimalLifecycleStatus.archived => (
        const Color(0xFFE2E8F0),
        AppColors.textSecondary,
      ),
    };
    return _StatusBadge(label: status.label, bg: bg, fg: fg);
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
    ),
  );
}

class _AnimalProfileMilkCard extends ConsumerWidget {
  const _AnimalProfileMilkCard({required this.animalId, required this.unit});

  final String animalId;
  final String unit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final milkAsync = ref.watch(animalMilkRecordsProvider(animalId));
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _CardTitle('Milk production'),
              TextButton(
                key: const Key('profile-view-milk-history-button'),
                onPressed: () =>
                    context.push(AppRoutes.animalMilkHistoryPath(animalId)),
                child: const Text('Milk history'),
              ),
            ],
          ),
          milkAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            error: (_, _) => const Text(
              'Milk records unavailable right now.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            data: (records) {
              final analytics = computeMilkAnalytics(records);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _StatCell(
                        label: 'Today',
                        value: formatMlWithUnit(analytics.todayTotalMl, unit),
                      ),
                      _StatCell(
                        label: '7 days',
                        value: formatMlWithUnit(analytics.weeklyTotalMl, unit),
                      ),
                      _StatCell(
                        label: '30 days',
                        value: formatMlWithUnit(analytics.monthlyTotalMl, unit),
                      ),
                    ],
                  ),
                  if (records.isEmpty) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'No milk records logged for this animal yet.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 10),
                    for (final rec in records.take(3))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${formatDisplayIsoDate(rec.localDate)} · ${rec.session.label}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              formatMlWithUnit(rec.volumeMl, unit),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ProfileLoadingState extends StatelessWidget {
  const _ProfileLoadingState();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(AppSpacing.lg),
    children: [
      Container(
        height: 176,
        decoration: BoxDecoration(
          color: AppColors.border.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      const SizedBox(height: 14),
      Container(
        height: 80,
        decoration: BoxDecoration(
          color: AppColors.border.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      const SizedBox(height: 14),
      Container(
        height: 200,
        decoration: BoxDecoration(
          color: AppColors.border.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ],
  );
}
