import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cattle_farm/core/services/firebase_providers.dart';
import 'package:cattle_farm/core/theme/app_theme.dart';
import 'package:cattle_farm/features/auth/application/auth_providers.dart';
import 'package:cattle_farm/features/auth/domain/auth_repository.dart';
import 'package:cattle_farm/features/auth/domain/auth_user.dart';
import 'package:cattle_farm/features/farms/application/farm_providers.dart';
import 'package:cattle_farm/features/farms/domain/farm.dart';
import 'package:cattle_farm/features/farms/domain/farm_repository.dart';
import 'package:cattle_farm/features/feed/application/feed_providers.dart';
import 'package:cattle_farm/features/feed/domain/feed_models.dart';
import 'package:cattle_farm/features/feed/domain/feed_repository.dart';
import 'package:cattle_farm/features/feed/presentation/add_edit_feed_item_screen.dart';
import 'package:cattle_farm/features/feed/presentation/feed_adjustment_screen.dart';
import 'package:cattle_farm/features/feed/presentation/feed_consumption_screen.dart';
import 'package:cattle_farm/features/feed/presentation/feed_dashboard_screen.dart';
import 'package:cattle_farm/features/feed/presentation/feed_history_analytics_screen.dart';
import 'package:cattle_farm/features/feed/presentation/feed_inventory_screen.dart';
import 'package:cattle_farm/features/feed/presentation/feed_purchase_screen.dart';
import 'package:cattle_farm/features/herd/application/herd_providers.dart';
import 'package:cattle_farm/features/herd/domain/animal.dart';
import 'package:cattle_farm/features/herd/domain/animal_history_event.dart';
import 'package:cattle_farm/features/herd/domain/herd_repository.dart';
import 'package:cattle_farm/features/herd/presentation/add_animal_screen.dart';
import 'package:cattle_farm/features/herd/presentation/animal_profile_screen.dart';
import 'package:cattle_farm/features/herd/presentation/herd_screen.dart';
import 'package:cattle_farm/features/milk/application/milk_providers.dart';
import 'package:cattle_farm/features/milk/domain/milk_record.dart';
import 'package:cattle_farm/features/milk/domain/milk_repository.dart';

class _FakeApp extends Fake implements FirebaseApp {}

class _StaticAuthRepo extends Fake implements AuthRepository {
  final events = StreamController<AuthUser?>.broadcast();
  @override
  Stream<AuthUser?> sessionChanges() async* {
    yield const AuthUser(
      uid: 'owner-1',
      email: 'owner@farm.test',
      emailVerified: true,
    );
    yield* events.stream;
  }
}

class _StaticFarmRepo extends Fake implements FarmRepository {
  @override
  Future<List<Farm>> fetchUserFarms(String uid) async => const [_farm];
}

class _PreviewHerdRepo extends Fake implements HerdRepository {
  @override
  Future<List<Animal>> fetchAnimals(String farmId) async => _animals;
  @override
  Future<Animal?> fetchAnimalById({
    required String farmId,
    required String animalId,
  }) async => _animals.firstWhere((a) => a.id == animalId);
  @override
  Future<List<AnimalHistoryEvent>> fetchAnimalHistory({
    required String farmId,
    required String animalId,
  }) async => const [];
}

class _PreviewMilkRepo extends Fake implements MilkRepository {
  @override
  Future<List<MilkRecord>> fetchFarmMilkRecords(String farmId) async =>
      const [];
  @override
  Future<List<MilkRecord>> fetchAnimalMilkRecords({
    required String farmId,
    required String animalId,
  }) async => const [];
}

class _PreviewFeedRepo extends Fake implements FeedRepository {
  @override
  Future<List<FeedItem>> fetchFeedItems(String farmId) async => _feedItems;
  @override
  Future<List<FeedTransaction>> fetchFeedTransactions(String farmId) async =>
      _feedTxs;
}

