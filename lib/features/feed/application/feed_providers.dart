import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/firebase_providers.dart';
import '../../auth/application/auth_providers.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../farms/application/farm_providers.dart';
import '../data/firestore_feed_repository.dart';
import '../domain/feed_models.dart';
import '../domain/feed_repository.dart';

final feedRepositoryProvider = FutureProvider<FeedRepository>((ref) async {
  final firestore = await ref.watch(firestoreProvider.future);
  return FirestoreFeedRepository(firestore: firestore);
});

final farmFeedItemsProvider = FutureProvider<List<FeedItem>>((ref) async {
  final farm = ref.watch(activeFarmProvider);
  if (farm == null) return const <FeedItem>[];
  final repo = await ref.watch(feedRepositoryProvider.future);
  return repo.fetchFeedItems(farm.id);
});

final farmFeedTransactionsProvider = FutureProvider<List<FeedTransaction>>((
  ref,
) async {
  final farm = ref.watch(activeFarmProvider);
  if (farm == null) return const <FeedTransaction>[];
  final repo = await ref.watch(feedRepositoryProvider.future);
  return repo.fetchFeedTransactions(farm.id);
});

final feedDashboardSummaryProvider = Provider<AsyncValue<FeedDashboardSummary>>(
  (ref) {
    final itemsAsync = ref.watch(farmFeedItemsProvider);
    final txsAsync = ref.watch(farmFeedTransactionsProvider);
    if (itemsAsync.isLoading || txsAsync.isLoading) {
      return const AsyncLoading();
    }
    if (itemsAsync.hasError) {
      return AsyncError(itemsAsync.error!, itemsAsync.stackTrace!);
    }
    if (txsAsync.hasError) {
      return AsyncError(txsAsync.error!, txsAsync.stackTrace!);
    }
    return AsyncData(
      computeFeedSummary(
        items: itemsAsync.asData?.value ?? const <FeedItem>[],
        transactions: txsAsync.asData?.value ?? const <FeedTransaction>[],
      ),
    );
  },
);

final feedActionsProvider = AsyncNotifierProvider<FeedActions, void>(
  FeedActions.new,
);

class FeedActions extends AsyncNotifier<void> {
  @override
  void build() {
    ref.watch(authSessionProvider.select((s) => s.asData?.value?.uid));
  }

  void _invalidateAll() {
    ref.invalidate(farmFeedItemsProvider);
    ref.invalidate(farmFeedTransactionsProvider);
    ref.invalidate(dashboardSummaryProvider);
  }

  ({String uid, String farmId})? _requireOwnerContext(String actionLabel) {
    final user = ref.read(authSessionProvider).asData?.value;
    final farm = ref.read(activeFarmProvider);
    if (user == null || !user.emailVerified || farm == null) {
      state = AsyncError(
        AppFailure(
          FailureKind.permissionDenied,
          'Sign in with a verified Farm Owner account before $actionLabel.',
        ),
        StackTrace.current,
      );
      return null;
    }
    return (uid: user.uid, farmId: farm.id);
  }

  Future<FeedItem?> createFeedItem(FeedItemInput input) async {
    if (state.isLoading) return null;
    final ctx = _requireOwnerContext('adding feed items');
    if (ctx == null) return null;

    state = const AsyncLoading();
    try {
      final repo = await ref.read(feedRepositoryProvider.future);
      final created = await repo.createFeedItem(
        farmId: ctx.farmId,
        uid: ctx.uid,
        input: input,
      );
      if (ref.mounted) {
        _invalidateAll();
        state = const AsyncData(null);
      }
      return created;
    } catch (error, stack) {
      if (ref.mounted) state = AsyncError(AppFailure.from(error), stack);
      return null;
    }
  }

  Future<FeedItem?> updateFeedItem({
    required FeedItem existing,
    required FeedItemInput input,
  }) async {
    if (state.isLoading) return null;
    final ctx = _requireOwnerContext('editing feed items');
    if (ctx == null) return null;

    state = const AsyncLoading();
    try {
      final repo = await ref.read(feedRepositoryProvider.future);
      final updated = await repo.updateFeedItem(
        farmId: ctx.farmId,
        uid: ctx.uid,
        existing: existing,
        input: input,
      );
      if (ref.mounted) {
        _invalidateAll();
        state = const AsyncData(null);
      }
      return updated;
    } catch (error, stack) {
      if (ref.mounted) state = AsyncError(AppFailure.from(error), stack);
      return null;
    }
  }

  Future<bool> archiveFeedItem(FeedItem existing) async {
    if (state.isLoading) return false;
    final ctx = _requireOwnerContext('archiving feed items');
    if (ctx == null) return false;

    state = const AsyncLoading();
    try {
      final repo = await ref.read(feedRepositoryProvider.future);
      await repo.archiveFeedItem(
        farmId: ctx.farmId,
        uid: ctx.uid,
        existing: existing,
      );
      if (ref.mounted) {
        _invalidateAll();
        state = const AsyncData(null);
      }
      return true;
    } catch (error, stack) {
      if (ref.mounted) state = AsyncError(AppFailure.from(error), stack);
      return false;
    }
  }

  Future<FeedTransaction?> recordPurchase(FeedPurchaseInput input) async {
    if (state.isLoading) return null;
    final ctx = _requireOwnerContext('recording feed purchases');
    if (ctx == null) return null;

    state = const AsyncLoading();
    try {
      final repo = await ref.read(feedRepositoryProvider.future);
      final tx = await repo.recordPurchase(
        farmId: ctx.farmId,
        uid: ctx.uid,
        input: input,
      );
      if (ref.mounted) {
        _invalidateAll();
        state = const AsyncData(null);
      }
      return tx;
    } catch (error, stack) {
      if (ref.mounted) state = AsyncError(AppFailure.from(error), stack);
      return null;
    }
  }

  Future<FeedTransaction?> recordConsumption(FeedConsumptionInput input) async {
    if (state.isLoading) return null;
    final ctx = _requireOwnerContext('recording feed consumption');
    if (ctx == null) return null;

    state = const AsyncLoading();
    try {
      final repo = await ref.read(feedRepositoryProvider.future);
      final tx = await repo.recordConsumption(
        farmId: ctx.farmId,
        uid: ctx.uid,
        input: input,
      );
      if (ref.mounted) {
        _invalidateAll();
        state = const AsyncData(null);
      }
      return tx;
    } catch (error, stack) {
      if (ref.mounted) state = AsyncError(AppFailure.from(error), stack);
      return null;
    }
  }

  Future<FeedTransaction?> recordAdjustment(FeedAdjustmentInput input) async {
    if (state.isLoading) return null;
    final ctx = _requireOwnerContext('adjusting feed stock');
    if (ctx == null) return null;

    state = const AsyncLoading();
    try {
      final repo = await ref.read(feedRepositoryProvider.future);
      final tx = await repo.recordAdjustment(
        farmId: ctx.farmId,
        uid: ctx.uid,
        input: input,
      );
      if (ref.mounted) {
        _invalidateAll();
        state = const AsyncData(null);
      }
      return tx;
    } catch (error, stack) {
      if (ref.mounted) state = AsyncError(AppFailure.from(error), stack);
      return null;
    }
  }
}
