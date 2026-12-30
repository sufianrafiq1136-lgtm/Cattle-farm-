import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/errors/app_failure.dart';
import '../domain/animal.dart';
import '../domain/animal_history_event.dart';
import '../domain/herd_repository.dart';

class FirestoreHerdRepository implements HerdRepository {
  FirestoreHerdRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  final FirebaseFirestore _firestore;

  @override
  Future<List<Animal>> fetchAnimals(String farmId) async {
    try {
      final snapshot = await _firestore
          .collection('farms')
          .doc(farmId)
          .collection('animals')
          .orderBy('createdAt', descending: true)
          .limit(200)
          .get(const GetOptions(source: Source.serverAndCache));

      return snapshot.docs
          .map((doc) => Animal.fromMap(doc.id, farmId, doc.data()))
          .toList(growable: false);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  @override
  Future<Animal?> fetchAnimalById({
    required String farmId,
    required String animalId,
  }) async {
    try {
      final doc = await _firestore
          .collection('farms')
          .doc(farmId)
          .collection('animals')
          .doc(animalId)
          .get(const GetOptions(source: Source.serverAndCache));
      if (!doc.exists || doc.data() == null) return null;
      return Animal.fromMap(doc.id, farmId, doc.data()!);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  @override
  Future<Animal> createAnimal({
    required String farmId,
    required String uid,
    required CreateAnimalInput input,
  }) async {
    final validationError = input.validate();
    if (validationError != null) {
      throw AppFailure(FailureKind.validation, validationError);
    }

    final trimmedTag = input.tag.trim();
    final normalizedTag = input.normalizedTag;
    final trimmedName = input.name?.trim();
    final trimmedCustomSpecies = input.species == AnimalSpecies.other
        ? input.customSpecies?.trim()
        : null;
    final trimmedBreed = input.breed.trim();
    final trimmedStall = input.herdStall?.trim();
    final trimmedMilkTeeth = input.milkTeeth?.trim();
    final trimmedSire = input.sireInfo?.trim();
    final trimmedDam = input.damInfo?.trim();
    final trimmedNotes = input.notes?.trim();

    final farmRef = _firestore.collection('farms').doc(farmId);
    final tagRef = farmRef.collection('animalTags').doc(normalizedTag);
    final animalRef = farmRef.collection('animals').doc();
    final historyRef = animalRef.collection('history').doc();

    try {
      await _firestore.runTransaction((transaction) async {
        final existingTag = await transaction.get(tagRef);
        if (existingTag.exists) {
          throw AppFailure(
            FailureKind.validation,
            'Tag $trimmedTag is already used in this farm.',
          );
        }

        final now = FieldValue.serverTimestamp();
        final animalData = <String, Object?>{
          'tag': trimmedTag,
          'normalizedTag': normalizedTag,
          if (trimmedName != null && trimmedName.isNotEmpty) ...{
            'name': trimmedName,
            'normalizedName': trimmedName.toLowerCase(),
          },
          'species': input.species.value,
          if (trimmedCustomSpecies != null && trimmedCustomSpecies.isNotEmpty)
            'customSpecies': trimmedCustomSpecies,
          'sex': input.sex.value,
          'breed': trimmedBreed,
          if (trimmedStall != null && trimmedStall.isNotEmpty)
            'herdStall': trimmedStall,
          if (input.dateOfBirth != null && input.dateOfBirth!.isNotEmpty)
            'dateOfBirth': input.dateOfBirth,
          'origin': input.origin.value,
          if (input.origin == AnimalOrigin.purchased) ...{
            if (input.purchaseDate != null && input.purchaseDate!.isNotEmpty)
              'purchaseDate': input.purchaseDate,
            if (input.purchasePriceMinor != null)
              'purchasePriceMinor': input.purchasePriceMinor,
            if (input.paidAmountMinor != null)
              'paidAmountMinor': input.paidAmountMinor,
            if (input.outstandingAmountMinor != null)
              'outstandingAmountMinor': input.outstandingAmountMinor,
          },
          'healthStatus': input.healthStatus.value,
          if (input.sex == AnimalSex.female) ...{
            if (input.reproductiveStatus != null)
              'reproductiveStatus': input.reproductiveStatus!.value,
            if (input.lactationNumber != null)
              'lactationNumber': input.lactationNumber,
          },
          if (trimmedMilkTeeth != null && trimmedMilkTeeth.isNotEmpty)
            'milkTeeth': trimmedMilkTeeth,
          if (trimmedSire != null && trimmedSire.isNotEmpty)
            'sireInfo': trimmedSire,
          if (trimmedDam != null && trimmedDam.isNotEmpty)
            'damInfo': trimmedDam,
          if (trimmedNotes != null && trimmedNotes.isNotEmpty)
            'notes': trimmedNotes,
          'lifecycleStatus': AnimalLifecycleStatus.active.value,
          'schemaVersion': 1,
          'createdBy': uid,
          'createdAt': now,
          'updatedBy': uid,
          'updatedAt': now,
        };

        final tagData = <String, Object?>{
          'animalId': animalRef.id,
          'tag': trimmedTag,
          'normalizedTag': normalizedTag,
          'createdBy': uid,
          'createdAt': now,
        };

        final speciesLabel =
            (trimmedCustomSpecies != null && trimmedCustomSpecies.isNotEmpty)
            ? trimmedCustomSpecies
            : input.species.label;
        final historyData = <String, Object?>{
          'eventType': AnimalHistoryEventType.registered.value,
          'description':
              'Registered $trimmedTag ($trimmedBreed $speciesLabel, ${input.sex.label})',
          'oldValues': const <String, String>{},
          'newValues': <String, String>{
            'tag': trimmedTag,
            'species': speciesLabel,
            'breed': trimmedBreed,
            'healthStatus': input.healthStatus.label,
          },
          'actorUid': uid,
          'occurredAt': now,
        };

        transaction.set(animalRef, animalData);
        transaction.set(tagRef, tagData);
        transaction.set(historyRef, historyData);
      });

      final nowLocal = DateTime.now();
      return Animal(
        id: animalRef.id,
        farmId: farmId,
        tag: trimmedTag,
        normalizedTag: normalizedTag,
        name: (trimmedName != null && trimmedName.isNotEmpty)
            ? trimmedName
            : null,
        species: input.species,
        customSpecies:
            (trimmedCustomSpecies != null && trimmedCustomSpecies.isNotEmpty)
            ? trimmedCustomSpecies
            : null,
        sex: input.sex,
        breed: trimmedBreed,
        herdStall: (trimmedStall != null && trimmedStall.isNotEmpty)
            ? trimmedStall
            : null,
        dateOfBirth: input.dateOfBirth,
        origin: input.origin,
        purchaseDate: input.origin == AnimalOrigin.purchased
            ? input.purchaseDate
            : null,
        purchasePriceMinor: input.origin == AnimalOrigin.purchased
            ? input.purchasePriceMinor
            : null,
        paidAmountMinor: input.origin == AnimalOrigin.purchased
            ? input.paidAmountMinor
            : null,
        outstandingAmountMinor: input.outstandingAmountMinor,
        healthStatus: input.healthStatus,
        reproductiveStatus: input.sex == AnimalSex.female
            ? input.reproductiveStatus
            : null,
        lactationNumber: input.sex == AnimalSex.female
            ? input.lactationNumber
            : null,
        milkTeeth: (trimmedMilkTeeth != null && trimmedMilkTeeth.isNotEmpty)
            ? trimmedMilkTeeth
            : null,
        sireInfo: (trimmedSire != null && trimmedSire.isNotEmpty)
            ? trimmedSire
            : null,
        damInfo: (trimmedDam != null && trimmedDam.isNotEmpty)
            ? trimmedDam
            : null,
        notes: (trimmedNotes != null && trimmedNotes.isNotEmpty)
            ? trimmedNotes
            : null,
        localPhotoPath: input.localPhotoPath,
        createdAt: nowLocal,
        updatedAt: nowLocal,
      );
    } on AppFailure {
      rethrow;
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  @override
  Future<Animal> updateAnimal({
    required String farmId,
    required String uid,
    required Animal existing,
    required CreateAnimalInput input,
  }) async {
    final validationError = input.validate();
    if (validationError != null) {
      throw AppFailure(FailureKind.validation, validationError);
    }

    final trimmedTag = input.tag.trim();
    final newNormalizedTag = input.normalizedTag;
    final tagChanged = newNormalizedTag != existing.normalizedTag;
    final trimmedCustomSpecies = input.species == AnimalSpecies.other
        ? input.customSpecies?.trim()
        : null;
    final trimmedBreed = input.breed.trim();
    final trimmedStall = input.herdStall?.trim();
    final trimmedMilkTeeth = input.milkTeeth?.trim();
    final trimmedSire = input.sireInfo?.trim();
    final trimmedDam = input.damInfo?.trim();
    final trimmedNotes = input.notes?.trim();

    final historyDrafts = buildAnimalEditHistoryDrafts(
      previous: existing,
      next: input,
    );

    final farmRef = _firestore.collection('farms').doc(farmId);
    final animalRef = farmRef.collection('animals').doc(existing.id);
    final oldTagRef = farmRef
        .collection('animalTags')
        .doc(existing.normalizedTag);
    final newTagRef = farmRef.collection('animalTags').doc(newNormalizedTag);

    try {
      await _firestore.runTransaction((transaction) async {
        final currentSnap = await transaction.get(animalRef);
        if (!currentSnap.exists) {
          throw const AppFailure(
            FailureKind.unknown,
            'This animal record no longer exists.',
          );
        }

        if (tagChanged) {
          final conflictingTag = await transaction.get(newTagRef);
          if (conflictingTag.exists) {
            throw AppFailure(
              FailureKind.validation,
              'Tag $trimmedTag is already used in this farm.',
            );
          }
        }

        final now = FieldValue.serverTimestamp();
        Object? optStr(String? v) =>
            (v != null && v.isNotEmpty) ? v : FieldValue.delete();
        Object? optInt(int? v) => v ?? FieldValue.delete();

        final updates = <String, Object?>{
          'tag': trimmedTag,
          'normalizedTag': newNormalizedTag,
          'species': input.species.value,
          'customSpecies': optStr(trimmedCustomSpecies),
          'sex': input.sex.value,
          'breed': trimmedBreed,
          'herdStall': optStr(trimmedStall),
          'dateOfBirth': optStr(input.dateOfBirth),
          'origin': input.origin.value,
          'purchaseDate': input.origin == AnimalOrigin.purchased
              ? optStr(input.purchaseDate)
              : FieldValue.delete(),
          'purchasePriceMinor': input.origin == AnimalOrigin.purchased
              ? optInt(input.purchasePriceMinor)
              : FieldValue.delete(),
          'paidAmountMinor': input.origin == AnimalOrigin.purchased
              ? optInt(input.paidAmountMinor)
              : FieldValue.delete(),
          'outstandingAmountMinor': input.origin == AnimalOrigin.purchased
              ? optInt(input.outstandingAmountMinor)
              : FieldValue.delete(),
          'healthStatus': input.healthStatus.value,
          'reproductiveStatus': input.sex == AnimalSex.female
              ? (input.reproductiveStatus?.value ?? FieldValue.delete())
              : FieldValue.delete(),
          'lactationNumber': input.sex == AnimalSex.female
              ? optInt(input.lactationNumber)
              : FieldValue.delete(),
          'milkTeeth': optStr(trimmedMilkTeeth),
          'sireInfo': optStr(trimmedSire),
          'damInfo': optStr(trimmedDam),
          'notes': optStr(trimmedNotes),
          'updatedBy': uid,
          'updatedAt': now,
        };

        transaction.update(animalRef, updates);

        if (tagChanged) {
          transaction.delete(oldTagRef);
          transaction.set(newTagRef, <String, Object?>{
            'animalId': existing.id,
            'tag': trimmedTag,
            'normalizedTag': newNormalizedTag,
            'createdBy': uid,
            'createdAt': now,
          });
        }

        for (final draft in historyDrafts) {
          final histRef = animalRef.collection('history').doc();
          transaction.set(histRef, <String, Object?>{
            'eventType': draft.eventType.value,
            'description': draft.description,
            'oldValues': draft.oldValues,
            'newValues': draft.newValues,
            'actorUid': uid,
            'occurredAt': now,
          });
        }
      });

      return Animal(
        id: existing.id,
        farmId: farmId,
        tag: trimmedTag,
        normalizedTag: newNormalizedTag,
        name: existing.name,
        species: input.species,
        customSpecies:
            (trimmedCustomSpecies != null && trimmedCustomSpecies.isNotEmpty)
            ? trimmedCustomSpecies
            : null,
        sex: input.sex,
        breed: trimmedBreed,
        herdStall: (trimmedStall != null && trimmedStall.isNotEmpty)
            ? trimmedStall
            : null,
        dateOfBirth: input.dateOfBirth,
        origin: input.origin,
        purchaseDate: input.origin == AnimalOrigin.purchased
            ? input.purchaseDate
            : null,
        purchasePriceMinor: input.origin == AnimalOrigin.purchased
            ? input.purchasePriceMinor
            : null,
        paidAmountMinor: input.origin == AnimalOrigin.purchased
            ? input.paidAmountMinor
            : null,
        outstandingAmountMinor: input.outstandingAmountMinor,
        healthStatus: input.healthStatus,
        reproductiveStatus: input.sex == AnimalSex.female
            ? input.reproductiveStatus
            : null,
        lactationNumber: input.sex == AnimalSex.female
            ? input.lactationNumber
            : null,
        milkTeeth: (trimmedMilkTeeth != null && trimmedMilkTeeth.isNotEmpty)
            ? trimmedMilkTeeth
            : null,
        sireInfo: (trimmedSire != null && trimmedSire.isNotEmpty)
            ? trimmedSire
            : null,
        damInfo: (trimmedDam != null && trimmedDam.isNotEmpty)
            ? trimmedDam
            : null,
        notes: (trimmedNotes != null && trimmedNotes.isNotEmpty)
            ? trimmedNotes
            : null,
        localPhotoPath: input.localPhotoPath ?? existing.localPhotoPath,
        lifecycleStatus: existing.lifecycleStatus,
        createdAt: existing.createdAt,
        updatedAt: DateTime.now(),
      );
    } on AppFailure {
      rethrow;
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  @override
  Future<Animal> updateLifecycleStatus({
    required String farmId,
    required String uid,
    required Animal existing,
    required AnimalLifecycleStatus newStatus,
    String? reason,
  }) async {
    if (existing.lifecycleStatus == newStatus) return existing;

    final farmRef = _firestore.collection('farms').doc(farmId);
    final animalRef = farmRef.collection('animals').doc(existing.id);
    final historyRef = animalRef.collection('history').doc();
    final trimmedReason = reason?.trim();

    try {
      await _firestore.runTransaction((transaction) async {
        final snap = await transaction.get(animalRef);
        if (!snap.exists) {
          throw const AppFailure(
            FailureKind.unknown,
            'This animal record no longer exists.',
          );
        }

        final now = FieldValue.serverTimestamp();
        transaction.update(animalRef, <String, Object?>{
          'lifecycleStatus': newStatus.value,
          'updatedBy': uid,
          'updatedAt': now,
        });

        final reasonSuffix = (trimmedReason != null && trimmedReason.isNotEmpty)
            ? ' — $trimmedReason'
            : '';
        transaction.set(historyRef, <String, Object?>{
          'eventType': AnimalHistoryEventType.lifecycleChanged.value,
          'description':
              'Status changed from ${existing.lifecycleStatus.label} to ${newStatus.label}$reasonSuffix',
          'oldValues': {'lifecycleStatus': existing.lifecycleStatus.label},
          'newValues': {
            'lifecycleStatus': newStatus.label,
            if (trimmedReason != null && trimmedReason.isNotEmpty)
              'reason': trimmedReason,
          },
          'actorUid': uid,
          'occurredAt': now,
        });
      });

      return Animal(
        id: existing.id,
        farmId: farmId,
        tag: existing.tag,
        normalizedTag: existing.normalizedTag,
        name: existing.name,
        species: existing.species,
        customSpecies: existing.customSpecies,
        sex: existing.sex,
        breed: existing.breed,
        herdStall: existing.herdStall,
        dateOfBirth: existing.dateOfBirth,
        origin: existing.origin,
        purchaseDate: existing.purchaseDate,
        purchasePriceMinor: existing.purchasePriceMinor,
        paidAmountMinor: existing.paidAmountMinor,
        outstandingAmountMinor: existing.outstandingAmountMinor,
        healthStatus: existing.healthStatus,
        reproductiveStatus: existing.reproductiveStatus,
        lactationNumber: existing.lactationNumber,
        milkTeeth: existing.milkTeeth,
        sireInfo: existing.sireInfo,
        damInfo: existing.damInfo,
        notes: existing.notes,
        localPhotoPath: existing.localPhotoPath,
        lifecycleStatus: newStatus,
        createdAt: existing.createdAt,
        updatedAt: DateTime.now(),
      );
    } on AppFailure {
      rethrow;
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  @override
  Future<List<AnimalHistoryEvent>> fetchAnimalHistory({
    required String farmId,
    required String animalId,
  }) async {
    try {
      final snap = await _firestore
          .collection('farms')
          .doc(farmId)
          .collection('animals')
          .doc(animalId)
          .collection('history')
          .orderBy('occurredAt', descending: true)
          .limit(100)
          .get(const GetOptions(source: Source.serverAndCache));

      return snap.docs
          .map(
            (doc) => AnimalHistoryEvent.fromMap(
              doc.id,
              farmId,
              animalId,
              doc.data(),
            ),
          )
          .toList(growable: false);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }
}
