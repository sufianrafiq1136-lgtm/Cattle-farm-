import 'package:cloud_firestore/cloud_firestore.dart';
import '../../herd/domain/animal.dart';

const int kMaxFeedQuantityMilli = 1000000000; // 1,000,000 units sanity cap

enum FeedCategory {
  greenFodder('green_fodder', 'Green fodder', 'Fodder'),
  dryFodder('dry_fodder', 'Dry fodder', 'Fodder'),
  silage('silage', 'Silage', 'Fodder'),
  concentrate('concentrate', 'Concentrate', 'Concentrate'),
  wanda('wanda', 'Wanda', 'Concentrate'),
  mineralMixture('mineral_mixture', 'Mineral mixture', 'Supplement'),
  custom('custom', 'Custom feed', 'Custom');

  const FeedCategory(this.value, this.label, this.defaultType);
  final String value;
  final String label;
  final String defaultType;

  static FeedCategory fromValue(String? raw) => FeedCategory.values.firstWhere(
    (e) => e.value == raw,
    orElse: () => FeedCategory.custom,
  );
}

enum FeedUnit {
  kg('kg', 'kg'),
  grams('g', 'g'),
  litres('litres', 'L'),
  bags('bags', 'bags'),
  bales('bales', 'bales'),
  tons('tons', 'tons');

  const FeedUnit(this.value, this.shortLabel);
  final String value;
  final String shortLabel;

  static FeedUnit fromValue(String? raw) =>
      FeedUnit.values.firstWhere((e) => e.value == raw, orElse: () => kg);
}

enum FeedItemStatus {
  active('active'),
  archived('archived');

  const FeedItemStatus(this.value);
  final String value;

  static FeedItemStatus fromValue(String? raw) =>
      raw == 'archived' ? archived : active;
}

enum FeedStockLevel { inStock, lowStock, outOfStock }

enum FeedTransactionType {
  purchase('purchase', 'Purchase'),
  consumption('consumption', 'Consumption'),
  adjustment('adjustment', 'Adjustment');

  const FeedTransactionType(this.value, this.label);
  final String value;
  final String label;

  static FeedTransactionType fromValue(String? raw) => FeedTransactionType
      .values
      .firstWhere((e) => e.value == raw, orElse: () => adjustment);
}

enum FeedPaymentMethod {
  cash('cash', 'Cash'),
  bankTransfer('bank_transfer', 'Bank transfer'),
  mobileWallet('mobile_wallet', 'Mobile wallet'),
  credit('credit', 'Credit'),
  other('other', 'Other');

  const FeedPaymentMethod(this.value, this.label);
  final String value;
  final String label;

  static FeedPaymentMethod fromValue(String? raw) => FeedPaymentMethod.values
      .firstWhere((e) => e.value == raw, orElse: () => FeedPaymentMethod.cash);
}

enum FeedingSession {
  morning('morning', 'Morning'),
  afternoon('afternoon', 'Afternoon'),
  evening('evening', 'Evening'),
  other('other', 'Other');

  const FeedingSession(this.value, this.label);
  final String value;
  final String label;

  static FeedingSession fromValue(String? raw) => FeedingSession.values
      .firstWhere((e) => e.value == raw, orElse: () => FeedingSession.morning);
}

enum FeedAdjustmentType {
  openingStock('opening_stock', 'Opening stock', true),
  correction('correction', 'Correction', null),
  wastage('wastage', 'Wastage', false),
  spoilage('spoilage', 'Spoilage', false),
  other('other', 'Other', null);

  const FeedAdjustmentType(this.value, this.label, this.forcesIncrease);
  final String value;
  final String label;

  /// `true` = always increases stock, `false` = always decreases stock,
  /// `null` = user chooses increase or decrease.
  final bool? forcesIncrease;

  static FeedAdjustmentType fromValue(String? raw) => FeedAdjustmentType.values
      .firstWhere((e) => e.value == raw, orElse: () => other);
}

String normalizeFeedName(String raw) =>
    raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '-');

/// Decimal-safe parser from user quantity string to integer milli-units (x1000).
int? parseFeedQuantityMilli(String raw, {bool allowZero = false}) {
  final cleaned = raw.trim().replaceAll(',', '');
  if (cleaned.isEmpty) return null;
  final parsed = double.tryParse(cleaned);
  if (parsed == null || parsed.isNaN || parsed.isInfinite) return null;
  if (allowZero ? parsed < 0 : parsed <= 0) return null;
  final milli = (parsed * 1000).round();
  if (allowZero ? milli < 0 : milli <= 0) return null;
  if (milli > kMaxFeedQuantityMilli) return null;
  return milli;
}

