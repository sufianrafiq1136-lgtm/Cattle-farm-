import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/errors/app_failure.dart';
import '../../farms/domain/farm.dart';
import '../../feed/domain/feed_models.dart';
import '../../herd/domain/animal.dart';
import '../../milk/domain/milk_record.dart';
import '../domain/dashboard_repository.dart';
import '../domain/dashboard_summary.dart';

class FirestoreDashboardRepository implements DashboardRepository {
  FirestoreDashboardRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  final FirebaseFirestore _firestore;

  @override
  Future<DashboardSummary> fetchSummary(Farm farm) async {
    try {
      final farmRef = _firestore.collection('farms').doc(farm.id);
      final snapshot = await farmRef.get(
        const GetOptions(source: Source.serverAndCache),
      );

      final freshFarm = snapshot.exists && snapshot.data() != null
          ? Farm.fromMap(snapshot.id, snapshot.data()!)
          : farm;

      var totalAnimals = 0;
      var lactatingAnimals = 0;
      var healthyAnimals = 0;
      var sickAnimals = 0;
      final speciesCounts = <String, int>{};

      try {
        final animalsSnap = await farmRef
            .collection('animals')
            .limit(200)
            .get(const GetOptions(source: Source.serverAndCache));
        for (final doc in animalsSnap.docs) {
          final animal = Animal.fromMap(doc.id, freshFarm.id, doc.data());
          if (!animal.isActive) continue;
          totalAnimals++;
          final speciesKey = animal.speciesDisplayLabel.toLowerCase();
          speciesCounts[speciesKey] = (speciesCounts[speciesKey] ?? 0) + 1;
          if (animal.isLactating) lactatingAnimals++;
          if (animal.healthStatus == AnimalHealthStatus.healthy) {
            healthyAnimals++;
          } else if (animal.healthStatus == AnimalHealthStatus.sick) {
            sickAnimals++;
          }
        }
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied') rethrow;
      }

      final today = DateTime.now();
      var todayMilk = 0.0;
      var morningMilk = 0.0;
      var eveningMilk = 0.0;
      double? yesterdayMilk;
      var last7Days = List<DailyMilkPoint>.generate(7, (index) {
        final day = DateTime(today.year, today.month, today.day - (6 - index));
        return DailyMilkPoint(date: day, volume: 0);
      });

      try {
        final milkSnap = await farmRef
            .collection('milkRecords')
            .orderBy('localDate', descending: true)
            .limit(300)
            .get(const GetOptions(source: Source.serverAndCache));
        final milkRecords = milkSnap.docs
            .map((d) => MilkRecord.fromMap(d.id, freshFarm.id, d.data()))
            .where((r) => r.isActive)
            .toList(growable: false);
        final analytics = computeMilkAnalytics(milkRecords, now: today);
        todayMilk = analytics.todayTotalMl / 1000.0;
        morningMilk = analytics.todayMorningMl / 1000.0;
        eveningMilk = analytics.todayEveningMl / 1000.0;
        yesterdayMilk = analytics.yesterdayTotalMl > 0
            ? analytics.yesterdayTotalMl / 1000.0
            : null;
        last7Days = analytics.last7Days
            .map((b) => DailyMilkPoint(date: b.date, volume: b.totalLitres))
            .toList(growable: false);
      } on FirebaseException catch (e) {
        // Before Phase 5 Firestore rules are deployed, milkRecords reads return
        // permission-denied; keep Dashboard operational with honest zeros.
        if (e.code != 'permission-denied') rethrow;
      }

      var monthlyExpensesMinor = 0;
      final alerts = <DashboardAlert>[];
      final recentActivity = <DashboardActivityItem>[];

      try {
        final feedItemsSnap = await farmRef
            .collection('feedItems')
            .orderBy('name')
            .limit(200)
            .get(const GetOptions(source: Source.serverAndCache));
        final feedTxSnap = await farmRef
            .collection('feedTransactions')
            .orderBy('localDate', descending: true)
            .limit(100)
            .get(const GetOptions(source: Source.serverAndCache));

        final feedItems = feedItemsSnap.docs
            .map((d) => FeedItem.fromMap(d.id, freshFarm.id, d.data()))
            .toList(growable: false);
        final feedTxs = feedTxSnap.docs
            .map((d) => FeedTransaction.fromMap(d.id, freshFarm.id, d.data()))
            .toList(growable: false);

        final feedSummary = computeFeedSummary(
          items: feedItems,
          transactions: feedTxs,
          now: today,
        );
        // Single-source-of-truth feed purchase cost for Finance readiness
        // (avoids creating duplicate expense records or double-counting).
        monthlyExpensesMinor = feedSummary.monthlyPurchaseCostMinor;

        for (final item in feedSummary.outOfStockItems.take(3)) {
          alerts.add(
            DashboardAlert(
              title: '${item.name} is out of stock',
              trailing: '0 ${item.unit.shortLabel}',
              severity: DashboardAlertSeverity.urgent,
            ),
          );
        }
        for (final item in feedSummary.lowStockItems.take(3)) {
          alerts.add(
            DashboardAlert(
              title: '${item.name} stock is low',
              trailing: formatFeedQuantity(item.currentStockMilli, item.unit),
              severity: DashboardAlertSeverity.warning,
            ),
          );
        }
        for (final tx in feedSummary.recentTransactions.take(4)) {
          final sign = tx.quantityDeltaMilli > 0 ? '+' : '';
          recentActivity.add(
            DashboardActivityItem(
              title: '${tx.type.label}: ${tx.feedItemName}',
              subtitle:
                  '$sign${formatFeedQuantity(tx.quantityDeltaMilli, tx.unit)} · Stock ${formatFeedQuantity(tx.stockAfterMilli, tx.unit)}',
              timeLabel: formatDisplayIsoDate(tx.localDate),
            ),
          );
        }
      } on FirebaseException catch (e) {
        // Before Phase 6 Firestore rules are deployed, feed reads return
        // permission-denied; keep Dashboard operational with honest zeros.
        if (e.code != 'permission-denied') rethrow;
      }

      return DashboardSummary(
        farm: freshFarm,
        totalAnimals: totalAnimals,
        speciesCounts: speciesCounts,
        lactatingAnimals: lactatingAnimals,
        healthyAnimals: healthyAnimals,
        sickAnimals: sickAnimals,
        todayMilk: todayMilk,
        morningMilk: morningMilk,
        eveningMilk: eveningMilk,
        yesterdayMilk: yesterdayMilk,
        last7DaysMilk: last7Days,
        monthlyIncomeMinor: 0,
        monthlyExpensesMinor: monthlyExpensesMinor,
        alerts: alerts,
        recentActivity: recentActivity,
      );
    } catch (error) {
      throw AppFailure.from(error);
    }
  }
}
