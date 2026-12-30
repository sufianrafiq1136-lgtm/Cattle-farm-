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
import 'package:cattle_farm/features/feed/application/feed_providers.dart';
import 'package:cattle_farm/features/feed/domain/feed_models.dart';
import 'package:cattle_farm/features/feed/domain/feed_repository.dart';
import 'package:cattle_farm/features/herd/application/herd_providers.dart';
import 'package:cattle_farm/features/herd/domain/animal.dart';
import 'package:cattle_farm/features/herd/domain/animal_history_event.dart';
import 'package:cattle_farm/features/herd/domain/herd_repository.dart';
import 'package:cattle_farm/features/herd/presentation/animal_species_avatar.dart';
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

class _EmptyMilkRepo extends Fake implements MilkRepository {
  @override
  Future<List<MilkRecord>> fetchFarmMilkRecords(String farmId) async =>
      const [];
  @override
  Future<List<MilkRecord>> fetchAnimalMilkRecords({
    required String farmId,
    required String animalId,
  }) async => const [];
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

class _MemoryFeedRepo implements FeedRepository {
  _MemoryFeedRepo(List<FeedItem> seedItems, List<FeedTransaction> seedTxs)
    : _items = List.from(seedItems),
      _txs = List.from(seedTxs);

  final List<FeedItem> _items;
  final List<FeedTransaction> _txs;
  int _seq = 100;

  @override
  Future<List<FeedItem>> fetchFeedItems(String farmId) async =>
      _items.where((i) => i.farmId == farmId).toList(growable: false);

  @override
  Future<List<FeedTransaction>> fetchFeedTransactions(String farmId) async =>
      _txs.where((t) => t.farmId == farmId).toList(growable: false);

  @override
  Future<FeedItem> createFeedItem({
    required String farmId,
    required String uid,
    required FeedItemInput input,
  }) async {
    final err = input.validate();
    if (err != null) throw AppFailure(FailureKind.validation, err);
    final dup = _items.any(
      (i) => i.isActive && i.normalizedName == input.normalizedName,
    );
    if (dup) {
      throw AppFailure(
        FailureKind.validation,
        'An active feed item named "${input.name}" already exists.',
      );
    }
    final id = 'fi-${++_seq}';
    final item = FeedItem(
      id: id,
      farmId: farmId,
      name: input.name.trim(),
      normalizedName: input.normalizedName,
      category: input.category,
      customCategory: input.customCategory,
      feedType: input.feedType,
      unit: input.unit,
      currentStockMilli: input.initialStockMilli,
      minStockThresholdMilli: input.minStockThresholdMilli,
      unitPurchaseCostMinor: input.unitPurchaseCostMinor,
      supplier: input.supplier,
      notes: input.notes,
      createdBy: uid,
      createdAt: DateTime.now(),
    );
    _items.add(item);
    return item;
  }

  @override
  Future<FeedItem> updateFeedItem({
    required String farmId,
    required String uid,
    required FeedItem existing,
    required FeedItemInput input,
  }) async {
    final idx = _items.indexWhere((i) => i.id == existing.id);
    final updated = FeedItem(
      id: existing.id,
      farmId: farmId,
      name: input.name.trim(),
      normalizedName: input.normalizedName,
      category: input.category,
      customCategory: input.customCategory,
      feedType: input.feedType,
      unit: input.unit,
      currentStockMilli: existing.currentStockMilli,
      minStockThresholdMilli: input.minStockThresholdMilli,
      unitPurchaseCostMinor: input.unitPurchaseCostMinor,
      supplier: input.supplier,
      notes: input.notes,
      status: existing.status,
    );
    _items[idx] = updated;
    return updated;
  }

