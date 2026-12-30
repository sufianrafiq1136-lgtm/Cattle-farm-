import '../../farms/domain/farm.dart';
import 'dashboard_summary.dart';

abstract interface class DashboardRepository {
  /// Loads real, farm-scoped dashboard data from Firestore for [farm].
  Future<DashboardSummary> fetchSummary(Farm farm);
}