/// Decimal-safe parser from major currency string (e.g. "200.50") to minor units (x100).
int? parseCurrencyMinor(String raw, {bool allowZero = true}) {
  final cleaned = raw.trim().replaceAll(',', '');
  if (cleaned.isEmpty) return null;
  final parsed = double.tryParse(cleaned);
  if (parsed == null || parsed.isNaN || parsed.isInfinite) return null;
  if (allowZero ? parsed < 0 : parsed <= 0) return null;
  return (parsed * 100).round();
}

String formatFeedQuantityValue(int milli) {
  final absVal = milli.abs();
  final sign = milli < 0 ? '-' : '';
  final val = absVal / 1000.0;
  if (absVal % 1000 == 0) return '$sign${val.toInt()}';
  if (absVal % 100 == 0) return '$sign${val.toStringAsFixed(1)}';
  return '$sign${val.toStringAsFixed(2)}';
}

String formatFeedQuantity(int milli, FeedUnit unit) =>
    '${formatFeedQuantityValue(milli)} ${unit.shortLabel}';

String formatFeedMoney(String currency, int minorUnits) {
  final major = (minorUnits / 100).round();
  final digits = major.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    buffer.write(digits[i]);
    if (remaining > 1 && remaining % 3 == 1) buffer.write(',');
  }
  final sign = major < 0 ? '-' : '';
  return '$currency $sign$buffer';
}

class FeedItem {
  const FeedItem({
    required this.id,
    required this.farmId,
    required this.name,
    required this.normalizedName,
    required this.category,
    this.customCategory,
    required this.feedType,
    required this.unit,
    required this.currentStockMilli,
    required this.minStockThresholdMilli,
    required this.unitPurchaseCostMinor,
    this.supplier,
    this.notes,
    this.status = FeedItemStatus.active,
    this.lastTransactionId,
    this.createdBy,
    this.createdAt,
    this.updatedBy,
    this.updatedAt,
  });

  final String id;
  final String farmId;
  final String name;
  final String normalizedName;
  final FeedCategory category;
  final String? customCategory;
  final String feedType;
  final FeedUnit unit;
  final int currentStockMilli;
  final int minStockThresholdMilli;
  final int unitPurchaseCostMinor;
  final String? supplier;
  final String? notes;
  final FeedItemStatus status;
  final String? lastTransactionId;
  final String? createdBy;
  final DateTime? createdAt;
  final String? updatedBy;
  final DateTime? updatedAt;

  bool get isActive => status == FeedItemStatus.active;

  String get categoryDisplayLabel =>
      category == FeedCategory.custom &&
          customCategory != null &&
          customCategory!.trim().isNotEmpty
      ? customCategory!.trim()
      : category.label;

  FeedStockLevel get stockLevel {
    if (currentStockMilli <= 0) return FeedStockLevel.outOfStock;
    if (minStockThresholdMilli > 0 &&
        currentStockMilli <= minStockThresholdMilli) {
      return FeedStockLevel.lowStock;
    }
    return FeedStockLevel.inStock;
  }

  bool get isLowOrOutOfStock =>
      isActive && stockLevel != FeedStockLevel.inStock;

  /// Estimated stock valuation in minor currency units: (currentStockMilli * unitCostMinor) / 1000.
  int get stockValueMinor =>
      ((currentStockMilli * unitPurchaseCostMinor) / 1000).round();