  @override
  Future<FeedItem> archiveFeedItem({
    required String farmId,
    required String uid,
    required FeedItem existing,
  }) async {
    final idx = _items.indexWhere((i) => i.id == existing.id);
    final archived = FeedItem(
      id: existing.id,
      farmId: farmId,
      name: existing.name,
      normalizedName: existing.normalizedName,
      category: existing.category,
      feedType: existing.feedType,
      unit: existing.unit,
      currentStockMilli: existing.currentStockMilli,
      minStockThresholdMilli: existing.minStockThresholdMilli,
      unitPurchaseCostMinor: existing.unitPurchaseCostMinor,
      status: FeedItemStatus.archived,
    );
    _items[idx] = archived;
    return archived;
  }

  @override
  Future<FeedTransaction> recordPurchase({
    required String farmId,
    required String uid,
    required FeedPurchaseInput input,
  }) async {
    final err = input.validate();
    if (err != null) throw AppFailure(FailureKind.validation, err);
    final idx = _items.indexWhere((i) => i.id == input.feedItemId);
    final item = _items[idx];
    final before = item.currentStockMilli;
    final after = before + input.quantityMilli;
    final txId = 'tx-${++_seq}';
    _items[idx] = FeedItem(
      id: item.id,
      farmId: farmId,
      name: item.name,
      normalizedName: item.normalizedName,
      category: item.category,
      feedType: item.feedType,
      unit: item.unit,
      currentStockMilli: after,
      minStockThresholdMilli: item.minStockThresholdMilli,
      unitPurchaseCostMinor: input.unitPriceMinor,
      supplier: input.supplier ?? item.supplier,
      lastTransactionId: txId,
    );
    final tx = FeedTransaction(
      id: txId,
      farmId: farmId,
      type: FeedTransactionType.purchase,
      feedItemId: item.id,
      feedItemName: item.name,
      feedCategory: item.category,
      unit: item.unit,
      localDate: input.localDate,
      quantityDeltaMilli: input.quantityMilli,
      quantityAbsMilli: input.quantityMilli,
      stockBeforeMilli: before,
      stockAfterMilli: after,
      unitPriceMinor: input.unitPriceMinor,
      totalPriceMinor: input.totalPriceMinor,
      paidAmountMinor: input.paidAmountMinor,
      outstandingAmountMinor: input.outstandingAmountMinor,
      paymentMethod: input.paymentMethod,
      supplier: input.supplier,
      createdBy: uid,
      createdAt: DateTime.now(),
    );
    _txs.insert(0, tx);
    return tx;
  }

  @override
  Future<FeedTransaction> recordConsumption({
    required String farmId,
    required String uid,
    required FeedConsumptionInput input,
  }) async {
    final err = input.validate();
    if (err != null) throw AppFailure(FailureKind.validation, err);
    final idx = _items.indexWhere((i) => i.id == input.feedItemId);
    final item = _items[idx];
    final before = item.currentStockMilli;
    final after = before - input.quantityMilli;
    if (after < 0) {
      throw const AppFailure(FailureKind.validation, 'Insufficient stock.');
    }
    final txId = 'tx-${++_seq}';
    _items[idx] = FeedItem(
      id: item.id,
      farmId: farmId,
      name: item.name,
      normalizedName: item.normalizedName,
      category: item.category,
      feedType: item.feedType,
      unit: item.unit,
      currentStockMilli: after,
      minStockThresholdMilli: item.minStockThresholdMilli,
      unitPurchaseCostMinor: item.unitPurchaseCostMinor,
      lastTransactionId: txId,
    );
    final tx = FeedTransaction(
      id: txId,
      farmId: farmId,
      type: FeedTransactionType.consumption,
      feedItemId: item.id,
      feedItemName: item.name,
      feedCategory: item.category,
      unit: item.unit,
      localDate: input.localDate,
      quantityDeltaMilli: -input.quantityMilli,
      quantityAbsMilli: input.quantityMilli,
      stockBeforeMilli: before,
      stockAfterMilli: after,
      feedingSession: input.feedingSession,
      animalId: input.animalId,
      animalTag: input.animalTag,
      targetGroup: input.targetGroup,
      createdBy: uid,
      createdAt: DateTime.now(),
    );
    _txs.insert(0, tx);
    return tx;
  }

