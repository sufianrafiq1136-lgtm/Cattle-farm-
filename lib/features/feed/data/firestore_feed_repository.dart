import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/errors/app_failure.dart';
import '../../herd/domain/animal.dart';
import '../domain/feed_models.dart';
import '../domain/feed_repository.dart';

class FirestoreFeedRepository implements FeedRepository {
  FirestoreFeedRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  final FirebaseFirestore _firestore;

  @override
  Future<List<FeedItem>> fetchFeedItems(String farmId) async {
    try {
      final snap = await _firestore
          .collection('farms')
          .doc(farmId)
          .collection('feedItems')
          .orderBy('name')
          .limit(200)
          .get(const GetOptions(source: Source.serverAndCache));

      return snap.docs
          .map((d) => FeedItem.fromMap(d.id, farmId, d.data()))
          .toList(growable: false);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  @override
  Future<List<FeedTransaction>> fetchFeedTransactions(String farmId) async {
    try {
      final snap = await _firestore
          .collection('farms')
          .doc(farmId)
          .collection('feedTransactions')
          .orderBy('localDate', descending: true)
          .limit(300)
          .get(const GetOptions(source: Source.serverAndCache));

      final txs = snap.docs
          .map((d) => FeedTransaction.fromMap(d.id, farmId, d.data()))
          .toList();
      txs.sort((a, b) {
        final dateCmp = b.localDate.compareTo(a.localDate);
        if (dateCmp != 0) return dateCmp;
        final ta = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final tb = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return tb.compareTo(ta);
      });
      return txs;
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  @override
  Future<FeedItem> createFeedItem({
    required String farmId,
    required String uid,
    required FeedItemInput input,
  }) async {
    final err = input.validate();
    if (err != null) throw AppFailure(FailureKind.validation, err);

    final trimmedName = input.name.trim();
    final normName = input.normalizedName;
    final trimmedCustom = input.category == FeedCategory.custom
        ? input.customCategory?.trim()
        : null;
    final trimmedSupplier = input.supplier?.trim();
    final trimmedNotes = input.notes?.trim();

    final farmRef = _firestore.collection('farms').doc(farmId);
    final nameRef = farmRef.collection('feedItemNames').doc(normName);
    final itemRef = farmRef.collection('feedItems').doc();
    final openingTxRef = input.initialStockMilli > 0
        ? farmRef.collection('feedTransactions').doc()
        : null;

    try {
      await _firestore.runTransaction((tx) async {
        final existingName = await tx.get(nameRef);
        if (existingName.exists) {
          throw AppFailure(
            FailureKind.validation,
            'An active feed item named "$trimmedName" already exists.',
          );
        }

        final now = FieldValue.serverTimestamp();
        tx.set(itemRef, <String, Object?>{
          'name': trimmedName,
          'normalizedName': normName,
          'category': input.category.value,
          if (trimmedCustom != null && trimmedCustom.isNotEmpty)
            'customCategory': trimmedCustom,
          'feedType': input.feedType.trim(),
          'unit': input.unit.value,
          'currentStockMilli': input.initialStockMilli,
          'minStockThresholdMilli': input.minStockThresholdMilli,
          'unitPurchaseCostMinor': input.unitPurchaseCostMinor,
          if (trimmedSupplier != null && trimmedSupplier.isNotEmpty)
            'supplier': trimmedSupplier,
          if (trimmedNotes != null && trimmedNotes.isNotEmpty)
            'notes': trimmedNotes,
          'status': FeedItemStatus.active.value,
          if (openingTxRef != null) 'lastTransactionId': openingTxRef.id,
          'schemaVersion': 1,
          'createdBy': uid,
          'createdAt': now,
          'updatedBy': uid,
          'updatedAt': now,
        });

        tx.set(nameRef, <String, Object?>{
          'feedItemId': itemRef.id,
          'name': trimmedName,
          'normalizedName': normName,
          'createdBy': uid,
          'createdAt': now,
        });

        if (openingTxRef != null) {
          tx.set(openingTxRef, <String, Object?>{
            'type': FeedTransactionType.adjustment.value,
            'feedItemId': itemRef.id,
            'feedItemName': trimmedName,
            'feedCategory': input.category.value,
            'unit': input.unit.value,
            'localDate': formatIsoDate(DateTime.now()),
            'quantityDeltaMilli': input.initialStockMilli,
            'quantityAbsMilli': input.initialStockMilli,
            'stockBeforeMilli': 0,
            'stockAfterMilli': input.initialStockMilli,
            'adjustmentType': FeedAdjustmentType.openingStock.value,
            'reason': 'Initial opening stock on item creation',
            'schemaVersion': 1,
            'createdBy': uid,
            'createdAt': now,
          });
        }
      });

      final nowLocal = DateTime.now();
      return FeedItem(
        id: itemRef.id,
        farmId: farmId,
        name: trimmedName,
        normalizedName: normName,
        category: input.category,
        customCategory: (trimmedCustom != null && trimmedCustom.isNotEmpty)
            ? trimmedCustom
            : null,
        feedType: input.feedType.trim(),
        unit: input.unit,
        currentStockMilli: input.initialStockMilli,
        minStockThresholdMilli: input.minStockThresholdMilli,
        unitPurchaseCostMinor: input.unitPurchaseCostMinor,
        supplier: (trimmedSupplier != null && trimmedSupplier.isNotEmpty)
            ? trimmedSupplier
            : null,
        notes: (trimmedNotes != null && trimmedNotes.isNotEmpty)
            ? trimmedNotes
            : null,
        lastTransactionId: openingTxRef?.id,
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
  Future<FeedItem> updateFeedItem({
    required String farmId,
    required String uid,
    required FeedItem existing,
    required FeedItemInput input,
  }) async {
    final err = input.validate();
    if (err != null) throw AppFailure(FailureKind.validation, err);

    final trimmedName = input.name.trim();
    final newNorm = input.normalizedName;
    final renamed = newNorm != existing.normalizedName;
    final trimmedCustom = input.category == FeedCategory.custom
        ? input.customCategory?.trim()
        : null;
    final trimmedSupplier = input.supplier?.trim();
    final trimmedNotes = input.notes?.trim();

    final farmRef = _firestore.collection('farms').doc(farmId);
    final itemRef = farmRef.collection('feedItems').doc(existing.id);

    try {
      await _firestore.runTransaction((tx) async {
        final snap = await tx.get(itemRef);
        if (!snap.exists || snap.data() == null) {
          throw const AppFailure(
            FailureKind.validation,
            'Feed item not found.',
          );
        }

        if (renamed) {
          final newNameRef = farmRef.collection('feedItemNames').doc(newNorm);
          final existingNew = await tx.get(newNameRef);
          if (existingNew.exists) {
            throw AppFailure(
              FailureKind.validation,
              'An active feed item named "$trimmedName" already exists.',
            );
          }
          final oldNameRef = farmRef
              .collection('feedItemNames')
              .doc(existing.normalizedName);
          tx.delete(oldNameRef);
          tx.set(newNameRef, <String, Object?>{
            'feedItemId': existing.id,
            'name': trimmedName,
            'normalizedName': newNorm,
            'createdBy': uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }

        tx.update(itemRef, <String, Object?>{
          'name': trimmedName,
          'normalizedName': newNorm,
          'category': input.category.value,
          'customCategory': (trimmedCustom != null && trimmedCustom.isNotEmpty)
              ? trimmedCustom
              : FieldValue.delete(),
          'feedType': input.feedType.trim(),
          'unit': input.unit.value,
          'minStockThresholdMilli': input.minStockThresholdMilli,
          'unitPurchaseCostMinor': input.unitPurchaseCostMinor,
          'supplier': (trimmedSupplier != null && trimmedSupplier.isNotEmpty)
              ? trimmedSupplier
              : FieldValue.delete(),
          'notes': (trimmedNotes != null && trimmedNotes.isNotEmpty)
              ? trimmedNotes
              : FieldValue.delete(),
          'updatedBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      return FeedItem(
        id: existing.id,
        farmId: farmId,
        name: trimmedName,
        normalizedName: newNorm,
        category: input.category,
        customCategory: (trimmedCustom != null && trimmedCustom.isNotEmpty)
            ? trimmedCustom
            : null,
        feedType: input.feedType.trim(),
        unit: input.unit,
        currentStockMilli: existing.currentStockMilli,
        minStockThresholdMilli: input.minStockThresholdMilli,
        unitPurchaseCostMinor: input.unitPurchaseCostMinor,
        supplier: (trimmedSupplier != null && trimmedSupplier.isNotEmpty)
            ? trimmedSupplier
            : null,
        notes: (trimmedNotes != null && trimmedNotes.isNotEmpty)
            ? trimmedNotes
            : null,
        status: existing.status,
        lastTransactionId: existing.lastTransactionId,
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
  Future<FeedItem> archiveFeedItem({
    required String farmId,
    required String uid,
    required FeedItem existing,
  }) async {
    final farmRef = _firestore.collection('farms').doc(farmId);
    final itemRef = farmRef.collection('feedItems').doc(existing.id);
    final nameRef = farmRef
        .collection('feedItemNames')
        .doc(existing.normalizedName);

    try {
      await _firestore.runTransaction((tx) async {
        final snap = await tx.get(itemRef);
        if (!snap.exists) {
          throw const AppFailure(
            FailureKind.validation,
            'Feed item not found.',
          );
        }
        tx.update(itemRef, <String, Object?>{
          'status': FeedItemStatus.archived.value,
          'updatedBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        tx.delete(nameRef);
      });

      return FeedItem(
        id: existing.id,
        farmId: farmId,
        name: existing.name,
        normalizedName: existing.normalizedName,
        category: existing.category,
        customCategory: existing.customCategory,
        feedType: existing.feedType,
        unit: existing.unit,
        currentStockMilli: existing.currentStockMilli,
        minStockThresholdMilli: existing.minStockThresholdMilli,
        unitPurchaseCostMinor: existing.unitPurchaseCostMinor,
        supplier: existing.supplier,
        notes: existing.notes,
        status: FeedItemStatus.archived,
        lastTransactionId: existing.lastTransactionId,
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
  Future<FeedTransaction> recordPurchase({
    required String farmId,
    required String uid,
    required FeedPurchaseInput input,
  }) async {
    final err = input.validate();
    if (err != null) throw AppFailure(FailureKind.validation, err);

    final farmRef = _firestore.collection('farms').doc(farmId);
    final itemRef = farmRef.collection('feedItems').doc(input.feedItemId);
    final txRef = farmRef.collection('feedTransactions').doc();
    final trimmedSupplier = input.supplier?.trim();
    final trimmedNotes = input.notes?.trim();

    late FeedItem item;
    late int stockBefore;
    late int stockAfter;

    try {
      await _firestore.runTransaction((tx) async {
        final itemSnap = await tx.get(itemRef);
        if (!itemSnap.exists || itemSnap.data() == null) {
          throw const AppFailure(
            FailureKind.validation,
            'Feed item not found.',
          );
        }
        item = FeedItem.fromMap(itemSnap.id, farmId, itemSnap.data()!);
        if (!item.isActive) {
          throw const AppFailure(
            FailureKind.validation,
            'Cannot purchase stock for an archived feed item.',
          );
        }
        stockBefore = item.currentStockMilli;
        stockAfter = stockBefore + input.quantityMilli;
        if (stockAfter > kMaxFeedQuantityMilli) {
          throw const AppFailure(
            FailureKind.validation,
            'Resulting stock exceeds realistic storage limits.',
          );
        }

        final now = FieldValue.serverTimestamp();
        tx.update(itemRef, <String, Object?>{
          'currentStockMilli': stockAfter,
          'unitPurchaseCostMinor': input.unitPriceMinor,
          if (trimmedSupplier != null && trimmedSupplier.isNotEmpty)
            'supplier': trimmedSupplier,
          'lastTransactionId': txRef.id,
          'updatedBy': uid,
          'updatedAt': now,
        });

        tx.set(txRef, <String, Object?>{
          'type': FeedTransactionType.purchase.value,
          'feedItemId': item.id,
          'feedItemName': item.name,
          'feedCategory': item.category.value,
          'unit': item.unit.value,
          'localDate': input.localDate,
          'quantityDeltaMilli': input.quantityMilli,
          'quantityAbsMilli': input.quantityMilli,
          'stockBeforeMilli': stockBefore,
          'stockAfterMilli': stockAfter,
          'unitPriceMinor': input.unitPriceMinor,
          'totalPriceMinor': input.totalPriceMinor,
          'paidAmountMinor': input.paidAmountMinor,
          'outstandingAmountMinor': input.outstandingAmountMinor,
          'paymentMethod': input.paymentMethod.value,
          'financeCategory': 'feed_purchase',
          if (trimmedSupplier != null && trimmedSupplier.isNotEmpty)
            'supplier': trimmedSupplier,
          if (trimmedNotes != null && trimmedNotes.isNotEmpty)
            'notes': trimmedNotes,
          'schemaVersion': 1,
          'createdBy': uid,
          'createdAt': now,
        });
      });

      return FeedTransaction(
        id: txRef.id,
        farmId: farmId,
        type: FeedTransactionType.purchase,
        feedItemId: item.id,
        feedItemName: item.name,
        feedCategory: item.category,
        unit: item.unit,
        localDate: input.localDate,
        quantityDeltaMilli: input.quantityMilli,
        quantityAbsMilli: input.quantityMilli,
        stockBeforeMilli: stockBefore,
        stockAfterMilli: stockAfter,
        unitPriceMinor: input.unitPriceMinor,
        totalPriceMinor: input.totalPriceMinor,
        paidAmountMinor: input.paidAmountMinor,
        outstandingAmountMinor: input.outstandingAmountMinor,
        paymentMethod: input.paymentMethod,
        supplier: (trimmedSupplier != null && trimmedSupplier.isNotEmpty)
            ? trimmedSupplier
            : null,
        notes: (trimmedNotes != null && trimmedNotes.isNotEmpty)
            ? trimmedNotes
            : null,
        createdBy: uid,
        createdAt: DateTime.now(),
      );
    } on AppFailure {
      rethrow;
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  @override
  Future<FeedTransaction> recordConsumption({
    required String farmId,
    required String uid,
    required FeedConsumptionInput input,
  }) async {
    final err = input.validate();
    if (err != null) throw AppFailure(FailureKind.validation, err);

    final farmRef = _firestore.collection('farms').doc(farmId);
    final itemRef = farmRef.collection('feedItems').doc(input.feedItemId);
    final txRef = farmRef.collection('feedTransactions').doc();
    final trimmedGroup = input.targetGroup?.trim();
    final trimmedNotes = input.notes?.trim();

    late FeedItem item;
    late int stockBefore;
    late int stockAfter;

    try {
      await _firestore.runTransaction((tx) async {
        final itemSnap = await tx.get(itemRef);
        if (!itemSnap.exists || itemSnap.data() == null) {
          throw const AppFailure(
            FailureKind.validation,
            'Feed item not found.',
          );
        }
        item = FeedItem.fromMap(itemSnap.id, farmId, itemSnap.data()!);
        if (!item.isActive) {
          throw const AppFailure(
            FailureKind.validation,
            'Cannot record consumption for an archived feed item.',
          );
        }

        if (input.animalId != null && input.animalId!.trim().isNotEmpty) {
          final animalSnap = await tx.get(
            farmRef.collection('animals').doc(input.animalId!.trim()),
          );
          if (!animalSnap.exists) {
            throw const AppFailure(
              FailureKind.validation,
              'Selected animal does not exist in this farm.',
            );
          }
        }

        stockBefore = item.currentStockMilli;
        stockAfter = stockBefore - input.quantityMilli;
        if (stockAfter < 0) {
          throw AppFailure(
            FailureKind.validation,
            'Insufficient stock. Available: ${formatFeedQuantity(stockBefore, item.unit)}.',
          );
        }

        final now = FieldValue.serverTimestamp();
        tx.update(itemRef, <String, Object?>{
          'currentStockMilli': stockAfter,
          'lastTransactionId': txRef.id,
          'updatedBy': uid,
          'updatedAt': now,
        });

        tx.set(txRef, <String, Object?>{
          'type': FeedTransactionType.consumption.value,
          'feedItemId': item.id,
          'feedItemName': item.name,
          'feedCategory': item.category.value,
          'unit': item.unit.value,
          'localDate': input.localDate,
          'quantityDeltaMilli': -input.quantityMilli,
          'quantityAbsMilli': input.quantityMilli,
          'stockBeforeMilli': stockBefore,
          'stockAfterMilli': stockAfter,
          'feedingSession': input.feedingSession.value,
          if (input.animalId != null && input.animalId!.trim().isNotEmpty)
            'animalId': input.animalId!.trim(),
          if (input.animalTag != null && input.animalTag!.trim().isNotEmpty)
            'animalTag': input.animalTag!.trim(),
          if (trimmedGroup != null && trimmedGroup.isNotEmpty)
            'targetGroup': trimmedGroup,
          if (trimmedNotes != null && trimmedNotes.isNotEmpty)
            'notes': trimmedNotes,
          'schemaVersion': 1,
          'createdBy': uid,
          'createdAt': now,
        });
      });

      return FeedTransaction(
        id: txRef.id,
        farmId: farmId,
        type: FeedTransactionType.consumption,
        feedItemId: item.id,
        feedItemName: item.name,
        feedCategory: item.category,
        unit: item.unit,
        localDate: input.localDate,
        quantityDeltaMilli: -input.quantityMilli,
        quantityAbsMilli: input.quantityMilli,
        stockBeforeMilli: stockBefore,
        stockAfterMilli: stockAfter,
        feedingSession: input.feedingSession,
        animalId: input.animalId,
        animalTag: input.animalTag,
        targetGroup: (trimmedGroup != null && trimmedGroup.isNotEmpty)
            ? trimmedGroup
            : null,
        notes: (trimmedNotes != null && trimmedNotes.isNotEmpty)
            ? trimmedNotes
            : null,
        createdBy: uid,
        createdAt: DateTime.now(),
      );
    } on AppFailure {
      rethrow;
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  @override
  Future<FeedTransaction> recordAdjustment({
    required String farmId,
    required String uid,
    required FeedAdjustmentInput input,
  }) async {
    final err = input.validate();
    if (err != null) throw AppFailure(FailureKind.validation, err);

    final farmRef = _firestore.collection('farms').doc(farmId);
    final itemRef = farmRef.collection('feedItems').doc(input.feedItemId);
    final txRef = farmRef.collection('feedTransactions').doc();
    final trimmedReason = input.reason.trim();
    final trimmedNotes = input.notes?.trim();

    late FeedItem item;
    late int stockBefore;
    late int stockAfter;

    try {
      await _firestore.runTransaction((tx) async {
        final itemSnap = await tx.get(itemRef);
        if (!itemSnap.exists || itemSnap.data() == null) {
          throw const AppFailure(
            FailureKind.validation,
            'Feed item not found.',
          );
        }
        item = FeedItem.fromMap(itemSnap.id, farmId, itemSnap.data()!);
        if (!item.isActive) {
          throw const AppFailure(
            FailureKind.validation,
            'Cannot adjust stock for an archived feed item.',
          );
        }
        stockBefore = item.currentStockMilli;
        stockAfter = stockBefore + input.quantityDeltaMilli;
        if (stockAfter < 0) {
          throw AppFailure(
            FailureKind.validation,
            'Adjustment would result in negative stock. Available: ${formatFeedQuantity(stockBefore, item.unit)}.',
          );
        }
        if (stockAfter > kMaxFeedQuantityMilli) {
          throw const AppFailure(
            FailureKind.validation,
            'Resulting stock exceeds realistic storage limits.',
          );
        }

        final now = FieldValue.serverTimestamp();
        tx.update(itemRef, <String, Object?>{
          'currentStockMilli': stockAfter,
          'lastTransactionId': txRef.id,
          'updatedBy': uid,
          'updatedAt': now,
        });

        tx.set(txRef, <String, Object?>{
          'type': FeedTransactionType.adjustment.value,
          'feedItemId': item.id,
          'feedItemName': item.name,
          'feedCategory': item.category.value,
          'unit': item.unit.value,
          'localDate': input.localDate,
          'quantityDeltaMilli': input.quantityDeltaMilli,
          'quantityAbsMilli': input.quantityDeltaMilli.abs(),
          'stockBeforeMilli': stockBefore,
          'stockAfterMilli': stockAfter,
          'adjustmentType': input.adjustmentType.value,
          'reason': trimmedReason,
          if (trimmedNotes != null && trimmedNotes.isNotEmpty)
            'notes': trimmedNotes,
          'schemaVersion': 1,
          'createdBy': uid,
          'createdAt': now,
        });
      });

      return FeedTransaction(
        id: txRef.id,
        farmId: farmId,
        type: FeedTransactionType.adjustment,
        feedItemId: item.id,
        feedItemName: item.name,
        feedCategory: item.category,
        unit: item.unit,
        localDate: input.localDate,
        quantityDeltaMilli: input.quantityDeltaMilli,
        quantityAbsMilli: input.quantityDeltaMilli.abs(),
        stockBeforeMilli: stockBefore,
        stockAfterMilli: stockAfter,
        adjustmentType: input.adjustmentType,
        reason: trimmedReason,
        notes: (trimmedNotes != null && trimmedNotes.isNotEmpty)
            ? trimmedNotes
            : null,
        createdBy: uid,
        createdAt: DateTime.now(),
      );
    } on AppFailure {
      rethrow;
    } catch (error) {
      throw AppFailure.from(error);
    }
  }
}
