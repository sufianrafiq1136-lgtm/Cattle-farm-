import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
import 'package:cattle_farm/features/milk/application/milk_providers.dart';
import 'package:cattle_farm/features/milk/domain/milk_record.dart';
import 'package:cattle_farm/features/milk/domain/milk_repository.dart';

class _FakeApp extends Fake implements FirebaseApp {}

class _StaticAuthRepo extends Fake implements AuthRepository {
  _StaticAuthRepo(this.user);
  AuthUser? user;
  final events = StreamController<AuthUser?>.broadcast();

  @override
  Stream<AuthUser?> sessionChanges() async* {
    yield user;
    yield* events.stream;
  }

  @override
  Future<void> signOut() async {
    user = null;
    events.add(null);
  }
}

class _StaticFarmRepo extends Fake implements FarmRepository {
  _StaticFarmRepo(this.farms);
  final List<Farm> farms;

  @override
  Future<List<Farm>> fetchUserFarms(String uid) async => farms;
}

class _ConfigurableDashboardRepo implements DashboardRepository {
  _ConfigurableDashboardRepo(this.loader);
  final Future<DashboardSummary> Function(Farm farm) loader;

  @override
  Future<DashboardSummary> fetchSummary(Farm farm) => loader(farm);
}

const _sampleFarm = Farm(
  id: 'farm-1',
  name: 'Green Valley Farm',
  ownerUid: 'owner-1',
  ownerName: 'Ahmed Khan',
  cityDistrict: 'Rawalpindi',
  estimatedAnimalCount: 86,
  milkDisplayUnit: 'Litres',
  currency: 'PKR',
  timezone: 'Asia/Karachi',
);

const _verifiedUser = AuthUser(
  uid: 'owner-1',
  email: 'owner@example.test',
  displayName: 'Ahmed Khan',
  emailVerified: true,
);

class _EmptyHerdRepo extends Fake implements HerdRepository {
  @override
  Future<List<Animal>> fetchAnimals(String farmId) async => const <Animal>[];
}

class _EmptyMilkRepo extends Fake implements MilkRepository {
  @override
  Future<List<MilkRecord>> fetchFarmMilkRecords(String farmId) async =>
      const <MilkRecord>[];
}

