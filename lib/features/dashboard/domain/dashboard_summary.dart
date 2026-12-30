import '../../farms/domain/farm.dart';

class DailyMilkPoint {
  const DailyMilkPoint({required this.date, required this.volume});
  final DateTime date;
  final double volume;
}

enum DashboardAlertSeverity { urgent, warning, info }

class DashboardAlert {
  const DashboardAlert({
    required this.title,
    required this.trailing,
    required this.severity,
  });

  final String title;
  final String trailing;
  final DashboardAlertSeverity severity;
}

class DashboardActivityItem {
  const DashboardActivityItem({
    required this.title,
    required this.subtitle,
    required this.timeLabel,
  });

  final String title;
  final String subtitle;
  final String timeLabel;
}

/// Real farm-scoped metrics for the Main Dashboard.
/// Never substitutes `farm.estimatedAnimalCount` for [totalAnimals].
class DashboardSummary {
  const DashboardSummary({
    required this.farm,
    this.totalAnimals = 0,
    this.speciesCounts = const <String, int>{},
    this.lactatingAnimals = 0,
    this.healthyAnimals = 0,
    this.sickAnimals = 0,
    this.todayMilk = 0,
    this.morningMilk = 0,
    this.eveningMilk = 0,
    this.yesterdayMilk,
    this.last7DaysMilk = const <DailyMilkPoint>[],
    this.monthlyIncomeMinor = 0,
    this.monthlyExpensesMinor = 0,
    this.alerts = const <DashboardAlert>[],
    this.recentActivity = const <DashboardActivityItem>[],
  });

  final Farm farm;
  final int totalAnimals;
  final Map<String, int> speciesCounts;
  final int lactatingAnimals;
  final int healthyAnimals;
  final int sickAnimals;
  final double todayMilk;
  final double morningMilk;
  final double eveningMilk;
  final double? yesterdayMilk;
  final List<DailyMilkPoint> last7DaysMilk;
  final int monthlyIncomeMinor;
  final int monthlyExpensesMinor;
  final List<DashboardAlert> alerts;
  final List<DashboardActivityItem> recentActivity;

  bool get hasAnyMilkData =>
      todayMilk > 0 || last7DaysMilk.any((point) => point.volume > 0);

  String get milkUnitShort => switch (farm.milkDisplayUnit.toLowerCase()) {
    'litres' || 'liters' => 'L',
    'kg' || 'kilograms' => 'kg',
    'gallons' => 'gal',
    _ => farm.milkDisplayUnit,
  };

  int get lactatingPercent =>
      totalAnimals <= 0 ? 0 : ((lactatingAnimals / totalAnimals) * 100).round();

  String get speciesSummaryLabel {
    if (totalAnimals == 0) {
      return 'No animals yet';
    }
    if (speciesCounts.isEmpty) {
      return '$totalAnimals registered';
    }
    final entries = speciesCounts.entries.where((e) => e.value > 0).toList();
    if (entries.isEmpty) return '$totalAnimals registered';
    return entries
        .take(2)
        .map((e) => '${e.value} ${e.key.toLowerCase()}')
        .join(' · ');
  }

  String get milkDeltaLabel {
    if (yesterdayMilk == null || yesterdayMilk == 0) {
      return todayMilk > 0 ? 'First recorded day' : 'No records yet';
    }
    final pct = (((todayMilk - yesterdayMilk!) / yesterdayMilk!) * 100).round();
    final sign = pct >= 0 ? '+' : '';
    return '$sign$pct% vs yesterday';
  }
}
