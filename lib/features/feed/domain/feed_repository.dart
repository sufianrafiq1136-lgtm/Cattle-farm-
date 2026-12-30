import 'feed_models.dart';

abstract interface class FeedRepository {
  Future<List<FeedItem>> fetchFeedItems(String farmId);

  Future<List<FeedTransaction>> fetchFeedTransactions(String farmId);

  Future<FeedItem> createFeedItem({
    required String farmId,
    required String uid,
    required FeedItemInput input,
  });

  Future<FeedItem> updateFeedItem({
    required String farmId,
    required String uid,
    required FeedItem existing,
    required FeedItemInput input,
  });

  Future<FeedItem> archiveFeedItem({
    required String farmId,
    required String uid,
    required FeedItem existing,
  });

  Future<FeedTransaction> recordPurchase({
    required String farmId,
    required String uid,
    required FeedPurchaseInput input,
  });

  Future<FeedTransaction> recordConsumption({
    required String farmId,
    required String uid,
    required FeedConsumptionInput input,
  });

  Future<FeedTransaction> recordAdjustment({
    required String farmId,
    required String uid,
    required FeedAdjustmentInput input,
  });
}
