import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cattle_farm/app/app.dart';
import 'package:cattle_farm/core/errors/app_failure.dart';
import 'package:cattle_farm/core/services/firebase_providers.dart';
import 'package:cattle_farm/features/auth/application/auth_providers.dart';
import 'package:cattle_farm/features/auth/domain/auth_repository.dart';
import 'package:cattle_farm/features/auth/domain/auth_user.dart';
import 'package:cattle_farm/features/dashboard/application/dashboard_providers.dart';
import 'package:cattle_farm/features/dashboard/domain/dashboard_repository.dart';
import 'package:cattle_farm/features/dashboard/domain/dashboard_summary.dart';
import 'package:cattle_farm/features/farms/application/farm_providers.dart';
import 'package:cattle_farm/features/farms/domain/farm.dart';
import 'package:cattle_farm/features/farms/domain/farm_repository.dart';
import 'package:cattle_farm/features/herd/application/herd_providers.dart';
import 'package:cattle_farm/features/herd/domain/animal.dart';
import 'package:cattle_farm/features/herd/domain/animal_history_event.dart';
import 'package:cattle_farm/features/herd/domain/herd_repository.dart';
import 'package:cattle_farm/features/milk/application/milk_providers.dart';
import 'package:cattle_farm/features/milk/domain/milk_record.dart';
import 'package:cattle_farm/features/milk/domain/milk_repository.dart';

class _FakeApp extends Fake implements FirebaseApp {}

class _StaticAuthRepo extends Fake implements AuthRepository {
  _StaticAuthRepo(this.user);
  final AuthUser? user;
  final events = StreamController<AuthUser?>.broadcast();

  @override
  Stream<AuthUser?> sessionChanges() async* {
    yield user;
    yield* events.stream;
  }
}

class _StaticFarmRepo extends Fake implements FarmRepository {
  _StaticFarmRepo(this.farms);
  final List<Farm> farms;

  @override
  Future<List<Farm>> fetchUserFarms(String uid) async => farms;
}

class _StaticDashboardRepo implements DashboardRepository {
  @override
  Future<DashboardSummary> fetchSummary(Farm farm) async =>
      DashboardSummary(farm: farm);
}

class _FullMemoryHerdRepo implements HerdRepository {
  _FullMemoryHerdRepo(
    List<Animal> seed, [
    Map<String, List<AnimalHistoryEvent>>? history,
  ]) : _animals = List<Animal>.from(seed),
       _history = {
         for (final e in (history ?? const {}).entries)
           e.key: List<AnimalHistoryEvent>.from(e.value),
       };

  final List<Animal> _animals;
  final Map<String, List<AnimalHistoryEvent>> _history;

  @override
  Future<List<Animal>> fetchAnimals(String farmId) async =>
      _animals.where((a) => a.farmId == farmId).toList(growable: false);

  @override
  Future<Animal?> fetchAnimalById({
    required String farmId,
    required String animalId,
  }) async {
    for (final a in _animals) {
      if (a.farmId == farmId && a.id == animalId) return a;
    }
    return null;
  }

  @override
  Future<Animal> createAnimal({
    required String farmId,
    required String uid,
    required CreateAnimalInput input,
  }) async {
    final err = input.validate();
    if (err != null) throw AppFailure(FailureKind.validation, err);
    if (_animals.any(
      (a) => a.farmId == farmId && a.normalizedTag == input.normalizedTag,
    )) {
      throw AppFailure(
        FailureKind.validation,
        'Tag ${input.tag.trim()} is already used in this farm.',
      );
    }
    final now = DateTime.now();
    final created = Animal(
      id: 'animal-${_animals.length + 1}',
      farmId: farmId,
      tag: input.tag.trim(),
      normalizedTag: input.normalizedTag,
      species: input.species,
      customSpecies: input.customSpecies,
      sex: input.sex,
      breed: input.breed.trim(),
      herdStall: input.herdStall,
      dateOfBirth: input.dateOfBirth,
      origin: input.origin,
      purchaseDate: input.purchaseDate,
      purchasePriceMinor: input.purchasePriceMinor,
      paidAmountMinor: input.paidAmountMinor,
      outstandingAmountMinor: input.outstandingAmountMinor,
      healthStatus: input.healthStatus,
      reproductiveStatus: input.reproductiveStatus,
      lactationNumber: input.lactationNumber,
      milkTeeth: input.milkTeeth,
      sireInfo: input.sireInfo,
      damInfo: input.damInfo,
      notes: input.notes,
      createdAt: now,
      updatedAt: now,
    );
    _animals.insert(0, created);
    _history[created.id] = [
      AnimalHistoryEvent(
        id: 'h-reg',
        animalId: created.id,
        farmId: farmId,
        eventType: AnimalHistoryEventType.registered,
        description: 'Registered ${created.tag}',
        actorUid: uid,
        occurredAt: now,
      ),
    ];
    return created;
  }

