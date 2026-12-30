import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/firebase_providers.dart';
import '../../auth/application/auth_providers.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../farms/application/farm_providers.dart';
import '../data/firestore_herd_repository.dart';
import '../domain/animal.dart';
import '../domain/animal_history_event.dart';
import '../domain/herd_repository.dart';

final herdRepositoryProvider = FutureProvider<HerdRepository>((ref) async {
  final firestore = await ref.watch(firestoreProvider.future);
  return FirestoreHerdRepository(firestore: firestore);
});

final farmAnimalsProvider = FutureProvider<List<Animal>>((ref) async {
  final farm = ref.watch(activeFarmProvider);
  if (farm == null) return const <Animal>[];
  final repository = await ref.watch(herdRepositoryProvider.future);
  return repository.fetchAnimals(farm.id);
});

final animalByIdProvider = FutureProvider.family<Animal?, String>((
  ref,
  animalId,
) async {
  final farm = ref.watch(activeFarmProvider);
  if (farm == null) return null;
  final repository = await ref.watch(herdRepositoryProvider.future);
  return repository.fetchAnimalById(farmId: farm.id, animalId: animalId);
});

final animalHistoryProvider =
    FutureProvider.family<List<AnimalHistoryEvent>, String>((
      ref,
      animalId,
    ) async {
      final farm = ref.watch(activeFarmProvider);
      if (farm == null) return const <AnimalHistoryEvent>[];
      final repository = await ref.watch(herdRepositoryProvider.future);
      return repository.fetchAnimalHistory(farmId: farm.id, animalId: animalId);
    });

final herdActionsProvider = AsyncNotifierProvider<HerdActions, void>(
  HerdActions.new,
);

class HerdActions extends AsyncNotifier<void> {
  @override
  void build() {
    ref.watch(authSessionProvider.select((s) => s.asData?.value?.uid));
  }

  Future<Animal?> createAnimal(CreateAnimalInput input) async {
    if (state.isLoading) return null;
    final user = ref.read(authSessionProvider).asData?.value;
    final farm = ref.read(activeFarmProvider);
    if (user == null || !user.emailVerified || farm == null) {
      state = AsyncError(
        const AppFailure(
          FailureKind.permissionDenied,
          'Sign in with a verified account and active farm before adding animals.',
        ),
        StackTrace.current,
      );
      return null;
    }

    state = const AsyncLoading();
    try {
      final repo = await ref.read(herdRepositoryProvider.future);
      final created = await repo.createAnimal(
        farmId: farm.id,
        uid: user.uid,
        input: input,
      );
      if (ref.mounted) {
        ref.invalidate(farmAnimalsProvider);
        ref.invalidate(dashboardSummaryProvider);
        state = const AsyncData(null);
      }
      return created;
    } catch (error, stack) {
      if (ref.mounted) {
        state = AsyncError(AppFailure.from(error), stack);
      }
      return null;
    }
  }

  Future<Animal?> updateAnimal({
    required Animal existing,
    required CreateAnimalInput input,
  }) async {
    if (state.isLoading) return null;
    final user = ref.read(authSessionProvider).asData?.value;
    final farm = ref.read(activeFarmProvider);
    if (user == null || !user.emailVerified || farm == null) {
      state = AsyncError(
        const AppFailure(
          FailureKind.permissionDenied,
          'Sign in with a verified account and active farm before editing animals.',
        ),
        StackTrace.current,
      );
      return null;
    }

    state = const AsyncLoading();
    try {
      final repo = await ref.read(herdRepositoryProvider.future);
      final updated = await repo.updateAnimal(
        farmId: farm.id,
        uid: user.uid,
        existing: existing,
        input: input,
      );
      if (ref.mounted) {
        ref.invalidate(farmAnimalsProvider);
        ref.invalidate(animalByIdProvider(existing.id));
        ref.invalidate(animalHistoryProvider(existing.id));
        ref.invalidate(dashboardSummaryProvider);
        state = const AsyncData(null);
      }
      return updated;
    } catch (error, stack) {
      if (ref.mounted) {
        state = AsyncError(AppFailure.from(error), stack);
      }
      return null;
    }
  }

  Future<Animal?> updateLifecycleStatus({
    required Animal existing,
    required AnimalLifecycleStatus newStatus,
    String? reason,
  }) async {
    if (state.isLoading) return null;
    final user = ref.read(authSessionProvider).asData?.value;
    final farm = ref.read(activeFarmProvider);
    if (user == null || !user.emailVerified || farm == null) {
      state = AsyncError(
        const AppFailure(
          FailureKind.permissionDenied,
          'Sign in with a verified account and active farm before changing animal status.',
        ),
        StackTrace.current,
      );
      return null;
    }

    state = const AsyncLoading();
    try {
      final repo = await ref.read(herdRepositoryProvider.future);
      final updated = await repo.updateLifecycleStatus(
        farmId: farm.id,
        uid: user.uid,
        existing: existing,
        newStatus: newStatus,
        reason: reason,
      );
      if (ref.mounted) {
        ref.invalidate(farmAnimalsProvider);
        ref.invalidate(animalByIdProvider(existing.id));
        ref.invalidate(animalHistoryProvider(existing.id));
        ref.invalidate(dashboardSummaryProvider);
        state = const AsyncData(null);
      }
      return updated;
    } catch (error, stack) {
      if (ref.mounted) {
        state = AsyncError(AppFailure.from(error), stack);
      }
      return null;
    }
  }
}