  @override
  Future<FeedTransaction> recordAdjustment({
    required String farmId,
    required String uid,
    required FeedAdjustmentInput input,
  }) async {
    final err = input.validate();
    if (err != null) throw AppFailure(FailureKind.validation, err);
    final idx = _items.indexWhere((i) => i.id == input.feedItemId);
    final item = _items[idx];
    final before = item.currentStockMilli;
    final after = before + input.quantityDeltaMilli;
    if (after < 0) {
      throw const AppFailure(
        FailureKind.validation,
        'Adjustment would result in negative stock.',
      );
    }
    final txId = 'tx-${++_seq}';
    _items[idx] = FeedItem(
      id: item.id,
      farmId: farmId,
      name: item.name,
      normalizedName: item.normalizedName,
      category: item.category,
      feedType: item.feedType,
      unit: item.unit,
      currentStockMilli: after,
      minStockThresholdMilli: item.minStockThresholdMilli,
      unitPurchaseCostMinor: item.unitPurchaseCostMinor,
      lastTransactionId: txId,
    );
    final tx = FeedTransaction(
      id: txId,
      farmId: farmId,
      type: FeedTransactionType.adjustment,
      feedItemId: item.id,
      feedItemName: item.name,
      feedCategory: item.category,
      unit: item.unit,
      localDate: input.localDate,
      quantityDeltaMilli: input.quantityDeltaMilli,
      quantityAbsMilli: input.quantityDeltaMilli.abs(),
      stockBeforeMilli: before,
      stockAfterMilli: after,
      adjustmentType: input.adjustmentType,
      reason: input.reason,
      createdBy: uid,
      createdAt: DateTime.now(),
    );
    _txs.insert(0, tx);
    return tx;
  }
}

class _DynamicFeedDashboardRepo implements DashboardRepository {
  _DynamicFeedDashboardRepo(this.feedRepo);
  final _MemoryFeedRepo feedRepo;

