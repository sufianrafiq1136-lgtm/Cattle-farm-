import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/firebase_providers.dart';
import '../../auth/application/auth_providers.dart';
import '../data/firestore_farm_repository.dart';
import '../domain/farm.dart';
import '../domain/farm_repository.dart';

final farmRepositoryProvider = FutureProvider<FarmRepository>((ref) async {
  final firestore = await ref.watch(firestoreProvider.future);
  return FirestoreFarmRepository(firestore: firestore);
});

final userFarmsProvider = FutureProvider<List<Farm>>((ref) async {
  final user = ref.watch(
    authSessionProvider.select((session) => session.asData?.value),
  );
  if (user == null || !user.emailVerified) {
    return const <Farm>[];
  }
  final repository = await ref.watch(farmRepositoryProvider.future);
  return repository.fetchUserFarms(user.uid);
});

final activeFarmIdProvider = NotifierProvider<ActiveFarmIdNotifier, String?>(
  ActiveFarmIdNotifier.new,
);

class ActiveFarmIdNotifier extends Notifier<String?> {
  @override
  String? build() {
    // Reset active farm selection whenever the signed-in user changes.
    ref.watch(authSessionProvider.select((s) => s.asData?.value?.uid));
    return null;
  }

  void select(String? farmId) => state = farmId;
}

final activeFarmProvider = Provider<Farm?>((ref) {
  final farms = ref.watch(userFarmsProvider).asData?.value;
  if (farms == null || farms.isEmpty) return null;
  final selectedId = ref.watch(activeFarmIdProvider);
  if (selectedId != null) {
    for (final farm in farms) {
      if (farm.id == selectedId) return farm;
    }
  }
  return farms.first;
});

final farmSetupActionsProvider = AsyncNotifierProvider<FarmSetupActions, void>(
  FarmSetupActions.new,
);

class FarmSetupActions extends AsyncNotifier<void> {
  @override
  void build() {
    ref.watch(authSessionProvider.select((s) => s.asData?.value?.uid));
  }

  Future<Farm?> createFarm(CreateFarmInput input) async {
    if (state.isLoading) return null;
    final user = ref.read(authSessionProvider).asData?.value;
    if (user == null || !user.emailVerified) {
      state = AsyncError(
        const AppFailure(
          FailureKind.permissionDenied,
          'Verify your email before creating a farm.',
        ),
        StackTrace.current,
      );
      return null;
    }
    state = const AsyncLoading();
    try {
      final repo = await ref.read(farmRepositoryProvider.future);
      final created = await repo.createFarm(uid: user.uid, input: input);
      if (ref.mounted) {
        ref.read(activeFarmIdProvider.notifier).select(created.id);
        ref.invalidate(userFarmsProvider);
        state = const AsyncData(null);
      }
      return created;
    } catch (error, stack) {
      if (ref.mounted) state = AsyncError(AppFailure.from(error), stack);
      return null;
    }
  }
}