  factory FeedItem.fromMap(
    String id,
    String farmId,
    Map<String, dynamic> data,
  ) {
    DateTime? parseTs(dynamic raw) => raw is Timestamp ? raw.toDate() : null;
    int asInt(dynamic v) => v is int ? v : (v is num ? v.toInt() : 0);

    final name = (data['name'] as String? ?? '').trim();
    final norm = (data['normalizedName'] as String? ?? '').trim();
    final cat = FeedCategory.fromValue(data['category'] as String?);

    return FeedItem(
      id: id,
      farmId: farmId,
      name: name,
      normalizedName: norm.isNotEmpty ? norm : normalizeFeedName(name),
      category: cat,
      customCategory: data['customCategory'] as String?,
      feedType: (data['feedType'] as String? ?? cat.defaultType).trim(),
      unit: FeedUnit.fromValue(data['unit'] as String?),
      currentStockMilli: asInt(data['currentStockMilli']),
      minStockThresholdMilli: asInt(data['minStockThresholdMilli']),
      unitPurchaseCostMinor: asInt(data['unitPurchaseCostMinor']),
      supplier: data['supplier'] as String?,
      notes: data['notes'] as String?,
      status: FeedItemStatus.fromValue(data['status'] as String?),
      lastTransactionId: data['lastTransactionId'] as String?,
      createdBy: data['createdBy'] as String?,
      createdAt: parseTs(data['createdAt']),
      updatedBy: data['updatedBy'] as String?,
      updatedAt: parseTs(data['updatedAt']),
    );
  }
}

class FeedItemInput {
  const FeedItemInput({
    required this.name,
    required this.category,
    this.customCategory,
    required this.feedType,
    required this.unit,
    required this.initialStockMilli,
    required this.minStockThresholdMilli,
    required this.unitPurchaseCostMinor,
    this.supplier,
    this.notes,
  });

  final String name;
  final FeedCategory category;
  final String? customCategory;
  final String feedType;
  final FeedUnit unit;
  final int initialStockMilli;
  final int minStockThresholdMilli;
  final int unitPurchaseCostMinor;
  final String? supplier;
  final String? notes;

  String get normalizedName => normalizeFeedName(name);

  String? validate() {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty || trimmedName.length > 80) {
      return 'Enter a feed name (1–80 characters).';
    }
    if (category == FeedCategory.custom &&
        (customCategory == null || customCategory!.trim().isEmpty)) {
      return 'Specify a custom feed category.';
    }
    if (feedType.trim().isEmpty || feedType.trim().length > 60) {
      return 'Enter a valid feed type.';
    }
    if (initialStockMilli < 0 || initialStockMilli > kMaxFeedQuantityMilli) {
      return 'Stock quantity cannot be negative.';
    }
    if (minStockThresholdMilli < 0 ||
        minStockThresholdMilli > kMaxFeedQuantityMilli) {
      return 'Minimum threshold cannot be negative.';
    }
    if (unitPurchaseCostMinor < 0) {
      return 'Unit purchase cost cannot be negative.';
    }
    if (supplier != null && supplier!.trim().length > 100) {
      return 'Supplier name cannot exceed 100 characters.';
    }
    if (notes != null && notes!.trim().length > 300) {
      return 'Notes cannot exceed 300 characters.';
    }
    return null;
  }
}

class FeedPurchaseInput {
  const FeedPurchaseInput({
    required this.feedItemId,
    required this.localDate,
    required this.quantityMilli,
    required this.unitPriceMinor,
    required this.totalPriceMinor,
    required this.paidAmountMinor,
    required this.paymentMethod,
    this.supplier,
    this.notes,
  });

  final String feedItemId;
  final String localDate;
  final int quantityMilli;
  final int unitPriceMinor;
  final int totalPriceMinor;
  final int paidAmountMinor;
  final FeedPaymentMethod paymentMethod;
  final String? supplier;
  final String? notes;

  int get outstandingAmountMinor => totalPriceMinor - paidAmountMinor;

  String? validate({DateTime? now}) {
    if (feedItemId.trim().isEmpty) return 'Select a feed item.';
    final parsed = parseIsoDate(localDate);
    if (parsed == null) return 'Enter a valid purchase date.';
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    if (parsed.isAfter(today)) return 'Purchase date cannot be in the future.';
    if (quantityMilli <= 0 || quantityMilli > kMaxFeedQuantityMilli) {
      return 'Enter a valid purchase quantity greater than zero.';
    }
    if (unitPriceMinor < 0 || totalPriceMinor < 0) {
      return 'Purchase price cannot be negative.';
    }
    if (paidAmountMinor < 0) {
      return 'Paid amount cannot be negative.';
    }
    if (paidAmountMinor > totalPriceMinor) {
      return 'Paid amount cannot exceed total price.';
    }
    if (supplier != null && supplier!.trim().length > 100) {
      return 'Supplier name cannot exceed 100 characters.';
    }
    if (notes != null && notes!.trim().length > 300) {
      return 'Notes cannot exceed 300 characters.';
    }
    return null;
  }
}