  @override
  Future<Animal> updateAnimal({
    required String farmId,
    required String uid,
    required Animal existing,
    required CreateAnimalInput input,
  }) async {
    final err = input.validate();
    if (err != null) throw AppFailure(FailureKind.validation, err);
    final tagChanged = input.normalizedTag != existing.normalizedTag;
    if (tagChanged &&
        _animals.any(
          (a) =>
              a.farmId == farmId &&
              a.id != existing.id &&
              a.normalizedTag == input.normalizedTag,
        )) {
      throw AppFailure(
        FailureKind.validation,
        'Tag ${input.tag.trim()} is already used in this farm.',
      );
    }
    final drafts = buildAnimalEditHistoryDrafts(
      previous: existing,
      next: input,
    );
    final now = DateTime.now();
    final updated = Animal(
      id: existing.id,
      farmId: farmId,
      tag: input.tag.trim(),
      normalizedTag: input.normalizedTag,
      name: existing.name,
      species: input.species,
      customSpecies: input.customSpecies,
      sex: input.sex,
      breed: input.breed.trim(),
      herdStall: input.herdStall,
      dateOfBirth: input.dateOfBirth,
      origin: input.origin,
      purchaseDate: input.origin == AnimalOrigin.purchased
          ? input.purchaseDate
          : null,
      purchasePriceMinor: input.origin == AnimalOrigin.purchased
          ? input.purchasePriceMinor
          : null,
      paidAmountMinor: input.origin == AnimalOrigin.purchased
          ? input.paidAmountMinor
          : null,
      outstandingAmountMinor: input.outstandingAmountMinor,
      healthStatus: input.healthStatus,
      reproductiveStatus: input.sex == AnimalSex.female
          ? input.reproductiveStatus
          : null,
      lactationNumber: input.sex == AnimalSex.female
          ? input.lactationNumber
          : null,
      milkTeeth: input.milkTeeth,
      sireInfo: input.sireInfo,
      damInfo: input.damInfo,
      notes: input.notes,
      lifecycleStatus: existing.lifecycleStatus,
      createdAt: existing.createdAt,
      updatedAt: now,
    );
    final idx = _animals.indexWhere((a) => a.id == existing.id);
    if (idx >= 0) _animals[idx] = updated;
    final list = _history.putIfAbsent(existing.id, () => []);
    for (final d in drafts) {
      list.insert(
        0,
        AnimalHistoryEvent(
          id: 'h-${list.length + 1}',
          animalId: existing.id,
          farmId: farmId,
          eventType: d.eventType,
          description: d.description,
          oldValues: d.oldValues,
          newValues: d.newValues,
          actorUid: uid,
          occurredAt: now,
        ),
      );
    }
    return updated;
  }

  @override
  Future<Animal> updateLifecycleStatus({
    required String farmId,
    required String uid,
    required Animal existing,
    required AnimalLifecycleStatus newStatus,
    String? reason,
  }) async {
    final now = DateTime.now();
    final updated = Animal(
      id: existing.id,
      farmId: farmId,
      tag: existing.tag,
      normalizedTag: existing.normalizedTag,
      name: existing.name,
      species: existing.species,
      customSpecies: existing.customSpecies,
      sex: existing.sex,
      breed: existing.breed,
      herdStall: existing.herdStall,
      dateOfBirth: existing.dateOfBirth,
      origin: existing.origin,
      purchaseDate: existing.purchaseDate,
      purchasePriceMinor: existing.purchasePriceMinor,
      paidAmountMinor: existing.paidAmountMinor,
      outstandingAmountMinor: existing.outstandingAmountMinor,
      healthStatus: existing.healthStatus,
      reproductiveStatus: existing.reproductiveStatus,
      lactationNumber: existing.lactationNumber,
      milkTeeth: existing.milkTeeth,
      sireInfo: existing.sireInfo,
      damInfo: existing.damInfo,
      notes: existing.notes,
      lifecycleStatus: newStatus,
      createdAt: existing.createdAt,
      updatedAt: now,
    );
    final idx = _animals.indexWhere((a) => a.id == existing.id);
    if (idx >= 0) _animals[idx] = updated;
    final list = _history.putIfAbsent(existing.id, () => []);
    list.insert(
      0,
      AnimalHistoryEvent(
        id: 'h-lc-${list.length + 1}',
        animalId: existing.id,
        farmId: farmId,
        eventType: AnimalHistoryEventType.lifecycleChanged,
        description:
            'Status changed from ${existing.lifecycleStatus.label} to ${newStatus.label}${reason != null ? ' — $reason' : ''}',
        actorUid: uid,
        occurredAt: now,
      ),
    );
    return updated;
  }

