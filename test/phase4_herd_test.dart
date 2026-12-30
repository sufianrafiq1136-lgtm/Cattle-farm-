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
import 'package:cattle_farm/features/herd/domain/herd_repository.dart';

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

class _StaticFarmRepo implements FarmRepository {
  _StaticFarmRepo(this.farms);
  final List<Farm> farms;

  @override
  Future<List<Farm>> fetchUserFarms(String uid) async => farms;

  @override
  Future<Farm> createFarm({
    required String uid,
    required CreateFarmInput input,
  }) => throw UnimplementedError();
}

class _StaticDashboardRepo implements DashboardRepository {
  @override
  Future<DashboardSummary> fetchSummary(Farm farm) async =>
      DashboardSummary(farm: farm);
}

class _InMemoryHerdRepo extends Fake implements HerdRepository {
  _InMemoryHerdRepo([List<Animal>? initial])
    : _animals = List<Animal>.from(initial ?? const []);

  final List<Animal> _animals;
  bool failNextFetch = false;

  @override
  Future<List<Animal>> fetchAnimals(String farmId) async {
    if (failNextFetch) {
      throw const AppFailure(
        FailureKind.network,
        'Check your connection and try again.',
      );
    }
    return _animals.where((a) => a.farmId == farmId).toList(growable: false);
  }