  @override
  Future<DashboardSummary> fetchSummary(Farm farm) async {
    final items = await feedRepo.fetchFeedItems(farm.id);
    final txs = await feedRepo.fetchFeedTransactions(farm.id);
    final feedSum = computeFeedSummary(items: items, transactions: txs);
    return DashboardSummary(
      farm: farm,
      monthlyExpensesMinor: feedSum.monthlyPurchaseCostMinor,
      alerts: [
        for (final i in feedSum.allAlertItems)
          DashboardAlert(
            title: i.stockLevel == FeedStockLevel.outOfStock
                ? '${i.name} is out of stock'
                : '${i.name} stock is low',
            trailing: formatFeedQuantity(i.currentStockMilli, i.unit),
            severity: i.stockLevel == FeedStockLevel.outOfStock
                ? DashboardAlertSeverity.urgent
                : DashboardAlertSeverity.warning,
          ),
      ],
    );
  }
}

const _user = AuthUser(
  uid: 'owner-1',
  email: 'owner@farm.test',
  emailVerified: true,
);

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

void main() {
  test('Centralized species emoji mapping & safe fallback', () {
    expect(speciesEmojiFor(AnimalSpecies.cow), '🐄');
    expect(speciesEmojiFor(AnimalSpecies.buffalo), '🐃');
    expect(speciesEmojiFor(AnimalSpecies.goat), '🐐');
    expect(speciesEmojiFor(AnimalSpecies.sheep), '🐑');
    expect(speciesEmojiFor(AnimalSpecies.camel), '🐪');
    expect(speciesEmojiFor(AnimalSpecies.other), '🐾');
    expect(speciesEmojiFor(null), '🐾');
    expect(AnimalSpecies.fromValue('legacy_unknown'), AnimalSpecies.other);
  });

  test(
    'Feed validations: quantities, purchase math, adjustments, low-stock thresholds',
    () {
      final today = DateTime(2026, 12, 30);
      expect(parseFeedQuantityMilli('180.5'), 180500);
      expect(parseFeedQuantityMilli('0'), isNull);
      expect(parseFeedQuantityMilli('0', allowZero: true), 0);
      expect(parseFeedQuantityMilli('-5'), isNull);
      expect(parseCurrencyMinor('200.50'), 20050);
      expect(parseCurrencyMinor('-10'), isNull);

      // Purchase: paid > total rejected, future date rejected.
      expect(
        const FeedPurchaseInput(
          feedItemId: 'f1',
          localDate: '2026-12-30',
          quantityMilli: 100000,
          unitPriceMinor: 20000,
          totalPriceMinor: 2000000,
          paidAmountMinor: 2500000,
          paymentMethod: FeedPaymentMethod.cash,
        ).validate(now: today),
        contains('exceed'),
      );
      expect(
        const FeedPurchaseInput(
          feedItemId: 'f1',
          localDate: '2027-01-01',
          quantityMilli: 100000,
          unitPriceMinor: 20000,
          totalPriceMinor: 2000000,
          paidAmountMinor: 2000000,
          paymentMethod: FeedPaymentMethod.cash,
        ).validate(now: today),
        contains('future'),
      );

      // Adjustment: wastage must decrease, opening stock must increase, reason required.
      expect(
        const FeedAdjustmentInput(
          feedItemId: 'f1',
          localDate: '2026-12-30',
          adjustmentType: FeedAdjustmentType.wastage,
          quantityDeltaMilli: 5000,
          reason: 'Spoiled bags',
        ).validate(now: today),
        contains('decrease'),
      );
      expect(
        const FeedAdjustmentInput(
          feedItemId: 'f1',
          localDate: '2026-12-30',
          adjustmentType: FeedAdjustmentType.spoilage,
          quantityDeltaMilli: -5000,
          reason: 'ab',
        ).validate(now: today),
        contains('reason'),
      );

      // Low-stock & out-of-stock summary.
      final summary = computeFeedSummary(
        items: const [
          FeedItem(
            id: '1',
            farmId: 'f',
            name: 'Cattle Wanda',
            normalizedName: 'cattle-wanda',
            category: FeedCategory.wanda,
            feedType: 'Concentrate',
            unit: FeedUnit.kg,
            currentStockMilli: 180000,
            minStockThresholdMilli: 200000,
            unitPurchaseCostMinor: 20000,
          ),
          FeedItem(
            id: '2',
            farmId: 'f',
            name: 'Mineral Mix',
            normalizedName: 'mineral-mix',
            category: FeedCategory.mineralMixture,
            feedType: 'Supplement',
            unit: FeedUnit.kg,
            currentStockMilli: 0,
            minStockThresholdMilli: 20000,
            unitPurchaseCostMinor: 45000,
          ),
        ],
        transactions: const [],
        now: today,
      );
      expect(summary.lowStockItems.length, 1);
      expect(summary.outOfStockItems.length, 1);
      expect(summary.alertCount, 2);
      expect(summary.totalStockValueMinor, 3600000);
    },
  );

  testWidgets(
    'Phase 6 Feed end-to-end: Dashboard -> Feed -> Inventory -> Purchase -> Consumption (blocks negative) -> Adjustment -> Analytics',
    (tester) async {
      tester.view.physicalSize = const Size(412 * 2, 915 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final authRepo = _StaticAuthRepo(_user);
      addTearDown(authRepo.events.close);
      final feedRepo = _MemoryFeedRepo(const [
        FeedItem(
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
      ], const []);
      final herdRepo = _MemoryHerdRepo(const [
        Animal(
          id: 'a1',
          farmId: 'farm-1',
          tag: '001',
          normalizedTag: '001',
          species: AnimalSpecies.cow,
          sex: AnimalSex.female,
          breed: 'Sahiwal',
          origin: AnimalOrigin.bornOnFarm,
          healthStatus: AnimalHealthStatus.healthy,
        ),
      ]);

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
              (ref) async => _DynamicFeedDashboardRepo(feedRepo),
            ),
            herdRepositoryProvider.overrideWith((ref) async => herdRepo),
            milkRepositoryProvider.overrideWith(
              (ref) async => _EmptyMilkRepo(),
            ),
            feedRepositoryProvider.overrideWith((ref) async => feedRepo),
          ],
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Main Dashboard displays low-stock feed alert.
      final dashScroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Cattle Wanda stock is low'),
        250,
        scrollable: dashScroll,
      );
      expect(find.text('Cattle Wanda stock is low'), findsOneWidget);

      // Open Feed Dashboard via Quick Action.
      await tester.scrollUntilVisible(
        find.byKey(const Key('quick-action-feed')),
        -250,
        scrollable: dashScroll,
      );
      await tester.ensureVisible(find.byKey(const Key('quick-action-feed')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quick-action-feed')));
      await tester.pumpAndSettle();
      expect(find.text('Stock and feeding'), findsOneWidget);
      expect(find.byKey(const Key('feed-low-stock-banner')), findsOneWidget);

      // Buy 100 kg of Cattle Wanda (180 -> 280 kg).
      await tester.tap(find.byKey(const Key('feed-buy-action')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('purchase-quantity-field')),
        '100',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('purchase-save-button')));
      await tester.pumpAndSettle();

      final itemsAfterBuy = await feedRepo.fetchFeedItems('farm-1');
      expect(itemsAfterBuy.first.currentStockMilli, 280000);

      // Record Consumption: try 500 kg (negative stock blocked), then 30 kg (280 -> 250 kg).
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('feed-consume-action')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('consume-quantity-field')),
        '500',
      );
      await tester.tap(find.byKey(const Key('consume-save-button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Exceeds available stock'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('consume-quantity-field')),
        '30',
      );
      await tester.tap(find.byKey(const Key('consume-save-button')));
      await tester.pumpAndSettle();

      final itemsAfterConsume = await feedRepo.fetchFeedItems('farm-1');
      expect(itemsAfterConsume.first.currentStockMilli, 250000);

      // Record Wastage Adjustment (-10 kg -> 240 kg).
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('feed-nav-adjust')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('adjust-type-wastage')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('adjust-quantity-field')),
        '10',
      );
      await tester.enterText(
        find.byKey(const Key('adjust-reason-field')),
        'Rain damage in shed',
      );
      await tester.tap(find.byKey(const Key('adjust-save-button')));
      await tester.pumpAndSettle();

