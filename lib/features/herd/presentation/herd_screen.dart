import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../application/herd_providers.dart';
import '../domain/animal.dart';
import 'animal_species_avatar.dart';

enum _HerdViewMode { list, cards }

enum HerdSortOption {
  newest('Newest'),
  oldest('Oldest'),
  tag('Tag number'),
  species('Species');

  const HerdSortOption(this.label);
  final String label;
}

class HerdScreen extends ConsumerStatefulWidget {
  const HerdScreen({super.key});

  @override
  ConsumerState<HerdScreen> createState() => _HerdScreenState();
}

class _HerdScreenState extends ConsumerState<HerdScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  AnimalSpecies? _selectedSpecies;
  String? _selectedBreed;
  AnimalSex? _selectedSex;
  AnimalHealthStatus? _selectedStatus;
  AnimalLifecycleStatus? _selectedLifecycle = AnimalLifecycleStatus.active;
  String? _selectedStall;
  HerdSortOption _sortOption = HerdSortOption.newest;
  _HerdViewMode _viewMode = _HerdViewMode.list;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int get _activeFilterCount =>
      (_selectedSpecies != null ? 1 : 0) +
      (_selectedBreed != null ? 1 : 0) +
      (_selectedSex != null ? 1 : 0) +
      (_selectedStatus != null ? 1 : 0) +
      (_selectedLifecycle != AnimalLifecycleStatus.active ? 1 : 0) +
      (_selectedStall != null ? 1 : 0);

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _query = '';
      _selectedSpecies = null;
      _selectedBreed = null;
      _selectedSex = null;
      _selectedStatus = null;
      _selectedLifecycle = AnimalLifecycleStatus.active;
      _selectedStall = null;
      _sortOption = HerdSortOption.newest;
    });
  }

  List<Animal> _applyFiltersAndSort(List<Animal> animals) {
    final q = _query.trim().toLowerCase();
    final list = animals.where((a) {
      if (_selectedLifecycle != null &&
          a.lifecycleStatus != _selectedLifecycle) {
        return false;
      }
      if (_selectedSpecies != null && a.species != _selectedSpecies) {
        return false;
      }
      if (_selectedBreed != null && a.breed != _selectedBreed) {
        return false;
      }
      if (_selectedSex != null && a.sex != _selectedSex) {
        return false;
      }
      if (_selectedStatus != null && a.healthStatus != _selectedStatus) {
        return false;
      }
      if (_selectedStall != null && (a.herdStall ?? '') != _selectedStall) {
        return false;
      }
      if (q.isNotEmpty) {
        final matchesTag = a.tag.toLowerCase().contains(q);
        final matchesName = (a.name ?? '').toLowerCase().contains(q);
        if (!matchesTag && !matchesName) return false;
      }
      return true;
    }).toList();

    switch (_sortOption) {
      case HerdSortOption.newest:
        list.sort((a, b) {
          final ta = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final tb = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return tb.compareTo(ta);
        });
      case HerdSortOption.oldest:
        list.sort((a, b) {
          final ta = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final tb = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return ta.compareTo(tb);
        });
      case HerdSortOption.tag:
        list.sort((a, b) => a.tag.toLowerCase().compareTo(b.tag.toLowerCase()));
      case HerdSortOption.species:
        list.sort((a, b) {
          final cmp = a.speciesDisplayLabel.compareTo(b.speciesDisplayLabel);
          return cmp != 0
              ? cmp
              : a.tag.toLowerCase().compareTo(b.tag.toLowerCase());
        });
    }
    return list;
  }

  Future<void> _openFilterSheet(List<Animal> allAnimals) async {
    var draftSpecies = _selectedSpecies;
    var draftBreed = _selectedBreed;
    var draftSex = _selectedSex;
    var draftStatus = _selectedStatus;
    var draftLifecycle = _selectedLifecycle;
    var draftStall = _selectedStall;
    var draftSort = _sortOption;

    final availableBreeds =
        allAnimals
            .map((a) => a.breed)
            .where((b) => b.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final availableStalls =
        allAnimals
            .map((a) => (a.herdStall ?? '').trim())
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList()
          ..sort();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => SafeArea(
          top: false,
          child: DraggableScrollableSheet(
            initialChildSize: 0.78,
            minChildSize: 0.5,
            maxChildSize: 0.92,
            expand: false,
            builder: (context, scrollController) => SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Filters & sort',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      TextButton(
                        key: const Key('filter-clear-all-button'),
                        onPressed: () {
                          setModalState(() {
                            draftSpecies = null;
                            draftBreed = null;
                            draftSex = null;
                            draftStatus = null;
                            draftLifecycle = AnimalLifecycleStatus.active;
                            draftStall = null;
                            draftSort = HerdSortOption.newest;
                          });
                        },
                        child: const Text('Clear all'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  const _SheetSectionLabel('Sort by'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final opt in HerdSortOption.values)
                        _FilterPill(
                          key: Key('sort-${opt.name}'),
                          label: opt.label,
                          selected: draftSort == opt,
                          onTap: () => setModalState(() => draftSort = opt),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  const _SheetSectionLabel('Lifecycle status'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FilterPill(
                        key: const Key('filter-lifecycle-all'),
                        label: 'All',
                        selected: draftLifecycle == null,
                        onTap: () => setModalState(() => draftLifecycle = null),
                      ),
                      for (final lc in AnimalLifecycleStatus.values)
                        _FilterPill(
                          key: Key('filter-lifecycle-${lc.value}'),
                          label: lc.label,
                          selected: draftLifecycle == lc,
                          onTap: () => setModalState(() => draftLifecycle = lc),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  const _SheetSectionLabel('Species'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FilterPill(
                        label: 'All',
                        selected: draftSpecies == null,
                        onTap: () => setModalState(() => draftSpecies = null),
                      ),
                      for (final species in AnimalSpecies.values)
                        _FilterPill(
                          label: species.dropdownLabel,
                          selected: draftSpecies == species,
                          onTap: () =>
                              setModalState(() => draftSpecies = species),
                        ),
                    ],
                  ),
                  if (availableBreeds.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const _SheetSectionLabel('Breed'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _FilterPill(
                          label: 'All',
                          selected: draftBreed == null,
                          onTap: () => setModalState(() => draftBreed = null),
                        ),
                        for (final breed in availableBreeds)
                          _FilterPill(
                            label: breed,
                            selected: draftBreed == breed,
                            onTap: () =>
                                setModalState(() => draftBreed = breed),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),

                  const _SheetSectionLabel('Sex'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FilterPill(
                        label: 'All',
                        selected: draftSex == null,
                        onTap: () => setModalState(() => draftSex = null),
                      ),
                      for (final sex in AnimalSex.values)
                        _FilterPill(
                          label: sex.label,
                          selected: draftSex == sex,
                          onTap: () => setModalState(() => draftSex = sex),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  const _SheetSectionLabel('Health status'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FilterPill(
                        label: 'All',
                        selected: draftStatus == null,
                        onTap: () => setModalState(() => draftStatus = null),
                      ),
                      for (final status in AnimalHealthStatus.values)
                        _FilterPill(
                          label: status.label,
                          selected: draftStatus == status,
                          onTap: () =>
                              setModalState(() => draftStatus = status),
                        ),
                    ],
                  ),
                  if (availableStalls.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const _SheetSectionLabel('Herd / stall'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _FilterPill(
                          label: 'All',
                          selected: draftStall == null,
                          onTap: () => setModalState(() => draftStall = null),
                        ),
                        for (final stall in availableStalls)
                          _FilterPill(
                            label: stall,
                            selected: draftStall == stall,
                            onTap: () =>
                                setModalState(() => draftStall = stall),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 22),

                  AppButton(
                    key: const Key('apply-filters-button'),
                    label: 'Apply filters',
                    onPressed: () {
                      setState(() {
                        _selectedSpecies = draftSpecies;
                        _selectedBreed = draftBreed;
                        _selectedSex = draftSex;
                        _selectedStatus = draftStatus;
                        _selectedLifecycle = draftLifecycle;
                        _selectedStall = draftStall;
                        _sortOption = draftSort;
                      });
                      Navigator.of(context).pop();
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

  @override
  Widget build(BuildContext context) {
    final animalsAsync = ref.watch(farmAnimalsProvider);
    final animals = animalsAsync.asData?.value ?? const <Animal>[];
    final activeAnimals = animals.where((a) => a.isActive).toList();
    final inactiveCount = animals.length - activeAnimals.length;
    final filtered = _applyFiltersAndSort(animals);

    final healthyCount = activeAnimals
        .where((a) => a.healthStatus == AnimalHealthStatus.healthy)
        .length;
    final sickCount = activeAnimals
        .where((a) => a.healthStatus == AnimalHealthStatus.sick)
        .length;
    final lactatingCount = activeAnimals.where((a) => a.isLactating).length;
    final subtitle = animalsAsync.isLoading
        ? 'Loading herd...'
        : animals.isEmpty
        ? '0 animals registered'
        : '${activeAnimals.length} ${activeAnimals.length == 1 ? 'animal' : 'animals'} · $healthyCount healthy'
              '${lactatingCount > 0 ? ' · $lactatingCount lactating' : ''}'
              '${inactiveCount > 0 ? ' · $inactiveCount inactive' : ''}';

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              ref.invalidate(farmAnimalsProvider);
              await ref.read(farmAnimalsProvider.future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              children: [
                // Header
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Herd',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Semantics(
                      button: true,
                      label: 'Add animal',
                      child: Material(
                        color: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: InkWell(
                          key: const Key('herd-add-animal-button'),
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => context.push(AppRoutes.addAnimal),
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(
                              Icons.add_rounded,
                              color: AppColors.textPrimary,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Search + Filter button
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('herd-search-field'),
                        controller: _searchController,
                        onChanged: (value) => setState(() => _query = value),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Search tag number',
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: AppColors.textSecondary,
                            size: 20,
                          ),
                          suffixIcon: _query.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: AppColors.textSecondary,
                                  ),
                                )
                              : null,
                          filled: true,
                          fillColor: AppColors.surface,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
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
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Semantics(
                      button: true,
                      label: 'Filter and sort animals',
                      child: Material(
                        color:
                            _activeFilterCount > 0 ||
                                _sortOption != HerdSortOption.newest
                            ? AppColors.informationSurface
                            : AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color:
                                _activeFilterCount > 0 ||
                                    _sortOption != HerdSortOption.newest
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: InkWell(
                          key: const Key('herd-filter-button'),
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _openFilterSheet(animals),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Icon(
                                  Icons.tune_rounded,
                                  color: _activeFilterCount > 0
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                  size: 22,
                                ),
                                if (_activeFilterCount > 0)
                                  Positioned(
                                    top: 6,
                                    right: 6,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        '$_activeFilterCount',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.surface,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // List / Cards segmented toggle
                _ViewModeToggle(
                  mode: _viewMode,
                  onChanged: (mode) => setState(() => _viewMode = mode),
                ),
                const SizedBox(height: 12),

                // Quick filter chips (Active / Inactive / Species / Sick)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterPill(
                        label: 'Active ${activeAnimals.length}',
                        selected:
                            _selectedLifecycle ==
                                AnimalLifecycleStatus.active &&
                            _selectedSpecies == null &&
                            _selectedStatus == null,
                        onTap: () => setState(() {
                          _selectedLifecycle = AnimalLifecycleStatus.active;
                          _selectedSpecies = null;
                          _selectedStatus = null;
                        }),
                      ),
                      if (inactiveCount > 0) ...[
                        const SizedBox(width: 8),
                        _FilterPill(
                          key: const Key('herd-chip-all-lifecycle'),
                          label: 'All ${animals.length}',
                          selected: _selectedLifecycle == null,
                          onTap: () => setState(() {
                            _selectedLifecycle = _selectedLifecycle == null
                                ? AnimalLifecycleStatus.active
                                : null;
                          }),
                        ),
                      ],
                      for (final species in AnimalSpecies.values) ...[
                        const SizedBox(width: 8),
                        _FilterPill(
                          label:
                              '${species.label} ${activeAnimals.where((a) => a.species == species).length}',
                          selected: _selectedSpecies == species,
                          onTap: () => setState(() {
                            _selectedSpecies = _selectedSpecies == species
                                ? null
                                : species;
                          }),
                        ),
                      ],
                      if (sickCount > 0) ...[
                        const SizedBox(width: 8),
                        _FilterPill(
                          label: 'Sick $sickCount',
                          selected: _selectedStatus == AnimalHealthStatus.sick,
                          onTap: () => setState(() {
                            _selectedStatus =
                                _selectedStatus == AnimalHealthStatus.sick
                                ? null
                                : AnimalHealthStatus.sick;
                          }),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Body
                animalsAsync.when(
                  loading: () => const _HerdLoadingSkeleton(),
                  error: (error, _) => _HerdErrorState(
                    message: error is AppFailure
                        ? error.message
                        : 'Could not load herd records.',
                    onRetry: () => ref.invalidate(farmAnimalsProvider),
                  ),
                  data: (allAnimals) {
                    if (allAnimals.isEmpty) {
                      return _HerdEmptyState(
                        onAddAnimal: () => context.push(AppRoutes.addAnimal),
                      );
                    }
                    if (filtered.isEmpty) {
                      return _NoMatchesState(onClear: _clearFilters);
                    }
                    if (_viewMode == _HerdViewMode.list) {
                      return Column(
                        children: [
                          for (var i = 0; i < filtered.length; i++) ...[
                            _AnimalListTile(
                              animal: filtered[i],
                              onTap: () => context.push(
                                AppRoutes.animalProfilePath(filtered[i].id),
                              ),
                            ),
                            if (i < filtered.length - 1)
                              const SizedBox(height: 10),
                          ],
                        ],
                      );
                    }
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filtered.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.78,
                          ),
                      itemBuilder: (context, index) => _AnimalGridCard(
                        animal: filtered[index],
                        onTap: () => context.push(
                          AppRoutes.animalProfilePath(filtered[index].id),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ViewModeToggle extends StatelessWidget {
  const _ViewModeToggle({required this.mode, required this.onChanged});

  final _HerdViewMode mode;
  final ValueChanged<_HerdViewMode> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.informationSurface,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Expanded(
          child: _ToggleSegment(
            key: const Key('herd-view-list'),
            label: 'List',
            selected: mode == _HerdViewMode.list,
            onTap: () => onChanged(_HerdViewMode.list),
          ),
        ),
        Expanded(
          child: _ToggleSegment(
            key: const Key('herd-view-cards'),
            label: 'Cards',
            selected: mode == _HerdViewMode.cards,
            onTap: () => onChanged(_HerdViewMode.cards),
          ),
        ),
      ],
    ),
  );
}

class _ToggleSegment extends StatelessWidget {
  const _ToggleSegment({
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
    color: selected ? AppColors.surface : Colors.transparent,
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    ),
  );
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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

class _SheetSectionLabel extends StatelessWidget {
  const _SheetSectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
    ),
  );
}

class _HealthStatusBadge extends StatelessWidget {
  const _HealthStatusBadge(this.status);
  final AnimalHealthStatus status;

  @override
  Widget build(BuildContext context) {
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class _LifecycleBadge extends StatelessWidget {
  const _LifecycleBadge(this.status);
  final AnimalLifecycleStatus status;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: const Color(0xFFE2E8F0),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      status.label,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    ),
  );
}

class _AnimalListTile extends ConsumerWidget {
  const _AnimalListTile({required this.animal, required this.onTap});

  final Animal animal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        key: Key('animal-tile-${animal.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              AnimalSpeciesAvatar(
                species: animal.species,
                width: 56,
                height: 56,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      animal.tag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${animal.breed} ${animal.speciesDisplayLabel}'
                      '${animal.legacyName != null ? ' · ${animal.legacyName}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${animal.sex.label}'
                      '${animal.herdStall != null ? ' · ${animal.herdStall}' : ''}',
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _HealthStatusBadge(animal.healthStatus),
                  if (!animal.isActive) ...[
                    const SizedBox(height: 4),
                    _LifecycleBadge(animal.lifecycleStatus),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimalGridCard extends ConsumerWidget {
  const _AnimalGridCard({required this.animal, required this.onTap});

  final Animal animal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SizedBox(
                  width: double.infinity,
                  child: AnimalSpeciesAvatar(
                    species: animal.species,
                    width: double.infinity,
                    height: 96,
                    borderRadius: 12,
                    emojiSize: 42,
                    label: animal.speciesDisplayLabel,
                    showSpeciesLabel: true,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                animal.tag,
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
                '${animal.speciesDisplayLabel} · ${animal.sex.label}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                animal.breed,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  _HealthStatusBadge(animal.healthStatus),
                  if (!animal.isActive) _LifecycleBadge(animal.lifecycleStatus),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HerdEmptyState extends StatelessWidget {
  const _HerdEmptyState({required this.onAddAnimal});
  final VoidCallback onAddAnimal;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: AppColors.informationSurface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: SvgPicture.asset(
              'assets/icons/navigation/nav_herd.svg',
              width: 30,
              height: 30,
              excludeFromSemantics: true,
              colorFilter: const ColorFilter.mode(
                AppColors.primary,
                BlendMode.srcIn,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'No animals registered yet',
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          'Add your first cow, buffalo, goat, sheep, camel, or other livestock to start tracking your herd.',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),
        AppButton(label: 'Add first animal', onPressed: onAddAnimal),
      ],
    ),
  );
}

class _NoMatchesState extends StatelessWidget {
  const _NoMatchesState({required this.onClear});
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      children: [
        const Icon(
          Icons.search_off_rounded,
          size: 36,
          color: AppColors.textSecondary,
        ),
        const SizedBox(height: 10),
        Text(
          'No matching animals',
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          'Try adjusting your search query or clearing active filters.',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 14),
        AppButton(
          label: 'Clear filters',
          variant: AppButtonVariant.secondary,
          onPressed: onClear,
        ),
      ],
    ),
  );
}

class _HerdErrorState extends StatelessWidget {
  const _HerdErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      children: [
        const Icon(Icons.cloud_off_rounded, size: 36, color: AppColors.danger),
        const SizedBox(height: 10),
        Text(
          'Could not load herd',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          message,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 14),
        AppButton(label: 'Try again', onPressed: onRetry),
      ],
    ),
  );
}

class _HerdLoadingSkeleton extends StatelessWidget {
  const _HerdLoadingSkeleton();

  @override
  Widget build(BuildContext context) => Column(
    children: List.generate(
      4,
      (index) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Container(
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.border.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    ),
  );
}
