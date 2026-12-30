import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/firebase_providers.dart';
import '../../farms/application/farm_providers.dart';
import '../data/firestore_dashboard_repository.dart';
import '../domain/dashboard_repository.dart';
import '../domain/dashboard_summary.dart';

final dashboardRepositoryProvider = FutureProvider<DashboardRepository>((
  ref,
) async {
  final firestore = await ref.watch(firestoreProvider.future);
  return FirestoreDashboardRepository(firestore: firestore);
});

final dashboardSummaryProvider = FutureProvider<DashboardSummary?>((ref) async {
  final farm = ref.watch(activeFarmProvider);
  if (farm == null) return null;
  final repository = await ref.watch(dashboardRepositoryProvider.future);
  return repository.fetchSummary(farm);
});