class FeedConsumptionInput {
  const FeedConsumptionInput({
    required this.feedItemId,
    required this.localDate,
    required this.quantityMilli,
    required this.feedingSession,
    this.animalId,
    this.animalTag,
    this.targetGroup,
    this.notes,
  });

  final String feedItemId;
  final String localDate;
  final int quantityMilli;
  final FeedingSession feedingSession;
  final String? animalId;
  final String? animalTag;
  final String? targetGroup;
  final String? notes;

  String? validate({DateTime? now}) {
    if (feedItemId.trim().isEmpty) return 'Select a feed item.';
    final parsed = parseIsoDate(localDate);
    if (parsed == null) return 'Enter a valid feeding date.';
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    if (parsed.isAfter(today)) return 'Feeding date cannot be in the future.';
    if (quantityMilli <= 0 || quantityMilli > kMaxFeedQuantityMilli) {
      return 'Enter a valid quantity consumed greater than zero.';
    }
    if (targetGroup != null && targetGroup!.trim().length > 80) {
      return 'Group name cannot exceed 80 characters.';
    }
    if (notes != null && notes!.trim().length > 300) {
      return 'Notes cannot exceed 300 characters.';
    }
    return null;
  }
}

class FeedAdjustmentInput {
  const FeedAdjustmentInput({
    required this.feedItemId,
    required this.localDate,
    required this.adjustmentType,
    required this.quantityDeltaMilli,
    required this.reason,
    this.notes,
  });

  final String feedItemId;
  final String localDate;
  final FeedAdjustmentType adjustmentType;
  final int quantityDeltaMilli;
  final String reason;
  final String? notes;

  String? validate({DateTime? now}) {
    if (feedItemId.trim().isEmpty) return 'Select a feed item.';
    final parsed = parseIsoDate(localDate);
    if (parsed == null) return 'Enter a valid adjustment date.';
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    if (parsed.isAfter(today)) {
      return 'Adjustment date cannot be in the future.';
    }
    if (quantityDeltaMilli == 0 ||
        quantityDeltaMilli.abs() > kMaxFeedQuantityMilli) {
      return 'Enter a non-zero adjustment quantity.';
    }
    if (adjustmentType.forcesIncrease == true && quantityDeltaMilli < 0) {
      return '${adjustmentType.label} must increase stock.';
    }
    if (adjustmentType.forcesIncrease == false && quantityDeltaMilli > 0) {
      return '${adjustmentType.label} must decrease stock.';
    }
    final trimmedReason = reason.trim();
    if (trimmedReason.length < 3 || trimmedReason.length > 200) {
      return 'Enter a clear adjustment reason (at least 3 characters).';
    }
    if (notes != null && notes!.trim().length > 300) {
      return 'Notes cannot exceed 300 characters.';
    }
    return null;
  }
}

class FeedTransaction {
  const FeedTransaction({
    required this.id,
    required this.farmId,
    required this.type,
    required this.feedItemId,
    required this.feedItemName,
    required this.feedCategory,
    required this.unit,
    required this.localDate,
    required this.quantityDeltaMilli,
    required this.quantityAbsMilli,
    required this.stockBeforeMilli,
    required this.stockAfterMilli,
    this.unitPriceMinor,
    this.totalPriceMinor,
    this.paidAmountMinor,
    this.outstandingAmountMinor,
    this.paymentMethod,
    this.supplier,
    this.feedingSession,
    this.animalId,
    this.animalTag,
    this.targetGroup,
    this.adjustmentType,
    this.reason,
    this.notes,
    this.createdBy,
    this.createdAt,
  });

  final String id;
  final String farmId;
  final FeedTransactionType type;
  final String feedItemId;
  final String feedItemName;
  final FeedCategory feedCategory;
  final FeedUnit unit;
  final String localDate;
  final int quantityDeltaMilli;
  final int quantityAbsMilli;
  final int stockBeforeMilli;
  final int stockAfterMilli;
  final int? unitPriceMinor;
  final int? totalPriceMinor;
  final int? paidAmountMinor;
  final int? outstandingAmountMinor;
  final FeedPaymentMethod? paymentMethod;
  final String? supplier;
  final FeedingSession? feedingSession;
  final String? animalId;
  final String? animalTag;
  final String? targetGroup;
  final FeedAdjustmentType? adjustmentType;
  final String? reason;
  final String? notes;
  final String? createdBy;
  final DateTime? createdAt;