  @override
  Future<Animal> createAnimal({
    required String farmId,
    required String uid,
    required CreateAnimalInput input,
  }) async {
    final err = input.validate();
    if (err != null) throw AppFailure(FailureKind.validation, err);
    final norm = input.normalizedTag;
    final duplicate = _animals.any(
      (a) => a.farmId == farmId && a.normalizedTag == norm,
    );
    if (duplicate) {
      throw AppFailure(
        FailureKind.validation,
        'Tag ${input.tag.trim()} is already used in this farm.',
      );
    }
    final created = Animal(
      id: 'animal-${_animals.length + 1}',
      farmId: farmId,
      tag: input.tag.trim(),
      normalizedTag: norm,
      name: input.name,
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
      reproductiveStatus: input.reproductiveStatus,
      lactationNumber: input.lactationNumber,
      milkTeeth: input.milkTeeth,
      sireInfo: input.sireInfo,
      damInfo: input.damInfo,
      notes: input.notes,
      createdAt: DateTime.now(),
    );
    _animals.insert(0, created);
    return created;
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

final _seedAnimals = <Animal>[
  const Animal(
    id: 'a1',
    farmId: 'farm-1',
    tag: 'CF-014',
    normalizedTag: 'CF-014',
    name: 'Noor',
    species: AnimalSpecies.cow,
    sex: AnimalSex.female,
    breed: 'Sahiwal',
    origin: AnimalOrigin.bornOnFarm,
    healthStatus: AnimalHealthStatus.healthy,
    reproductiveStatus: ReproductiveStatus.fresh,
    lactationNumber: 2,
  ),
  const Animal(
    id: 'a2',
    farmId: 'farm-1',
    tag: 'CF-022',
    normalizedTag: 'CF-022',
    name: 'Moti',
    species: AnimalSpecies.buffalo,
    sex: AnimalSex.female,
    breed: 'Nili-Ravi',
    origin: AnimalOrigin.purchased,
    healthStatus: AnimalHealthStatus.sick,
  ),
  const Animal(
    id: 'a3',
    farmId: 'farm-1',
    tag: 'CF-031',
    normalizedTag: 'CF-031',
    species: AnimalSpecies.goat,
    sex: AnimalSex.male,
    breed: 'Beetal',
    origin: AnimalOrigin.bornOnFarm,
    healthStatus: AnimalHealthStatus.healthy,
  ),
];

void main() {
  test('tag normalization preserves leading zeros and trims whitespace', () {
    expect(normalizeAnimalTag(' 001 '), '001');
    expect(normalizeAnimalTag(' cf 014 '), 'CF-014');
    expect(normalizeAnimalTag('CF_001!'), 'CF_001');
  });

  test('legacy animal records with name remain compatible', () {
    final legacy = Animal.fromMap('a1', 'farm-1', {
      'tag': 'CF-014',
      'normalizedTag': 'CF-014',
      'name': 'Noor',
      'species': 'cow',
      'sex': 'female',
      'breed': 'Sahiwal',
      'origin': 'born_on_farm',
      'healthStatus': 'healthy',
    });
    expect(legacy.tag, 'CF-014');
    expect(legacy.displayName, 'CF-014');
    expect(legacy.legacyName, 'Noor');
  });

  test('date validation rejects future dates and purchase date before DOB', () {
    final now = DateTime(2026, 12, 28);

    // Valid same-day and after-DOB purchase dates
    expect(
      validateAnimalDates(
        dateOfBirth: DateTime(2024, 12, 28),
        purchaseDate: DateTime(2024, 12, 28),
        now: now,
      ),
      isNull,
    );
    expect(
      validateAnimalDates(
        dateOfBirth: DateTime(2024, 12, 28),
        purchaseDate: DateTime(2025, 6, 1),
        now: now,
      ),
      isNull,
    );

    // Observed bug: DOB 28 Dec 2024, Purchase 28 Dec 2011 -> rejected
    expect(
      validateAnimalDates(
        dateOfBirth: DateTime(2024, 12, 28),
        purchaseDate: DateTime(2011, 12, 28),
        now: now,
      ),
      kPurchaseBeforeBirthError,
    );

    // Future dates rejected
    expect(
      validateAnimalDates(dateOfBirth: DateTime(2027, 1, 1), now: now),
      isNotNull,
    );
    expect(
      validateAnimalDates(purchaseDate: DateTime(2027, 1, 1), now: now),
      isNotNull,
    );

    // Enforced inside CreateAnimalInput.validate() as well
    const invalidInput = CreateAnimalInput(
      tag: '001',
      species: AnimalSpecies.cow,
      sex: AnimalSex.female,
      breed: 'Sahiwal',
      origin: AnimalOrigin.purchased,
      healthStatus: AnimalHealthStatus.healthy,
      dateOfBirth: '2024-12-28',
      purchaseDate: '2011-12-28',
    );
    expect(invalidInput.validate(now: now), kPurchaseBeforeBirthError);
  });

  test(
    'financial validation covers fully paid, partial, unpaid, negative, and overpaid',
    () {
      const fullyPaid = CreateAnimalInput(
        tag: '001',
        species: AnimalSpecies.cow,
        sex: AnimalSex.female,
        breed: 'Sahiwal',
        origin: AnimalOrigin.purchased,
        healthStatus: AnimalHealthStatus.healthy,
        purchasePriceMinor: 25000000,
        paidAmountMinor: 25000000,
      );
      expect(fullyPaid.validate(), isNull);
      expect(fullyPaid.outstandingAmountMinor, 0);

      const partial = CreateAnimalInput(
        tag: '002',
        species: AnimalSpecies.cow,
        sex: AnimalSex.female,
        breed: 'Sahiwal',
        origin: AnimalOrigin.purchased,
        healthStatus: AnimalHealthStatus.healthy,
        purchasePriceMinor: 25000000,
        paidAmountMinor: 10000000,
      );
      expect(partial.validate(), isNull);
      expect(partial.outstandingAmountMinor, 15000000);

      const unpaid = CreateAnimalInput(
        tag: '003',
        species: AnimalSpecies.cow,
        sex: AnimalSex.female,
        breed: 'Sahiwal',
        origin: AnimalOrigin.purchased,
        healthStatus: AnimalHealthStatus.healthy,
        purchasePriceMinor: 25000000,
        paidAmountMinor: 0,
      );
      expect(unpaid.validate(), isNull);
      expect(unpaid.outstandingAmountMinor, 25000000);

      const negative = CreateAnimalInput(
        tag: '004',
        species: AnimalSpecies.cow,
        sex: AnimalSex.female,
        breed: 'Sahiwal',
        origin: AnimalOrigin.purchased,
        healthStatus: AnimalHealthStatus.healthy,
        purchasePriceMinor: -100,
      );
      expect(negative.validate(), isNotNull);

      const overpaid = CreateAnimalInput(
        tag: '005',
        species: AnimalSpecies.cow,
        sex: AnimalSex.female,
        breed: 'Sahiwal',
        origin: AnimalOrigin.purchased,
        healthStatus: AnimalHealthStatus.healthy,
        purchasePriceMinor: 10000000,
        paidAmountMinor: 15000000,
      );
      expect(overpaid.validate(), isNotNull);

      // Custom species required when species == other
      const missingCustom = CreateAnimalInput(
        tag: '006',
        species: AnimalSpecies.other,
        sex: AnimalSex.male,
        breed: 'Local',
        origin: AnimalOrigin.bornOnFarm,
        healthStatus: AnimalHealthStatus.healthy,
      );
      expect(missingCustom.validate(), isNotNull);
    },
  );

  testWidgets(
    'Herd screen uses Tag Number as primary identifier and supports search, filters, Cards view, and retry',
    (tester) async {
      final authRepo = _StaticAuthRepo(_user);
      addTearDown(authRepo.events.close);
      final herdRepo = _InMemoryHerdRepo(_seedAnimals)..failNextFetch = true;

      await tester.pumpWidget(
        ProviderScope(
          retry: (retryCount, error) => null,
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
          ],
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Herd'));
      await tester.pumpAndSettle();

      expect(find.text('Could not load herd'), findsOneWidget);
      herdRepo.failNextFetch = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('3 animals · 2 healthy · 1 lactating'), findsOneWidget);
      expect(find.text('CF-014'), findsOneWidget);
      expect(find.text('CF-022'), findsOneWidget);
      expect(find.text('CF-031'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('herd-search-field')), '022');
      await tester.pumpAndSettle();
      expect(find.text('CF-022'), findsOneWidget);
      expect(find.text('CF-014'), findsNothing);

      await tester.enterText(find.byKey(const Key('herd-search-field')), '');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('herd-view-cards')));
      await tester.pumpAndSettle();
      expect(find.byType(GridView), findsOneWidget);
      expect(find.text('CF-031'), findsOneWidget);
    },
  );