void main() {
  testWidgets(
    'new farm dashboard shows honest zeros and empty states without using estimated animal count',
    (tester) async {
      final authRepo = _StaticAuthRepo(_verifiedUser);
      addTearDown(authRepo.events.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseInitializationProvider.overrideWith(
              (ref) async => _FakeApp(),
            ),
            authRepositoryProvider.overrideWith((ref) async => authRepo),
            farmRepositoryProvider.overrideWith(
              (ref) async => _StaticFarmRepo(const [_sampleFarm]),
            ),
            dashboardRepositoryProvider.overrideWith(
              (ref) async => _ConfigurableDashboardRepo(
                (farm) async => DashboardSummary(farm: farm),
              ),
            ),
          ],
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Green Valley Farm'), findsOneWidget);
      expect(find.text("Today's milk"), findsOneWidget);
      expect(find.text('0 L'), findsOneWidget);
      expect(find.text('Total animals'), findsOneWidget);
      expect(find.text('No animals yet'), findsOneWidget);
      expect(find.text('86'), findsNothing);
      expect(find.text('PKR 0'), findsNWidgets(2));
      expect(find.text('Add milk'), findsOneWidget);
      expect(find.text('Add animal'), findsOneWidget);
      expect(find.text('Feed'), findsOneWidget);
      expect(find.text('Health'), findsOneWidget);
      expect(
        find.textContaining('All clear — no animals needing attention'),
        findsOneWidget,
      );
      expect(find.textContaining('No activity recorded yet'), findsOneWidget);
    },
  );

  testWidgets(
    'dashboard renders real multi-species counts, alerts, and activity',
    (tester) async {
      final authRepo = _StaticAuthRepo(_verifiedUser);
      addTearDown(authRepo.events.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseInitializationProvider.overrideWith(
              (ref) async => _FakeApp(),
            ),
            authRepositoryProvider.overrideWith((ref) async => authRepo),
            farmRepositoryProvider.overrideWith(
              (ref) async => _StaticFarmRepo(const [_sampleFarm]),
            ),
            dashboardRepositoryProvider.overrideWith(
              (ref) async => _ConfigurableDashboardRepo(
                (farm) async => DashboardSummary(
                  farm: farm,
                  totalAnimals: 25,
                  speciesCounts: const {'Cows': 10, 'Goats': 15},
                  lactatingAnimals: 12,
                  healthyAnimals: 24,
                  sickAnimals: 1,
                  todayMilk: 145,
                  morningMilk: 80,
                  eveningMilk: 65,
                  yesterdayMilk: 140,
                  monthlyIncomeMinor: 12500000,
                  monthlyExpensesMinor: 4200000,
                  alerts: const [
                    DashboardAlert(
                      title: 'Check animal tag CF-014',
                      trailing: 'Today',
                      severity: DashboardAlertSeverity.urgent,
                    ),
                  ],
                  recentActivity: const [
                    DashboardActivityItem(
                      title: 'Morning milking logged',
                      subtitle: '80 L recorded',
                      timeLabel: '07:15',
                    ),
                  ],
                ),
              ),
            ),
          ],
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('145 L'), findsOneWidget);
      expect(find.text('25'), findsOneWidget);
      expect(find.text('10 cows · 15 goats'), findsOneWidget);
      expect(find.text('1 sick'), findsOneWidget);
      expect(find.text('PKR 125,000'), findsOneWidget);
      expect(find.text('PKR 42,000'), findsOneWidget);
      expect(find.text('Check animal tag CF-014'), findsOneWidget);
      expect(find.text('Morning milking logged'), findsOneWidget);
    },
  );

  testWidgets('dashboard error state recovers cleanly on retry', (
    tester,
  ) async {
    final authRepo = _StaticAuthRepo(_verifiedUser);
    addTearDown(authRepo.events.close);
    var shouldFail = true;

    await tester.pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          firebaseInitializationProvider.overrideWith(
            (ref) async => _FakeApp(),
          ),
          authRepositoryProvider.overrideWith((ref) async => authRepo),
          farmRepositoryProvider.overrideWith(
            (ref) async => _StaticFarmRepo(const [_sampleFarm]),
          ),
          dashboardRepositoryProvider.overrideWith(
            (ref) async => _ConfigurableDashboardRepo((farm) async {
              if (shouldFail) {
                throw const AppFailure(
                  FailureKind.network,
                  'Check your connection and try again.',
                );
              }
              return DashboardSummary(farm: farm);
            }),
          ),
        ],
        child: const CattleFarmApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load dashboard'), findsOneWidget);
    expect(find.text('Check your connection and try again.'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text("Today's milk"), findsOneWidget);
  });

  testWidgets('5-tab bottom navigation switches tabs and signs out from More', (
    tester,
  ) async {
    final authRepo = _StaticAuthRepo(_verifiedUser);
    addTearDown(authRepo.events.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseInitializationProvider.overrideWith(
            (ref) async => _FakeApp(),
          ),
          authRepositoryProvider.overrideWith((ref) async => authRepo),
          farmRepositoryProvider.overrideWith(
            (ref) async => _StaticFarmRepo(const [_sampleFarm]),
          ),
          dashboardRepositoryProvider.overrideWith(
            (ref) async => _ConfigurableDashboardRepo(
              (farm) async => DashboardSummary(farm: farm),
            ),
          ),
          herdRepositoryProvider.overrideWith((ref) async => _EmptyHerdRepo()),
          milkRepositoryProvider.overrideWith((ref) async => _EmptyMilkRepo()),
        ],
        child: const CattleFarmApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Herd'));
    await tester.pumpAndSettle();
    expect(find.text('No animals registered yet'), findsOneWidget);

    await tester.tap(find.text('Milk'));
    await tester.pumpAndSettle();
    expect(find.text("Today's production"), findsOneWidget);

    await tester.tap(find.text('Finance'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Farm income, expenses'), findsOneWidget);

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Farm overview'), findsOneWidget);

    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Run your dairy farm with clarity'), findsOneWidget);
  });

  testWidgets(
    'quick action tiles and bottom navigation load the approved outline SVG icons, preserve callbacks, and fit narrow/scaled layouts',
    (tester) async {
      final authRepo = _StaticAuthRepo(_verifiedUser);
      addTearDown(authRepo.events.close);

      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseInitializationProvider.overrideWith(
              (ref) async => _FakeApp(),
            ),
            authRepositoryProvider.overrideWith((ref) async => authRepo),
            farmRepositoryProvider.overrideWith(
              (ref) async => _StaticFarmRepo(const [_sampleFarm]),
            ),
            dashboardRepositoryProvider.overrideWith(
              (ref) async => _ConfigurableDashboardRepo(
                (farm) async => DashboardSummary(farm: farm),
              ),
            ),
            herdRepositoryProvider.overrideWith(
              (ref) async => _EmptyHerdRepo(),
            ),
            milkRepositoryProvider.overrideWith(
              (ref) async => _EmptyMilkRepo(),
            ),
          ],
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      final expectedAssets = <String, String>{
        'quick-action-add-milk': 'assets/icons/quick_actions/add_milk.svg',
        'quick-action-add-animal': 'assets/icons/quick_actions/add_animal.svg',
        'quick-action-feed': 'assets/icons/quick_actions/feed_stock.svg',
        'quick-action-health':
            'assets/icons/quick_actions/veterinary_health.svg',
      };

      for (final entry in expectedAssets.entries) {
        final tileFinder = find.byKey(Key(entry.key));
        expect(tileFinder, findsOneWidget);
        final svgFinder = find.descendant(
          of: tileFinder,
          matching: find.byType(SvgPicture),
        );
        expect(svgFinder, findsOneWidget);
        final loader =
            tester.widget<SvgPicture>(svgFinder).bytesLoader as SvgAssetLoader;
        expect(loader.assetName, entry.value);
      }

      for (final tab in ['Home', 'Herd', 'Milk', 'Finance', 'More']) {
        final navIcon = find.byKey(Key('nav-icon-$tab'));
        expect(navIcon, findsOneWidget);
        final loader =
            tester.widget<SvgPicture>(navIcon).bytesLoader as SvgAssetLoader;
        expect(
          loader.assetName,
          'assets/icons/navigation/nav_${tab.toLowerCase()}.svg',
        );
      }

      // Tap callback opens real Add Milk screen.
      await tester.drag(find.byType(ListView).first, const Offset(0, -450));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quick-action-add-milk')));
      await tester.pumpAndSettle();
      expect(find.text('Add milk record'), findsOneWidget);
    },
  );
}