  factory FeedTransaction.fromMap(
    String id,
    String farmId,
    Map<String, dynamic> data,
  ) {
    DateTime? parseTs(dynamic raw) => raw is Timestamp ? raw.toDate() : null;
    int? optInt(dynamic v) => v is int ? v : (v is num ? v.toInt() : null);
    int asInt(dynamic v) => optInt(v) ?? 0;

    return FeedTransaction(
      id: id,
      farmId: farmId,
      type: FeedTransactionType.fromValue(data['type'] as String?),
      feedItemId: (data['feedItemId'] as String? ?? '').trim(),
      feedItemName: (data['feedItemName'] as String? ?? '').trim(),
      feedCategory: FeedCategory.fromValue(data['feedCategory'] as String?),
      unit: FeedUnit.fromValue(data['unit'] as String?),
      localDate: (data['localDate'] as String? ?? '').trim(),
      quantityDeltaMilli: asInt(data['quantityDeltaMilli']),
      quantityAbsMilli: asInt(data['quantityAbsMilli']),
      stockBeforeMilli: asInt(data['stockBeforeMilli']),
      stockAfterMilli: asInt(data['stockAfterMilli']),
      unitPriceMinor: optInt(data['unitPriceMinor']),
      totalPriceMinor: optInt(data['totalPriceMinor']),
      paidAmountMinor: optInt(data['paidAmountMinor']),
      outstandingAmountMinor: optInt(data['outstandingAmountMinor']),
      paymentMethod: data['paymentMethod'] != null
          ? FeedPaymentMethod.fromValue(data['paymentMethod'] as String?)
          : null,
      supplier: data['supplier'] as String?,
      feedingSession: data['feedingSession'] != null
          ? FeedingSession.fromValue(data['feedingSession'] as String?)
          : null,
      animalId: data['animalId'] as String?,
      animalTag: data['animalTag'] as String?,
      targetGroup: data['targetGroup'] as String?,
      adjustmentType: data['adjustmentType'] != null
          ? FeedAdjustmentType.fromValue(data['adjustmentType'] as String?)
          : null,
      reason: data['reason'] as String?,
      notes: data['notes'] as String?,
      createdBy: data['createdBy'] as String?,
      createdAt: parseTs(data['createdAt']),
    );
  }
}

class FeedDayBucket {
  const FeedDayBucket({
    required this.date,
    required this.consumedMilli,
    required this.purchaseCostMinor,
  });

  final DateTime date;
  final int consumedMilli;
  final int purchaseCostMinor;
}

class FeedItemReport {
  const FeedItemReport({
    required this.item,
    required this.purchasedMilli30d,
    required this.consumedMilli30d,
    required this.purchaseCostMinor30d,
  });

  final FeedItem item;
  final int purchasedMilli30d;
  final int consumedMilli30d;
  final int purchaseCostMinor30d;
}

class FeedDashboardSummary {
  const FeedDashboardSummary({
    this.activeItemCount = 0,
    this.totalStockValueMinor = 0,
    this.totalAvailableStockMilli = 0,
    this.todayConsumptionMilli = 0,
    this.monthlyConsumptionMilli = 0,
    this.monthlyPurchaseCostMinor = 0,
    this.lowStockItems = const <FeedItem>[],
    this.outOfStockItems = const <FeedItem>[],
    this.recentTransactions = const <FeedTransaction>[],
    this.last7Days = const <FeedDayBucket>[],
    this.itemReports = const <FeedItemReport>[],
  });

  final int activeItemCount;
  final int totalStockValueMinor;
  final int totalAvailableStockMilli;
  final int todayConsumptionMilli;
  final int monthlyConsumptionMilli;
  final int monthlyPurchaseCostMinor;
  final List<FeedItem> lowStockItems;
  final List<FeedItem> outOfStockItems;
  final List<FeedTransaction> recentTransactions;
  final List<FeedDayBucket> last7Days;
  final List<FeedItemReport> itemReports;

  int get alertCount => lowStockItems.length + outOfStockItems.length;
  List<FeedItem> get allAlertItems => [...outOfStockItems, ...lowStockItems];
}

