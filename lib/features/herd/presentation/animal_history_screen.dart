import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../application/herd_providers.dart';
import '../domain/animal_history_event.dart';
import 'animal_species_avatar.dart';

class AnimalHistoryScreen extends ConsumerStatefulWidget {
  const AnimalHistoryScreen({super.key, required this.animalId});
  final String animalId;

  @override
  ConsumerState<AnimalHistoryScreen> createState() =>
      _AnimalHistoryScreenState();
}

class _AnimalHistoryScreenState extends ConsumerState<AnimalHistoryScreen> {
  AnimalHistoryCategory _selectedCategory = AnimalHistoryCategory.all;

  bool _isToday(DateTime? dt) {
    if (dt == null) return false;
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  String _formatEventTime(DateTime? dt) {
    if (dt == null) return '—';
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    if (_isToday(dt)) return '$h:$m';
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
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final animal = ref.watch(animalByIdProvider(widget.animalId)).asData?.value;
    final historyAsync = ref.watch(animalHistoryProvider(widget.animalId));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                ref.invalidate(animalHistoryProvider(widget.animalId));
                await ref.read(animalHistoryProvider(widget.animalId).future);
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
                              context.go(
                                AppRoutes.animalProfilePath(widget.animalId),
                              );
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
                          'Activity & history',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  if (animal != null) ...[
                    AppCard(
                      child: Row(
                        children: [
                          AnimalSpeciesAvatar(
                            species: animal.species,
                            width: 48,
                            height: 48,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  animal.tag,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${animal.breed} ${animal.speciesDisplayLabel}'
                                  '${animal.ageLabel() != null ? ' · ${animal.ageLabel()}' : ''}',
                                  style: const TextStyle(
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
                    const SizedBox(height: 12),
                  ],

                  // Category filter chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final cat in AnimalHistoryCategory.values) ...[
                          Material(
                            color: _selectedCategory == cat
                                ? AppColors.primary
                                : AppColors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                              side: BorderSide(
                                color: _selectedCategory == cat
                                    ? AppColors.primary
                                    : AppColors.border,
                              ),
                            ),
                            child: InkWell(
                              key: Key('history-filter-${cat.value}'),
                              borderRadius: BorderRadius.circular(999),
                              onTap: () =>
                                  setState(() => _selectedCategory = cat),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                child: Text(
                                  cat.label,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _selectedCategory == cat
                                        ? AppColors.surface
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  historyAsync.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (error, _) => AppCard(
                      child: Column(
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            size: 32,
                            color: AppColors.danger,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            error is AppFailure
                                ? error.message
                                : 'Could not load activity history.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          AppButton(
                            label: 'Try again',
                            onPressed: () => ref.invalidate(
                              animalHistoryProvider(widget.animalId),
                            ),
                          ),
                        ],
                      ),
                    ),
                    data: (events) {
                      final filtered =
                          _selectedCategory == AnimalHistoryCategory.all
                          ? events
                          : events
                                .where(
                                  (e) =>
                                      e.eventType.category == _selectedCategory,
                                )
                                .toList(growable: false);

                      if (filtered.isEmpty) {
                        return AppCard(
                          child: Column(
                            children: [
                              const Icon(
                                Icons.history_rounded,
                                size: 36,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'No history events yet',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Profile edits, tag updates, and lifecycle changes will appear here chronologically.',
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

                      final todayEvents = filtered
                          .where((e) => _isToday(e.occurredAt))
                          .toList(growable: false);
                      final earlierEvents = filtered
                          .where((e) => !_isToday(e.occurredAt))
                          .toList(growable: false);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (todayEvents.isNotEmpty) ...[
                            _TimelineGroupCard(
                              title: 'Today',
                              events: todayEvents,
                              formatTime: _formatEventTime,
                            ),
                            const SizedBox(height: 14),
                          ],
                          if (earlierEvents.isNotEmpty)
                            _TimelineGroupCard(
                              title: 'Earlier',
                              events: earlierEvents,
                              formatTime: _formatEventTime,
                            ),
                        ],
                      );
                    },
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

class _TimelineGroupCard extends StatelessWidget {
  const _TimelineGroupCard({
    required this.title,
    required this.events,
    required this.formatTime,
  });

  final String title;
  final List<AnimalHistoryEvent> events;
  final String Function(DateTime?) formatTime;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < events.length; i++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(top: 6, right: 10),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      events[i].description,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      events[i].eventType.label,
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
                formatTime(events[i].occurredAt),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          if (i < events.length - 1) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 10),
          ],
        ],
      ],
    ),
  );
}
