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
import '../application/milk_providers.dart';
import '../domain/milk_record.dart';
import 'add_milk_screen.dart';

enum _DateFilterPreset { today, yesterday, last7Days, last30Days, all }

class MilkRecordsScreen extends ConsumerStatefulWidget {
  const MilkRecordsScreen({super.key});

  @override
  ConsumerState<MilkRecordsScreen> createState() => _MilkRecordsScreenState();
}

class _MilkRecordsScreenState extends ConsumerState<MilkRecordsScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  _DateFilterPreset _datePreset = _DateFilterPreset.all;
  DateTimeRange? _customRange;
  MilkingSession? _sessionFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: today,
      initialDateRange:
          _customRange ??
          DateTimeRange(
            start: today.subtract(const Duration(days: 6)),
            end: today,
          ),
    );
    if (range != null && mounted) {
      setState(() => _customRange = range);
    }
  }

  Future<void> _confirmSoftDelete(MilkRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete milk record?'),
        content: Text(
          'Remove ${formatMlWithUnit(record.volumeMl)} for ${record.animalTag} on ${formatDisplayIsoDate(record.localDate)} (${record.session.label})? This record will be archived safely and excluded from totals.',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm-delete-milk-button'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.destructiveAction,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ok = await ref
        .read(milkActionsProvider.notifier)
        .softDeleteRecord(record);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Deleted milk record for ${record.animalTag}.'
                : 'Could not delete milk record.',
          ),
        ),
      );
  }

  List<MilkRecord> _filter(List<MilkRecord> records) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final q = _query.trim().toLowerCase();

    return records
        .where((r) {
          if (_sessionFilter != null && r.session != _sessionFilter) {
            return false;
          }
          if (q.isNotEmpty && !r.animalTag.toLowerCase().contains(q)) {
            return false;
          }
          final d = parseIsoDate(r.localDate);
          if (d == null) return false;
          if (_customRange != null) {
            final start = DateTime(
              _customRange!.start.year,
              _customRange!.start.month,
              _customRange!.start.day,
            );
            final end = DateTime(
              _customRange!.end.year,
              _customRange!.end.month,
              _customRange!.end.day,
            );
            return !d.isBefore(start) && !d.isAfter(end);
          }
          return switch (_datePreset) {
            _DateFilterPreset.today => d == today,
            _DateFilterPreset.yesterday =>
              d == today.subtract(const Duration(days: 1)),
            _DateFilterPreset.last7Days => !d.isBefore(
              today.subtract(const Duration(days: 6)),
            ),
            _DateFilterPreset.last30Days => !d.isBefore(
              today.subtract(const Duration(days: 29)),
            ),
            _DateFilterPreset.all => true,
          };
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final farm = ref.watch(activeFarmProvider);
    final recordsAsync = ref.watch(farmMilkRecordsProvider);
    final unit = switch ((farm?.milkDisplayUnit ?? 'Litres').toLowerCase()) {
      'kg' || 'kilograms' => 'kg',
      'gallons' => 'gal',
      _ => 'L',
    };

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
                          'Daily milk records',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      Material(
                        color: _customRange != null
                            ? AppColors.informationSurface
                            : AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: _customRange != null
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _pickDateRange,
                          child: const SizedBox(
                            width: 40,
                            height: 40,
                            child: Icon(
                              Icons.date_range_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async {
                      ref.invalidate(farmMilkRecordsProvider);
                      await ref.read(farmMilkRecordsProvider.future);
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
                        // Search by tag
                        TextField(
                          key: const Key('milk-records-search'),
                          controller: _searchController,
                          onChanged: (v) => setState(() => _query = v),
                          decoration: InputDecoration(
                            hintText: 'Search by animal tag',
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              size: 20,
                            ),
                            filled: true,
                            fillColor: AppColors.surface,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.border,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.border,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Date preset chips
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final p in [
                                (_DateFilterPreset.all, 'All'),
                                (_DateFilterPreset.today, 'Today'),
                                (_DateFilterPreset.yesterday, 'Yesterday'),
                                (_DateFilterPreset.last7Days, '7 days'),
                                (_DateFilterPreset.last30Days, '30 days'),
                              ]) ...[
                                _Chip(
                                  label: p.$2,
                                  selected:
                                      _customRange == null &&
                                      _datePreset == p.$1,
                                  onTap: () => setState(() {
                                    _customRange = null;
                                    _datePreset = p.$1;
                                  }),
                                ),
                                const SizedBox(width: 8),
                              ],
                              if (_customRange != null)
                                _Chip(
                                  label: 'Clear range',
                                  selected: true,
                                  onTap: () =>
                                      setState(() => _customRange = null),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Session filter chips
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _Chip(
                                label: 'All sessions',
                                selected: _sessionFilter == null,
                                onTap: () =>
                                    setState(() => _sessionFilter = null),
                              ),
                              for (final s in MilkingSession.values) ...[
                                const SizedBox(width: 8),
                                _Chip(
                                  key: Key('records-session-${s.value}'),
                                  label: s.label,
                                  selected: _sessionFilter == s,
                                  onTap: () =>
                                      setState(() => _sessionFilter = s),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        recordsAsync.when(
                          loading: () => const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: CircularProgressIndicator(),
                            ),
                          ),
                          error: (error, _) => AppCard(
                            child: Column(
                              children: [
                                Text(
                                  error is AppFailure
                                      ? error.message
                                      : 'Could not load milk records.',
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                AppButton(
                                  label: 'Try again',
                                  onPressed: () =>
                                      ref.invalidate(farmMilkRecordsProvider),
                                ),
                              ],
                            ),
                          ),
                          data: (all) {
                            final filtered = _filter(all);
                            if (filtered.isEmpty) {
                              return AppCard(
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.water_drop_outlined,
                                      size: 34,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'No matching milk records',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Adjust your filters or add a new milking entry.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            // Group chronologically by date with daily totals.
                            final grouped = <String, List<MilkRecord>>{};
                            for (final r in filtered) {
                              grouped.putIfAbsent(r.localDate, () => []).add(r);
                            }
                            final sortedDates = grouped.keys.toList()
                              ..sort((a, b) => b.compareTo(a));

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final dateIso in sortedDates) ...[
                                  _DailyGroupSection(
                                    dateIso: dateIso,
                                    records: grouped[dateIso]!,
                                    unit: unit,
                                    onEdit: (rec) {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              AddMilkScreen(editingRecord: rec),
                                        ),
                                      );
                                    },
                                    onDelete: _confirmSoftDelete,
                                  ),
                                  const SizedBox(height: 14),
                                ],
                              ],
                            );
                          },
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
                    label: '+ Add milk record',
                    onPressed: () => context.push(AppRoutes.addMilk),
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

class _DailyGroupSection extends StatelessWidget {
  const _DailyGroupSection({
    required this.dateIso,
    required this.records,
    required this.unit,
    required this.onEdit,
    required this.onDelete,
  });

  final String dateIso;
  final List<MilkRecord> records;
  final String unit;
  final ValueChanged<MilkRecord> onEdit;
  final ValueChanged<MilkRecord> onDelete;

  @override
  Widget build(BuildContext context) {
    final totalMl = records.fold<int>(0, (s, r) => s + r.volumeMl);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              formatDisplayIsoDate(dateIso),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Total: ${formatMlWithUnit(totalMl, unit)}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final rec in records) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Text(
                  rec.animalSpecies.emoji,
                  style: const TextStyle(fontSize: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rec.animalTag,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${rec.session.label}'
                        '${rec.milkingTime != null ? ' · ${rec.milkingTime}' : ''}'
                        '${rec.notes != null && rec.notes!.isNotEmpty ? ' · ${rec.notes}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatMlWithUnit(rec.volumeMl, unit),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                IconButton(
                  key: Key('edit-milk-${rec.id}'),
                  tooltip: 'Edit record',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onEdit(rec),
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ),
                IconButton(
                  key: Key('delete-milk-${rec.id}'),
                  tooltip: 'Delete record',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onDelete(rec),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppColors.danger,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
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
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.surface : AppColors.textPrimary,
          ),
        ),
      ),
    ),
  );
}