      final itemsAfterAdj = await feedRepo.fetchFeedItems('farm-1');
      expect(itemsAfterAdj.first.currentStockMilli, 240000);
    },
  );

  testWidgets(
    'Task B: Add Animal shows dynamic species emoji and has zero photo upload controls',
    (tester) async {
      tester.view.physicalSize = const Size(412 * 2, 915 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final authRepo = _StaticAuthRepo(_user);
      addTearDown(authRepo.events.close);
      final feedRepo = _MemoryFeedRepo(const [], const []);
      final herdRepo = _MemoryHerdRepo(const []);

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
              (ref) async => _DynamicFeedDashboardRepo(feedRepo),
            ),
            herdRepositoryProvider.overrideWith((ref) async => herdRepo),
            milkRepositoryProvider.overrideWith(
              (ref) async => _EmptyMilkRepo(),
            ),
            feedRepositoryProvider.overrideWith((ref) async => feedRepo),
          ],
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Open Add Animal from Dashboard Quick Action.
      await tester.ensureVisible(
        find.byKey(const Key('quick-action-add-animal')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quick-action-add-animal')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('animal-species-emoji-banner')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('add-animal-photo-button')), findsNothing);
      expect(find.text('Add photo (optional)'), findsNothing);
      expect(find.text('Choose from gallery'), findsNothing);
      expect(find.text('Take photo'), findsNothing);

      // Default species is Cow (🐄); switch to Goat (🐐) and verify banner updates.
      expect(
        find.descendant(
          of: find.byKey(const Key('animal-species-emoji-banner')),
          matching: find.text('🐄'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('species-dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('🐐 Goat').last);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('animal-species-emoji-banner')),
          matching: find.text('🐐'),
        ),
        findsOneWidget,
      );
    },
  );
}
