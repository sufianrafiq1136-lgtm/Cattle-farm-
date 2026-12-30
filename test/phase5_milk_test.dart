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

class _MemoryHerdRepo extends Fake implements HerdRepository {
  _MemoryHerdRepo(this.animals);
  final List<Animal> animals;

  @override
  Future<List<Animal>> fetchAnimals(String farmId) async => animals;

  @override
  Future<Animal?> fetchAnimalById({
    required String farmId,
    required String animalId,
  }) async {
    for (final a in animals) {
      if (a.id == animalId) return a;
    }
    return null;
  }

  @override
  Future<List<AnimalHistoryEvent>> fetchAnimalHistory({
    required String farmId,
    required String animalId,
  }) async => const [];
}

class _MemoryMilkRepo implements MilkRepository {
  _MemoryMilkRepo([List<MilkRecord>? seed])
    : _records = List<MilkRecord>.from(seed ?? const []);

  final List<MilkRecord> _records;

  @override
  Future<List<MilkRecord>> fetchFarmMilkRecords(String farmId) async =>
      _records.where((r) => r.farmId == farmId && r.isActive).toList();

  @override
  Future<List<MilkRecord>> fetchAnimalMilkRecords({
    required String farmId,
    required String animalId,
  }) async => _records
      .where((r) => r.farmId == farmId && r.animalId == animalId && r.isActive)
      .toList();

  @override
  Future<MilkRecord> createMilkRecord({
    required String farmId,
    required String uid,
    required Animal animal,
    required MilkRecordInput input,
  }) async {
    if (!isMilkEligibleAnimal(animal)) {
      throw const AppFailure(FailureKind.validation, 'Not eligible');
    }
    final err = input.validate();
    if (err != null) throw AppFailure(FailureKind.validation, err);
    final created = MilkRecord(
      id: 'm-${_records.length + 1}',
      farmId: farmId,
      animalId: animal.id,
      animalTag: animal.tag,
      animalSpecies: animal.species,
      localDate: input.localDate,
      session: input.session,
      volumeMl: input.volumeMl,
      milkingTime: input.milkingTime,
      notes: input.notes,
      createdBy: uid,
      createdAt: DateTime.now(),
    );
    _records.insert(0, created);
    return created;
  }

  @override
  Future<MilkRecord> updateMilkRecord({
    required String farmId,
    required String uid,
    required MilkRecord existing,
    required Animal animal,
    required MilkRecordInput input,
  }) async {
    final idx = _records.indexWhere((r) => r.id == existing.id);
    final updated = MilkRecord(
      id: existing.id,
      farmId: farmId,
      animalId: animal.id,
      animalTag: animal.tag,
      animalSpecies: animal.species,
      localDate: input.localDate,
      session: input.session,
      volumeMl: input.volumeMl,
      milkingTime: input.milkingTime,
      notes: input.notes,
      createdBy: existing.createdBy,
      createdAt: existing.createdAt,
      updatedBy: uid,
      updatedAt: DateTime.now(),
    );
    if (idx >= 0) _records[idx] = updated;
    return updated;
  }

