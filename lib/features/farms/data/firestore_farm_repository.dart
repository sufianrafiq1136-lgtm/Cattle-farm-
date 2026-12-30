import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/config/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../domain/farm.dart';
import '../domain/farm_repository.dart';

class FirestoreFarmRepository implements FarmRepository {
  FirestoreFarmRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  final FirebaseFirestore _firestore;

  Future<T> _safe<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  void _validate(String? message) {
    if (message != null) throw AppFailure(FailureKind.validation, message);
  }

  @override
  Future<List<Farm>> fetchUserFarms(String uid) => _safe(() async {
    final trimmedUid = uid.trim();
    if (trimmedUid.isEmpty) {
      throw const AppFailure(
        FailureKind.invalidCredentials,
        'Please sign in again.',
      );
    }

    // Navigation links are hints only; membership and farm docs are verified below.
    final linksSnapshot = await _firestore
        .collection('users')
        .doc(trimmedUid)
        .collection('farmLinks')
        .limit(AppConstants.defaultPageSize)
        .get(const GetOptions(source: Source.serverAndCache));

    if (linksSnapshot.docs.isEmpty) {
      return const <Farm>[];
    }

    final farms = <Farm>[];
    for (final linkDoc in linksSnapshot.docs) {
      final farmId = (linkDoc.data()['farmId'] as String? ?? linkDoc.id).trim();
      if (farmId.isEmpty) continue;

      final memberDoc = await _firestore
          .collection('farms')
          .doc(farmId)
          .collection('members')
          .doc(trimmedUid)
          .get(const GetOptions(source: Source.serverAndCache));

      if (!memberDoc.exists || memberDoc.data()?['status'] != 'active') {
        continue;
      }

      final farmDoc = await _firestore
          .collection('farms')
          .doc(farmId)
          .get(const GetOptions(source: Source.serverAndCache));

      if (!farmDoc.exists) continue;
      final data = farmDoc.data();
      if (data == null || data['status'] != 'active') continue;
      farms.add(Farm.fromMap(farmDoc.id, data));
    }

    return farms;
  });

  @override
  Future<Farm> createFarm({
    required String uid,
    required CreateFarmInput input,
  }) => _safe(() async {
    final trimmedUid = uid.trim();
    final farmId = input.farmId.trim();
    if (trimmedUid.isEmpty || farmId.isEmpty) {
      throw const AppFailure(
        FailureKind.validation,
        'Farm setup details are incomplete.',
      );
    }
    _validate(FarmValidators.farmName(input.name));
    _validate(FarmValidators.ownerName(input.ownerName));
    _validate(FarmValidators.cityDistrict(input.cityDistrict));

    final farmRef = _firestore.collection('farms').doc(farmId);
    final memberRef = farmRef.collection('members').doc(trimmedUid);
    final userRef = _firestore.collection('users').doc(trimmedUid);
    final linkRef = userRef.collection('farmLinks').doc(farmId);

    final now = FieldValue.serverTimestamp();
    final trimmedName = input.name.trim();
    final trimmedOwner = input.ownerName.trim();
    final trimmedCity = input.cityDistrict.trim();

    final batch = _firestore.batch();
    batch.set(farmRef, {
      'name': trimmedName,
      'ownerUid': trimmedUid,
      'ownerName': trimmedOwner,
      'cityDistrict': trimmedCity,
      if (input.estimatedAnimalCount != null)
        'estimatedAnimalCount': input.estimatedAnimalCount,
      'milkDisplayUnit': input.milkDisplayUnit,
      'currency': input.currency,
      'timezone': input.timezone,
      'status': 'active',
      'schemaVersion': 1,
      'createdBy': trimmedUid,
      'createdAt': now,
      'updatedBy': trimmedUid,
      'updatedAt': now,
    });
    batch.set(memberRef, {
      'uid': trimmedUid,
      'role': 'owner',
      'status': 'active',
      'joinedAt': now,
      'createdAt': now,
      'updatedAt': now,
    });
    batch.set(userRef, {
      'displayName': trimmedOwner,
      'activeFarmId': farmId,
      'createdAt': now,
      'updatedAt': now,
    }, SetOptions(merge: true));
    batch.set(linkRef, {
      'farmId': farmId,
      'displayName': trimmedName,
      'cityDistrict': trimmedCity,
      'createdAt': now,
      'updatedAt': now,
    });

    // Report success only after server/commit acknowledgement.
    await batch.commit();

    return Farm(
      id: farmId,
      name: trimmedName,
      ownerUid: trimmedUid,
      ownerName: trimmedOwner,
      cityDistrict: trimmedCity,
      estimatedAnimalCount: input.estimatedAnimalCount,
      milkDisplayUnit: input.milkDisplayUnit,
      currency: input.currency,
      timezone: input.timezone,
    );
  });
}