const _farm = Farm(
  id: 'farm-1',
  name: 'Chaudhary farm',
  ownerUid: 'owner-1',
  ownerName: 'Sufian',
  cityDistrict: 'Lahore',
  milkDisplayUnit: 'Litres',
  currency: 'PKR',
  timezone: 'Asia/Karachi',
);

final _animals = <Animal>[
  Animal(
    id: 'a1',
    farmId: 'farm-1',
    tag: '001',
    normalizedTag: '001',
    species: AnimalSpecies.cow,
    sex: AnimalSex.female,
    breed: 'Sahiwal',
    herdStall: 'Shed A',
    dateOfBirth: '2024-05-10',
    origin: AnimalOrigin.purchased,
    purchaseDate: '2025-01-12',
    purchasePriceMinor: 28000000,
    paidAmountMinor: 20000000,
    outstandingAmountMinor: 8000000,
    healthStatus: AnimalHealthStatus.healthy,
    reproductiveStatus: ReproductiveStatus.fresh,
    lactationNumber: 2,
    createdAt: DateTime(2026, 12, 20),
  ),
  Animal(
    id: 'a2',
    farmId: 'farm-1',
    tag: '002',
    normalizedTag: '002',
    species: AnimalSpecies.buffalo,
    sex: AnimalSex.female,
    breed: 'Nili-Ravi',
    herdStall: 'Shed B',
    origin: AnimalOrigin.bornOnFarm,
    healthStatus: AnimalHealthStatus.healthy,
    reproductiveStatus: ReproductiveStatus.pregnant,
    lactationNumber: 1,
    createdAt: DateTime(2026, 12, 22),
  ),
  Animal(
    id: 'a3',
    farmId: 'farm-1',
    tag: '003',
    normalizedTag: '003',
    species: AnimalSpecies.goat,
    sex: AnimalSex.male,
    breed: 'Beetal',
    origin: AnimalOrigin.bornOnFarm,
    healthStatus: AnimalHealthStatus.healthy,
    createdAt: DateTime(2026, 12, 25),
  ),
];

final _feedItems = <FeedItem>[
  const FeedItem(
    id: 'f1',
    farmId: 'farm-1',
    name: 'Cattle Wanda',
    normalizedName: 'cattle-wanda',
    category: FeedCategory.wanda,
    feedType: 'Concentrate',
    unit: FeedUnit.kg,
    currentStockMilli: 180000,
    minStockThresholdMilli: 200000,
    unitPurchaseCostMinor: 20000,
    supplier: 'Al-Rehman Feeds',
  ),
  const FeedItem(
    id: 'f2',
    farmId: 'farm-1',
    name: 'Green Fodder (Berseem)',
    normalizedName: 'green-fodder-berseem',
    category: FeedCategory.greenFodder,
    feedType: 'Fodder',
    unit: FeedUnit.kg,
    currentStockMilli: 2400000,
    minStockThresholdMilli: 500000,
    unitPurchaseCostMinor: 800,
  ),
  const FeedItem(
    id: 'f3',
    farmId: 'farm-1',
    name: 'Mineral Mix',
    normalizedName: 'mineral-mix',
    category: FeedCategory.mineralMixture,
    feedType: 'Supplement',
    unit: FeedUnit.kg,
    currentStockMilli: 0,
    minStockThresholdMilli: 25000,
    unitPurchaseCostMinor: 45000,
  ),
];

