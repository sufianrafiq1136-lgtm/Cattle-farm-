import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/firebase_providers.dart';
import '../../auth/application/auth_providers.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../farms/application/farm_providers.dart';
import '../../herd/domain/animal.dart';
import '../data/firestore_milk_repository.dart';
import '../domain/milk_record.dart';
import '../domain/milk_repository.dart';

final milkRepositoryProvider = FutureProvider<MilkRepository>((ref) async {
  final firestore = await ref.watch(firestoreProvider.future);
  return FirestoreMilkRepository(firestore: firestore);
});

final farmMilkRecordsProvider = FutureProvider<List<MilkRecord>>((ref) async {
  final farm = ref.watch(activeFarmProvider);
  if (farm == null) return const <MilkRecord>[];
  final repo = await ref.watch(milkRepositoryProvider.future);
  return repo.fetchFarmMilkRecords(farm.id);
});

final milkAnalyticsProvider = Provider<AsyncValue<MilkAnalyticsSummary>>((ref) {
  return ref
      .watch(farmMilkRecordsProvider)
      .whenData((records) => computeMilkAnalytics(records));
});

final animalMilkRecordsProvider =
    FutureProvider.family<List<MilkRecord>, String>((ref, animalId) async {
      final farm = ref.watch(activeFarmProvider);
      if (farm == null) return const <MilkRecord>[];
      final repo = await ref.watch(milkRepositoryProvider.future);
      return repo.fetchAnimalMilkRecords(farmId: farm.id, animalId: animalId);
    });

final milkActionsProvider = AsyncNotifierProvider<MilkActions, void>(
  MilkActions.new,
);

class MilkActions extends AsyncNotifier<void> {
  @override
  void build() {
    ref.watch(authSessionProvider.select((s) => s.asData?.value?.uid));
  }

  Future<MilkRecord?> createRecord({
    required Animal animal,
    required MilkRecordInput input,
  }) async {
    if (state.isLoading) return null;
    final user = ref.read(authSessionProvider).asData?.value;
    final farm = ref.read(activeFarmProvider);
    if (user == null || !user.emailVerified || farm == null) {
      state = AsyncError(
        const AppFailure(
          FailureKind.permissionDenied,
          'Sign in with a verified account and active farm before recording milk.',
        ),
        StackTrace.current,
      );
      return null;
    }

    state = const AsyncLoading();
    try {
      final repo = await ref.read(milkRepositoryProvider.future);
      final created = await repo.createMilkRecord(
        farmId: farm.id,
        uid: user.uid,
        animal: animal,
        input: input,
      );
      if (ref.mounted) {
        ref.invalidate(farmMilkRecordsProvider);
        ref.invalidate(animalMilkRecordsProvider(animal.id));
        ref.invalidate(dashboardSummaryProvider);
        state = const AsyncData(null);
      }
      return created;
    } catch (error, stack) {
      if (ref.mounted) state = AsyncError(AppFailure.from(error), stack);
      return null;
    }
  }

  Future<MilkRecord?> updateRecord({
    required MilkRecord existing,
    required Animal animal,
    required MilkRecordInput input,
  }) async {
    if (state.isLoading) return null;
    final user = ref.read(authSessionProvider).asData?.value;
    final farm = ref.read(activeFarmProvider);
    if (user == null || !user.emailVerified || farm == null) {
      state = AsyncError(
        const AppFailure(
          FailureKind.permissionDenied,
          'Sign in with a verified account and active farm before editing milk records.',
        ),
        StackTrace.current,
      );
      return null;
    }

    state = const AsyncLoading();
    try {
      final repo = await ref.read(milkRepositoryProvider.future);
      final updated = await repo.updateMilkRecord(
        farmId: farm.id,
        uid: user.uid,
        existing: existing,
        animal: animal,
        input: input,
      );
      if (ref.mounted) {
        ref.invalidate(farmMilkRecordsProvider);
        ref.invalidate(animalMilkRecordsProvider(existing.animalId));
        ref.invalidate(animalMilkRecordsProvider(animal.id));
        ref.invalidate(dashboardSummaryProvider);
        state = const AsyncData(null);
      }
      return updated;
    } catch (error, stack) {
      if (ref.mounted) state = AsyncError(AppFailure.from(error), stack);
      return null;
    }
  }

  Future<bool> softDeleteRecord(MilkRecord existing) async {
    if (state.isLoading) return false;
    final user = ref.read(authSessionProvider).asData?.value;
    final farm = ref.read(activeFarmProvider);
    if (user == null || !user.emailVerified || farm == null) {
      state = AsyncError(
        const AppFailure(
          FailureKind.permissionDenied,
          'Sign in with a verified account and active farm before deleting milk records.',
        ),
        StackTrace.current,
      );
      return false;
    }

    state = const AsyncLoading();
    try {
      final repo = await ref.read(milkRepositoryProvider.future);
      await repo.softDeleteMilkRecord(
        farmId: farm.id,
        uid: user.uid,
        existing: existing,
      );
      if (ref.mounted) {
        ref.invalidate(farmMilkRecordsProvider);
        ref.invalidate(animalMilkRecordsProvider(existing.animalId));
        ref.invalidate(dashboardSummaryProvider);
        state = const AsyncData(null);
      }
      return true;
    } catch (error, stack) {
      if (ref.mounted) state = AsyncError(AppFailure.from(error), stack);
      return false;
    }
  }
}