FeedDashboardSummary computeFeedSummary({
  required List<FeedItem> items,
  required List<FeedTransaction> transactions,
  DateTime? now,
}) {
  final ref = now ?? DateTime.now();
  final today = DateTime(ref.year, ref.month, ref.day);
  final todayIso = formatIsoDate(today);
  final monthStart = DateTime(today.year, today.month, 1);
  final cutoff30d = today.subtract(const Duration(days: 29));

  final activeItems = items.where((i) => i.isActive).toList(growable: false);
  var totalValueMinor = 0;
  var totalStockMilli = 0;
  final lowStock = <FeedItem>[];
  final outOfStock = <FeedItem>[];

  for (final item in activeItems) {
    totalValueMinor += item.stockValueMinor;
    totalStockMilli += item.currentStockMilli;
    switch (item.stockLevel) {
      case FeedStockLevel.outOfStock:
        outOfStock.add(item);
      case FeedStockLevel.lowStock:
        lowStock.add(item);
      case FeedStockLevel.inStock:
        break;
    }
  }

  var todayConsumed = 0;
  var monthlyConsumed = 0;
  var monthlyPurchaseCost = 0;
  final byDateConsumed = <String, int>{};
  final byDatePurchaseCost = <String, int>{};
  final itemStats = <String, ({int bought, int consumed, int cost})>{};

  for (final tx in transactions) {
    final d = parseIsoDate(tx.localDate);
    if (tx.type == FeedTransactionType.consumption) {
      if (tx.localDate == todayIso) {
        todayConsumed += tx.quantityAbsMilli;
      }
      if (d != null && !d.isBefore(monthStart) && !d.isAfter(today)) {
        monthlyConsumed += tx.quantityAbsMilli;
      }
      byDateConsumed[tx.localDate] =
          (byDateConsumed[tx.localDate] ?? 0) + tx.quantityAbsMilli;
      if (d != null && !d.isBefore(cutoff30d) && !d.isAfter(today)) {
        final prev = itemStats[tx.feedItemId];
        itemStats[tx.feedItemId] = (
          bought: prev?.bought ?? 0,
          consumed: (prev?.consumed ?? 0) + tx.quantityAbsMilli,
          cost: prev?.cost ?? 0,
        );
      }
    } else if (tx.type == FeedTransactionType.purchase) {
      final cost = tx.totalPriceMinor ?? 0;
      if (d != null && !d.isBefore(monthStart) && !d.isAfter(today)) {
        monthlyPurchaseCost += cost;
      }
      byDatePurchaseCost[tx.localDate] =
          (byDatePurchaseCost[tx.localDate] ?? 0) + cost;
      if (d != null && !d.isBefore(cutoff30d) && !d.isAfter(today)) {
        final prev = itemStats[tx.feedItemId];
        itemStats[tx.feedItemId] = (
          bought: (prev?.bought ?? 0) + tx.quantityAbsMilli,
          consumed: prev?.consumed ?? 0,
          cost: (prev?.cost ?? 0) + cost,
        );
      }
    }
  }

  final last7Days = List<FeedDayBucket>.generate(7, (idx) {
    final day = today.subtract(Duration(days: 6 - idx));
    final iso = formatIsoDate(day);
    return FeedDayBucket(
      date: day,
      consumedMilli: byDateConsumed[iso] ?? 0,
      purchaseCostMinor: byDatePurchaseCost[iso] ?? 0,
    );
  });

  final itemReports =
      activeItems
          .map((item) {
            final st = itemStats[item.id];
            return FeedItemReport(
              item: item,
              purchasedMilli30d: st?.bought ?? 0,
              consumedMilli30d: st?.consumed ?? 0,
              purchaseCostMinor30d: st?.cost ?? 0,
            );
          })
          .toList(growable: false)
        ..sort((a, b) => b.consumedMilli30d.compareTo(a.consumedMilli30d));

  return FeedDashboardSummary(
    activeItemCount: activeItems.length,
    totalStockValueMinor: totalValueMinor,
    totalAvailableStockMilli: totalStockMilli,
    todayConsumptionMilli: todayConsumed,
    monthlyConsumptionMilli: monthlyConsumed,
    monthlyPurchaseCostMinor: monthlyPurchaseCost,
    lowStockItems: lowStock,
    outOfStockItems: outOfStock,
    recentTransactions: transactions.take(10).toList(growable: false),
    last7Days: last7Days,
    itemReports: itemReports,
  );
}