final _feedTxs = <FeedTransaction>[
  FeedTransaction(
    id: 't1',
    farmId: 'farm-1',
    type: FeedTransactionType.purchase,
    feedItemId: 'f1',
    feedItemName: 'Cattle Wanda',
    feedCategory: FeedCategory.wanda,
    unit: FeedUnit.kg,
    localDate: formatIsoDate(DateTime.now()),
    quantityDeltaMilli: 100000,
    quantityAbsMilli: 100000,
    stockBeforeMilli: 80000,
    stockAfterMilli: 180000,
    unitPriceMinor: 20000,
    totalPriceMinor: 2000000,
    paidAmountMinor: 1500000,
    outstandingAmountMinor: 500000,
    paymentMethod: FeedPaymentMethod.cash,
    supplier: 'Al-Rehman Feeds',
  ),
  FeedTransaction(
    id: 't2',
    farmId: 'farm-1',
    type: FeedTransactionType.consumption,
    feedItemId: 'f2',
    feedItemName: 'Green Fodder (Berseem)',
    feedCategory: FeedCategory.greenFodder,
    unit: FeedUnit.kg,
    localDate: formatIsoDate(DateTime.now()),
    quantityDeltaMilli: -120000,
    quantityAbsMilli: 120000,
    stockBeforeMilli: 2520000,
    stockAfterMilli: 2400000,
    feedingSession: FeedingSession.morning,
    targetGroup: 'Whole herd',
  ),
  FeedTransaction(
    id: 't3',
    farmId: 'farm-1',
    type: FeedTransactionType.adjustment,
    feedItemId: 'f1',
    feedItemName: 'Cattle Wanda',
    feedCategory: FeedCategory.wanda,
    unit: FeedUnit.kg,
    localDate: formatIsoDate(DateTime.now().subtract(const Duration(days: 1))),
    quantityDeltaMilli: -10000,
    quantityAbsMilli: 10000,
    stockBeforeMilli: 90000,
    stockAfterMilli: 80000,
    adjustmentType: FeedAdjustmentType.wastage,
    reason: 'Rain damage in storage shed',
  ),
];

void main() {
  testWidgets('Render all 12 Phase 6 Feed & Animal Emoji previews', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final outDir = Directory('output/phase6-feed-emoji-review');
    if (!outDir.existsSync()) outDir.createSync(recursive: true);

    final authRepo = _StaticAuthRepo();
    addTearDown(authRepo.events.close);

    final overrides = [
      firebaseInitializationProvider.overrideWith((ref) async => _FakeApp()),
      authRepositoryProvider.overrideWith((ref) async => authRepo),
      farmRepositoryProvider.overrideWith((ref) async => _StaticFarmRepo()),
      herdRepositoryProvider.overrideWith((ref) async => _PreviewHerdRepo()),
      milkRepositoryProvider.overrideWith((ref) async => _PreviewMilkRepo()),
      feedRepositoryProvider.overrideWith((ref) async => _PreviewFeedRepo()),
    ];

    Future<void> snap(
      String filename,
      Widget screen, {
      Future<void> Function()? afterPump,
    }) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            home: RepaintBoundary(key: key, child: screen),
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (afterPump != null) {
        await afterPump();
        await tester.pumpAndSettle();
      }
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          '${outDir.path}/$filename',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    await snap('01-feed-dashboard.png', const FeedDashboardScreen());
    await snap('02-feed-inventory.png', const FeedInventoryScreen());
    await snap('03-add-feed-item.png', const AddEditFeedItemScreen());
    await snap(
      '04-feed-purchase.png',
      const FeedPurchaseScreen(preselectedItemId: 'f1'),
    );
    await snap(
      '05-feed-consumption.png',
      const FeedConsumptionScreen(preselectedItemId: 'f1'),
    );
    await snap(
      '06-feed-adjustment.png',
      const FeedAdjustmentScreen(preselectedItemId: 'f1'),
    );
    await snap(
      '07-low-stock-alerts.png',
      const FeedInventoryScreen(),
      afterPump: () async {
        await tester.tap(find.byKey(const Key('feed-filter-lowStock')));
      },
    );
    await snap(
      '08-feed-history-analytics.png',
      const FeedHistoryAnalyticsScreen(),
    );
    await snap('09-add-animal-emoji.png', const AddAnimalScreen());
    await snap(
      '10-animal-profile-emoji.png',
      const AnimalProfileScreen(animalId: 'a1'),
    );
    await snap(
      '11-edit-animal-emoji.png',
      AddAnimalScreen(editingAnimal: _animals.first),
    );
    await snap('12-herd-listing-emoji.png', const Scaffold(body: HerdScreen()));
  });
}
