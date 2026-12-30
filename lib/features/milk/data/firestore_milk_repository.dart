import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/errors/app_failure.dart';
import '../../herd/domain/animal.dart';
import '../domain/milk_record.dart';
import '../domain/milk_repository.dart';

class FirestoreMilkRepository implements MilkRepository {
  FirestoreMilkRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  final FirebaseFirestore _firestore;

  @override
  Future<List<MilkRecord>> fetchFarmMilkRecords(String farmId) async {
    try {
      final snap = await _firestore
          .collection('farms')
          .doc(farmId)
          .collection('milkRecords')
          .orderBy('localDate', descending: true)
          .limit(300)
          .get(const GetOptions(source: Source.serverAndCache));

      final records = snap.docs
          .map((d) => MilkRecord.fromMap(d.id, farmId, d.data()))
          .where((r) => r.isActive)
          .toList();
      records.sort(_compareChronologicalDesc);
      return records;
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  @override
  Future<List<MilkRecord>> fetchAnimalMilkRecords({
    required String farmId,
    required String animalId,
  }) async {
    try {
      final snap = await _firestore
          .collection('farms')
          .doc(farmId)
          .collection('milkRecords')
          .where('animalId', isEqualTo: animalId)
          .limit(200)
          .get(const GetOptions(source: Source.serverAndCache));

      final records = snap.docs
          .map((d) => MilkRecord.fromMap(d.id, farmId, d.data()))
          .where((r) => r.isActive)
          .toList();
      records.sort(_compareChronologicalDesc);
      return records;
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  int _compareChronologicalDesc(MilkRecord a, MilkRecord b) {
    final dateCmp = b.localDate.compareTo(a.localDate);
    if (dateCmp != 0) return dateCmp;
    final ta = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final tb = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    return tb.compareTo(ta);
  }

  @override
  Future<MilkRecord> createMilkRecord({
    required String farmId,
    required String uid,
    required Animal animal,
    required MilkRecordInput input,
  }) async {
    if (!isMilkEligibleAnimal(animal)) {
      throw const AppFailure(
        FailureKind.validation,
        'Only active female animals are eligible for milk records.',
      );
    }
    final err = input.validate();
    if (err != null) {
      throw AppFailure(FailureKind.validation, err);
    }

    final trimmedTime = input.milkingTime?.trim();
    final trimmedNotes = input.notes?.trim();
    final docRef = _firestore
        .collection('farms')
        .doc(farmId)
        .collection('milkRecords')
        .doc();

    try {
      final now = FieldValue.serverTimestamp();
      await docRef.set(<String, Object?>{
        'animalId': animal.id,
        'animalTag': animal.tag,
        'animalSpecies': animal.species.value,
        'localDate': input.localDate,
        'session': input.session.value,
        'volumeMl': input.volumeMl,
        if (trimmedTime != null && trimmedTime.isNotEmpty)
          'milkingTime': trimmedTime,
        if (trimmedNotes != null && trimmedNotes.isNotEmpty)
          'notes': trimmedNotes,
        'status': MilkRecordStatus.active.value,
        'schemaVersion': 1,
        'createdBy': uid,
        'createdAt': now,
        'updatedBy': uid,
        'updatedAt': now,
      });

      final nowLocal = DateTime.now();
      return MilkRecord(
        id: docRef.id,
        farmId: farmId,
        animalId: animal.id,
        animalTag: animal.tag,
        animalSpecies: animal.species,
        localDate: input.localDate,
        session: input.session,
        volumeMl: input.volumeMl,
        milkingTime: (trimmedTime != null && trimmedTime.isNotEmpty)
            ? trimmedTime
            : null,
        notes: (trimmedNotes != null && trimmedNotes.isNotEmpty)
            ? trimmedNotes
            : null,
        createdBy: uid,
        createdAt: nowLocal,
        updatedBy: uid,
        updatedAt: nowLocal,
      );
    } on AppFailure {
      rethrow;
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  @override
  Future<MilkRecord> updateMilkRecord({
    required String farmId,
    required String uid,
    required MilkRecord existing,
    required Animal animal,
    required MilkRecordInput input,
  }) async {
    if (!isMilkEligibleAnimal(animal)) {
      throw const AppFailure(
        FailureKind.validation,
        'Only active female animals are eligible for milk records.',
      );
    }
    final err = input.validate();
    if (err != null) {
      throw AppFailure(FailureKind.validation, err);
    }

    final trimmedTime = input.milkingTime?.trim();
    final trimmedNotes = input.notes?.trim();
    final docRef = _firestore
        .collection('farms')
        .doc(farmId)
        .collection('milkRecords')
        .doc(existing.id);

    try {
      await docRef.update(<String, Object?>{
        'animalId': animal.id,
        'animalTag': animal.tag,
        'animalSpecies': animal.species.value,
        'localDate': input.localDate,
        'session': input.session.value,
        'volumeMl': input.volumeMl,
        'milkingTime': (trimmedTime != null && trimmedTime.isNotEmpty)
            ? trimmedTime
            : FieldValue.delete(),
        'notes': (trimmedNotes != null && trimmedNotes.isNotEmpty)
            ? trimmedNotes
            : FieldValue.delete(),
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return MilkRecord(
        id: existing.id,
        farmId: farmId,
        animalId: animal.id,
        animalTag: animal.tag,
        animalSpecies: animal.species,
        localDate: input.localDate,
        session: input.session,
        volumeMl: input.volumeMl,
        milkingTime: (trimmedTime != null && trimmedTime.isNotEmpty)
            ? trimmedTime
            : null,
        notes: (trimmedNotes != null && trimmedNotes.isNotEmpty)
            ? trimmedNotes
            : null,
        createdBy: existing.createdBy,
        createdAt: existing.createdAt,
        updatedBy: uid,
        updatedAt: DateTime.now(),
      );
    } on AppFailure {
      rethrow;
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  @override
  Future<void> softDeleteMilkRecord({
    required String farmId,
    required String uid,
    required MilkRecord existing,
  }) async {
    final docRef = _firestore
        .collection('farms')
        .doc(farmId)
        .collection('milkRecords')
        .doc(existing.id);

    try {
      final now = FieldValue.serverTimestamp();
      await docRef.update(<String, Object?>{
        'status': MilkRecordStatus.deleted.value,
        'deletedBy': uid,
        'deletedAt': now,
        'updatedBy': uid,
        'updatedAt': now,
      });
    } catch (error) {
      throw AppFailure.from(error);
    }
  }
}