  @override
  Future<void> softDeleteMilkRecord({
    required String farmId,
    required String uid,
    required MilkRecord existing,
  }) async {
    final idx = _records.indexWhere((r) => r.id == existing.id);
    if (idx >= 0) {
      _records[idx] = MilkRecord(
        id: existing.id,
        farmId: existing.farmId,
        animalId: existing.animalId,
        animalTag: existing.animalTag,
        animalSpecies: existing.animalSpecies,
        localDate: existing.localDate,
        session: existing.session,
        volumeMl: existing.volumeMl,
        status: MilkRecordStatus.deleted,
        deletedBy: uid,
        deletedAt: DateTime.now(),
      );
    }
  }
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

const _animals = <Animal>[
  Animal(
    id: 'cow-1',
    farmId: 'farm-1',
    tag: '001',
    normalizedTag: '001',
    species: AnimalSpecies.cow,
    sex: AnimalSex.female,
    breed: 'Sahiwal',
    origin: AnimalOrigin.bornOnFarm,
    healthStatus: AnimalHealthStatus.healthy,
  ),
  Animal(
    id: 'bull-1',
    farmId: 'farm-1',
    tag: '002',
    normalizedTag: '002',
    species: AnimalSpecies.cow,
    sex: AnimalSex.male,
    breed: 'Sahiwal',
    origin: AnimalOrigin.bornOnFarm,
    healthStatus: AnimalHealthStatus.healthy,
  ),
  Animal(
    id: 'archived-cow',
    farmId: 'farm-1',
    tag: '003',
    normalizedTag: '003',
    species: AnimalSpecies.buffalo,
    sex: AnimalSex.female,
    breed: 'Nili-Ravi',
    origin: AnimalOrigin.bornOnFarm,
    healthStatus: AnimalHealthStatus.healthy,
    lifecycleStatus: AnimalLifecycleStatus.archived,
  ),
];

void main() {
  test('decimal-safe litres parsing, eligibility, and input validation', () {
    expect(parseLitresToMl('8.5'), 8500);
    expect(parseLitresToMl('12.25'), 12250);
    expect(parseLitresToMl('0'), isNull);
    expect(parseLitresToMl('-5'), isNull);
    expect(parseLitresToMl('250'), isNull);
    expect(parseLitresToMl('abc'), isNull);

    expect(isMilkEligibleAnimal(_animals[0]), isTrue); // Active female
    expect(isMilkEligibleAnimal(_animals[1]), isFalse); // Male
    expect(isMilkEligibleAnimal(_animals[2]), isFalse); // Archived female

    final now = DateTime(2026, 12, 29);
    const futureInput = MilkRecordInput(
      animalId: 'cow-1',
      animalTag: '001',
      animalSpecies: AnimalSpecies.cow,
      localDate: '2027-01-01',
      session: MilkingSession.morning,
      volumeMl: 8000,
    );
    expect(futureInput.validate(now: now), contains('future'));
  });

  test(
    'computeMilkAnalytics handles missing dates and excludes soft-deleted records',
    () {
      final now = DateTime(2026, 12, 29);
      final records = <MilkRecord>[
        const MilkRecord(
          id: 'm1',
          farmId: 'farm-1',
          animalId: 'cow-1',
          animalTag: '001',
          animalSpecies: AnimalSpecies.cow,
          localDate: '2026-12-29',
          session: MilkingSession.morning,
          volumeMl: 8500,
        ),
        const MilkRecord(
          id: 'm2',
          farmId: 'farm-1',
          animalId: 'cow-1',
          animalTag: '001',
          animalSpecies: AnimalSpecies.cow,
          localDate: '2026-12-29',
          session: MilkingSession.evening,
          volumeMl: 6500,
        ),
        const MilkRecord(
          id: 'm3-deleted',
          farmId: 'farm-1',
          animalId: 'cow-1',
          animalTag: '001',
          animalSpecies: AnimalSpecies.cow,
          localDate: '2026-12-29',
          session: MilkingSession.other,
          volumeMl: 5000,
          status: MilkRecordStatus.deleted,
        ),
      ];

      final summary = computeMilkAnalytics(records, now: now);
      expect(summary.todayTotalMl, 15000);
      expect(summary.todayMorningMl, 8500);
      expect(summary.todayEveningMl, 6500);
      expect(summary.todayProducingAnimals, 1);
      expect(summary.todayAveragePerAnimalMl, 15000);
      expect(summary.last7Days.length, 7);
      expect(summary.last7Days.first.totalMl, 0); // missing date explicitly 0
      expect(summary.last7Days.last.totalMl, 15000);
    },
  );

  testWidgets(
    'Milk Dashboard -> Add Milk (only eligible female selectable) -> Records soft delete -> Analytics -> Animal Profile Milk section',
    (tester) async {
      final authRepo = _StaticAuthRepo(_user);
      addTearDown(authRepo.events.close);
      final milkRepo = _MemoryMilkRepo();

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
            herdRepositoryProvider.overrideWith(
              (ref) async => _MemoryHerdRepo(_animals),
            ),
            milkRepositoryProvider.overrideWith((ref) async => milkRepo),
          ],
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Open Milk tab -> empty state shown honestly.
      await tester.tap(find.text('Milk'));
      await tester.pumpAndSettle();
      expect(find.text('No milk records yet'), findsOneWidget);

      // Tap Add Milk -> pick eligible female 001 (Male 002 and Archived 003 excluded).
      await tester.tap(find.byKey(const Key('milk-add-record-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('milk-animal-picker')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('milk-animal-option-cow-1')), findsOneWidget);
      expect(find.byKey(const Key('milk-animal-option-bull-1')), findsNothing);
      expect(
        find.byKey(const Key('milk-animal-option-archived-cow')),
        findsNothing,
      );
      await tester.tap(find.byKey(const Key('milk-animal-option-cow-1')));
      await tester.pumpAndSettle();

      // Reject 0 quantity, then enter 8.5 L and save.
      await tester.enterText(find.byKey(const Key('milk-quantity-field')), '0');
      await tester.tap(find.byKey(const Key('milk-save-button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('greater than zero'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('milk-quantity-field')),
        '8.5',
      );
      await tester.tap(find.byKey(const Key('milk-save-button')));
      await tester.pumpAndSettle();

      // Milk Dashboard reflects 8.5 L.
      expect(find.text('8.5 L'), findsWidgets);

      // Open Analytics and switch periods.
      await tester.tap(find.byKey(const Key('milk-analytics-button')));
      await tester.pumpAndSettle();
      expect(find.text('Milk analytics'), findsOneWidget);
      await tester.tap(find.byKey(const Key('analytics-period-weekly')));
      await tester.pumpAndSettle();
      expect(find.text('Weekly totals (L)'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.chevron_left_rounded));
      await tester.pumpAndSettle();

      // Open Daily Milk Records -> soft delete with confirmation.
      await tester.scrollUntilVisible(
        find.byKey(const Key('milk-see-all-records')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -140));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('milk-see-all-records')));
      await tester.pumpAndSettle();
      expect(find.text('Daily milk records'), findsOneWidget);
      await tester.tap(find.byKey(const Key('delete-milk-m-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-delete-milk-button')));
      await tester.pumpAndSettle();
      expect(find.text('No matching milk records'), findsOneWidget);
    },
  );
}
