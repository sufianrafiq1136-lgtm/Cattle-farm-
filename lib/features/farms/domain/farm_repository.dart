import 'farm.dart';

abstract interface class FarmRepository {
  /// Returns farms where [uid] holds an active authoritative membership.
  /// Network or permission failures throw [AppFailure] instead of returning [].
  Future<List<Farm>> fetchUserFarms(String uid);

  /// Atomically creates a farm, its owner membership, and the user's private
  /// profile/navigation link using the caller-supplied [CreateFarmInput.farmId]
  /// so retries remain idempotent.
  Future<Farm> createFarm({
    required String uid,
    required CreateFarmInput input,
  });
}