  testWidgets(
    'Add Animal screen has emoji species dropdown, dynamic searchable breed dropdown, no Animal Name, financial math, duplicate tag rejection, and saves with leading zeros',
    (tester) async {
      final authRepo = _StaticAuthRepo(_user);
      addTearDown(authRepo.events.close);
      final herdRepo = _InMemoryHerdRepo(_seedAnimals);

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
          ],
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView).first, const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quick-action-add-animal')));
      await tester.pumpAndSettle();

      // Animal Name field is removed; no technical placeholder text shown.
      expect(find.textContaining('Animal name'), findsNothing);
      expect(find.textContaining('local placeholder used'), findsNothing);

      // Species dropdown shows all 6 species with emojis.
      expect(find.text('🐄 Cow'), findsOneWidget);
      await tester.tap(find.byKey(const Key('species-dropdown')));
      await tester.pumpAndSettle();
      for (final species in AnimalSpecies.values) {
        expect(find.text(species.dropdownLabel), findsWidgets);
      }

      // Select Buffalo -> breed picker shows Nili-Ravi, not Holstein.
      await tester.tap(find.text('🐃 Buffalo').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('breed-dropdown')));
      await tester.pumpAndSettle();
      expect(find.text('Nili-Ravi'), findsOneWidget);
      expect(find.text('Holstein'), findsNothing);
      await tester.tap(find.text('Nili-Ravi'));
      await tester.pumpAndSettle();
      expect(find.text('Nili-Ravi'), findsOneWidget);

      // Switching species to Other resets incompatible breed and shows Custom species.
      await tester.tap(find.byKey(const Key('species-dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('🐾 Other').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('custom-species-field')), findsOneWidget);
      expect(find.text('Nili-Ravi'), findsNothing);
      await tester.enterText(
        find.byKey(const Key('custom-species-field')),
        'Yak',
      );

      // Select Custom Breed option.
      await tester.ensureVisible(find.byKey(const Key('breed-dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('breed-dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('breed-option-custom')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('custom-breed-field')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('custom-breed-field')), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('custom-breed-field')),
        'Northern Yak',
      );

      final formScroll = find
          .descendant(of: find.byType(Form), matching: find.byType(Scrollable))
          .first;

      // Purchased origin: partial payment computes outstanding; Born on Farm clears it.
      await tester.scrollUntilVisible(
        find.byKey(const Key('origin-purchased')),
        200,
        scrollable: formScroll,
      );
      await tester.tap(find.byKey(const Key('origin-purchased')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('add-animal-price-field')),
        200,
        scrollable: formScroll,
      );
      await tester.enterText(
        find.byKey(const Key('add-animal-price-field')),
        '250000',
      );
      await tester.enterText(
        find.byKey(const Key('add-animal-paid-field')),
        '150000',
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('add-animal-outstanding-card')),
        150,
        scrollable: formScroll,
      );
      expect(find.text('PKR 100,000'), findsOneWidget);

      // Duplicate tag CF-014 is rejected inline.
      await tester.scrollUntilVisible(
        find.byKey(const Key('add-animal-tag-field')),
        -250,
        scrollable: formScroll,
      );
      await tester.enterText(
        find.byKey(const Key('add-animal-tag-field')),
        'CF-014',
      );
      await tester.tap(find.byKey(const Key('save-animal-button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('already used'), findsOneWidget);

      // Leading-zero tag " 001 " trims and saves cleanly, returning to Herd.
      await tester.enterText(
        find.byKey(const Key('add-animal-tag-field')),
        ' 001 ',
      );
      await tester.tap(find.byKey(const Key('save-animal-button')));
      await tester.pumpAndSettle();

      expect(find.text('Herd'), findsWidgets);
      expect(find.text('001'), findsOneWidget);
      expect(find.text('4 animals · 3 healthy · 1 lactating'), findsOneWidget);
    },
  );
}