  @override
  Future<List<AnimalHistoryEvent>> fetchAnimalHistory({
    required String farmId,
    required String animalId,
  }) async =>
      List<AnimalHistoryEvent>.unmodifiable(_history[animalId] ?? const []);
}

class _EmptyMilkRepo extends Fake implements MilkRepository {
  @override
  Future<List<MilkRecord>> fetchAnimalMilkRecords({
    required String farmId,
    required String animalId,
  }) async => const <MilkRecord>[];
}

const _user = AuthUser(
  uid: 'owner-1',
  email: 'owner@farm.pk',
  displayName: 'Ahmed Khan',
  emailVerified: true,
);

const _farm = Farm(
  id: 'farm-1',
  name: 'Chaudhary farm',
  ownerUid: 'owner-1',
  ownerName: 'Ahmed Khan',
  cityDistrict: 'Rawalpindi',
  milkDisplayUnit: 'Litres',
  currency: 'PKR',
  timezone: 'Asia/Karachi',
);

void main() {
  test(
    'calculateAgeLabel and buildAnimalEditHistoryDrafts produce accurate results',
    () {
      expect(
        calculateAgeLabel('2024-06-15', now: DateTime(2026, 12, 29)),
        '2y 6m',
      );
      expect(
        calculateAgeLabel('2026-12-29', now: DateTime(2026, 12, 29)),
        'Newborn',
      );
      expect(
        calculateAgeLabel('2028-01-01', now: DateTime(2026, 12, 29)),
        isNull,
      );

      const prev = Animal(
        id: 'a1',
        farmId: 'farm-1',
        tag: '001',
        normalizedTag: '001',
        species: AnimalSpecies.cow,
        sex: AnimalSex.female,
        breed: 'Sahiwal',
        herdStall: 'Shed A',
        origin: AnimalOrigin.bornOnFarm,
        healthStatus: AnimalHealthStatus.healthy,
      );
      const next = CreateAnimalInput(
        tag: '002',
        species: AnimalSpecies.cow,
        sex: AnimalSex.female,
        breed: 'Holstein',
        herdStall: 'Shed B',
        origin: AnimalOrigin.purchased,
        purchasePriceMinor: 25000000,
        paidAmountMinor: 10000000,
        healthStatus: AnimalHealthStatus.sick,
        reproductiveStatus: ReproductiveStatus.pregnant,
      );
      final drafts = buildAnimalEditHistoryDrafts(previous: prev, next: next);
      final types = drafts.map((d) => d.eventType).toSet();
      expect(
        types,
        containsAll([
          AnimalHistoryEventType.tagChanged,
          AnimalHistoryEventType.speciesBreedChanged,
          AnimalHistoryEventType.stallChanged,
          AnimalHistoryEventType.healthStatusChanged,
          AnimalHistoryEventType.reproductiveStatusChanged,
          AnimalHistoryEventType.purchaseUpdated,
        ]),
      );
    },
  );

  testWidgets(
    'Animal Profile -> Edit (with tag rename confirmation) -> History timeline -> Lifecycle archive & inactive filtering',
    (tester) async {
      final authRepo = _StaticAuthRepo(_user);
      addTearDown(authRepo.events.close);

      final seed = <Animal>[
        Animal(
          id: 'a1',
          farmId: 'farm-1',
          tag: '001',
          normalizedTag: '001',
          species: AnimalSpecies.cow,
          sex: AnimalSex.female,
          breed: 'Sahiwal',
          herdStall: 'Shed A',
          dateOfBirth: '2024-06-15',
          origin: AnimalOrigin.purchased,
          purchaseDate: '2025-01-10',
          purchasePriceMinor: 28000000,
          paidAmountMinor: 20000000,
          outstandingAmountMinor: 8000000,
          healthStatus: AnimalHealthStatus.healthy,
          reproductiveStatus: ReproductiveStatus.fresh,
          lactationNumber: 2,
          milkTeeth: '4 teeth',
          sireInfo: 'Bull-09',
          damInfo: 'Cow-02',
          notes: 'High yielder',
          createdAt: DateTime(2026, 12, 20),
          updatedAt: DateTime(2026, 12, 28),
        ),
        Animal(
          id: 'a2',
          farmId: 'farm-1',
          tag: '002',
          normalizedTag: '002',
          species: AnimalSpecies.goat,
          sex: AnimalSex.male,
          breed: 'Beetal',
          origin: AnimalOrigin.bornOnFarm,
          healthStatus: AnimalHealthStatus.healthy,
          lifecycleStatus: AnimalLifecycleStatus.sold,
          createdAt: DateTime(2026, 12, 10),
        ),
      ];
      final herdRepo = _FullMemoryHerdRepo(seed);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseInitializationProvider.overrideWith(
              (ref) async => _FakeApp(),
            ),
            authRepositoryProvider.overrideWith((ref) async => authRepo),
            farmRepositoryProvider.overrideWith(
              (ref) async => _StaticFarmRepo(const [_farm]),
            ),
            dashboardRepositoryProvider.overrideWith(
              (ref) async => _StaticDashboardRepo(),
            ),
            herdRepositoryProvider.overrideWith((ref) async => herdRepo),
            milkRepositoryProvider.overrideWith(
              (ref) async => _EmptyMilkRepo(),
            ),
          ],
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Open Herd tab: inactive animal 002 does NOT inflate active count.
      await tester.tap(find.text('Herd'));
      await tester.pumpAndSettle();
      expect(
        find.text('1 animal · 1 healthy · 1 lactating · 1 inactive'),
        findsOneWidget,
      );
      expect(find.text('001'), findsOneWidget);
      expect(find.text('002'), findsNothing);

      // Tap "All 2" chip to view inactive animals too.
      await tester.tap(find.byKey(const Key('herd-chip-all-lifecycle')));
      await tester.pumpAndSettle();
      expect(find.text('002'), findsOneWidget);

      // Open Animal Profile for 001.
      await tester.tap(find.byKey(const Key('animal-tile-a1')));
      await tester.pumpAndSettle();
      expect(find.text('Animal profile'), findsOneWidget);
      final profileScroll = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(
        find.text('PKR 80,000'),
        250,
        scrollable: profileScroll,
      );
      expect(find.text('PKR 280,000'), findsOneWidget);
      expect(find.text('PKR 80,000'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('profile-edit-button')),
        -250,
        scrollable: profileScroll,
      );

      // Edit animal 001 -> rename tag to 009 (triggers confirmation dialog; no photo controls).
      await tester.tap(find.byKey(const Key('profile-edit-button')));
      await tester.pumpAndSettle();
      expect(find.text('Edit animal'), findsOneWidget);
      expect(
        find.byKey(const Key('animal-species-emoji-banner')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('add-animal-photo-button')), findsNothing);
      expect(find.text('Add photo (optional)'), findsNothing);
      expect(find.text('Change or remove photo'), findsNothing);

      await tester.enterText(
        find.byKey(const Key('add-animal-tag-field')),
        '009',
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('save-animal-button')));
      await tester.pumpAndSettle();

      // Confirmation dialog for significant change (tag rename).
      expect(find.text('Confirm profile changes?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-edit-save-button')));
      await tester.pumpAndSettle();

      // Returned to updated profile with new tag 009.
      expect(find.text('Animal profile'), findsOneWidget);
      expect(find.text('009'), findsWidgets);

      // Open full History screen and verify tag_changed event is recorded.
      await tester.scrollUntilVisible(
        find.byKey(const Key('profile-view-history-button')),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(
        find.byKey(const Key('profile-view-history-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile-view-history-button')));
      await tester.pumpAndSettle();
      expect(find.text('Activity & history'), findsOneWidget);
      expect(find.text('Tag changed from 001 to 009'), findsOneWidget);

      // Back to Profile -> archive via Lifecycle menu with confirmation.
      await tester.tap(find.byIcon(Icons.chevron_left_rounded));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('profile-lifecycle-button')),
        -300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.drag(find.byType(Scrollable).last, const Offset(0, 200));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile-lifecycle-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lifecycle-option-archived')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('lifecycle-reason-field')),
        'Test archive',
      );
      await tester.tap(find.byKey(const Key('confirm-lifecycle-button')));
      await tester.pumpAndSettle();
      expect(find.text('Archived'), findsWidgets);
    },
  );
}
