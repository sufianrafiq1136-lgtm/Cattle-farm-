import 'package:cloud_firestore/cloud_firestore.dart';

const kPurchaseBeforeBirthError =
    "Purchase date cannot be earlier than the animal's date of birth.";

enum AnimalSpecies {
  cow('cow', 'Cow', '🐄'),
  buffalo('buffalo', 'Buffalo', '🐃'),
  goat('goat', 'Goat', '🐐'),
  sheep('sheep', 'Sheep', '🐑'),
  camel('camel', 'Camel', '🐪'),
  other('other', 'Other', '🐾');

  const AnimalSpecies(this.value, this.label, this.emoji);
  final String value;
  final String label;
  final String emoji;

  String get dropdownLabel => '$emoji $label';

  List<String> get suggestedBreeds => switch (this) {
    AnimalSpecies.cow => const [
      'Holstein',
      'Sahiwal',
      'Jersey',
      'Crossbred',
      'Red Sindhi',
      'Cholistani',
    ],
    AnimalSpecies.buffalo => const [
      'Nili-Ravi',
      'Kundi',
      'Murrah',
      'Azi-Kheli',
    ],
    AnimalSpecies.goat => const [
      'Beetal',
      'Kamori',
      'Teddy',
      'Nachi',
      'Barbari',
    ],
    AnimalSpecies.sheep => const ['Kajli', 'Lohi', 'Thalli', 'Damani'],
    AnimalSpecies.camel => const ['Marecha', 'Brela', 'Thari'],
    AnimalSpecies.other => const ['Local', 'Mixed'],
  };

  static AnimalSpecies fromValue(String? raw) => AnimalSpecies.values
      .firstWhere((e) => e.value == raw, orElse: () => AnimalSpecies.other);
}

enum AnimalSex {
  female('female', 'Female'),
  male('male', 'Male');

  const AnimalSex(this.value, this.label);
  final String value;
  final String label;

  static AnimalSex fromValue(String? raw) => AnimalSex.values.firstWhere(
    (e) => e.value == raw,
    orElse: () => AnimalSex.female,
  );
}

enum AnimalOrigin {
  bornOnFarm('born_on_farm', 'Born on Farm'),
  purchased('purchased', 'Purchased');

  const AnimalOrigin(this.value, this.label);
  final String value;
  final String label;

  static AnimalOrigin fromValue(String? raw) => AnimalOrigin.values.firstWhere(
    (e) => e.value == raw,
    orElse: () => AnimalOrigin.bornOnFarm,
  );
}

enum AnimalHealthStatus {
  healthy('healthy', 'Healthy'),
  sick('sick', 'Sick'),
  recovering('recovering', 'Recovering'),
  quarantine('quarantine', 'Quarantine');

  const AnimalHealthStatus(this.value, this.label);
  final String value;
  final String label;

  static AnimalHealthStatus fromValue(String? raw) =>
      AnimalHealthStatus.values.firstWhere(
        (e) => e.value == raw,
        orElse: () => AnimalHealthStatus.healthy,
      );
}

enum AnimalLifecycleStatus {
  active('active', 'Active'),
  sold('sold', 'Sold'),
  deceased('deceased', 'Deceased'),
  archived('archived', 'Archived');

  const AnimalLifecycleStatus(this.value, this.label);
  final String value;
  final String label;

  static AnimalLifecycleStatus fromValue(String? raw) =>
      AnimalLifecycleStatus.values.firstWhere(
        (e) => e.value == raw,
        orElse: () => AnimalLifecycleStatus.active,
      );
}

enum ReproductiveStatus {
  open('open', 'Open'),
  served('served', 'Served'),
  pregnant('pregnant', 'Pregnant'),
  dry('dry', 'Dry'),
  fresh('fresh', 'Fresh'),
  calved('calved', 'Calved'),
  aborted('aborted', 'Aborted');

  const ReproductiveStatus(this.value, this.label);
  final String value;
  final String label;

  static ReproductiveStatus? fromValue(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final status in ReproductiveStatus.values) {
      if (status.value == raw) return status;
    }
    return null;
  }
}

/// Normalizes a farm-scoped tag for safe Firestore document IDs and atomic
/// duplicate-tag detection while preserving leading zeros (e.g. " 001 " -> "001").
String normalizeAnimalTag(String raw) {
  final collapsed = raw.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '-');
  return collapsed.replaceAll(RegExp(r'[^A-Z0-9\-_]'), '');
}

String formatIsoDate(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime? parseIsoDate(String? raw) {
  if (raw == null || raw.trim().length != 10) return null;
  final parts = raw.trim().split('-');
  if (parts.length != 3) return null;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  final dt = DateTime(y, m, d);
  if (dt.year != y || dt.month != m || dt.day != d) return null;
  return dt;
}

String formatDisplayIsoDate(String? iso) {
  final dt = parseIsoDate(iso);
  if (dt == null) return iso ?? '—';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
}

String formatCurrencyMinor(String currency, int minorUnits) {
  final major = (minorUnits / 100).round();
  final digits = major.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final rem = digits.length - i;
    buf.write(digits[i]);
    if (rem > 1 && rem % 3 == 1) buf.write(',');
  }
  return '$currency ${major < 0 ? '-' : ''}$buf';
}

String? calculateAgeLabel(String? dobIso, {DateTime? now}) {
  final dob = parseIsoDate(dobIso);
  if (dob == null) return null;
  final ref = now ?? DateTime.now();
  final today = DateTime(ref.year, ref.month, ref.day);
  if (dob.isAfter(today)) return null;

  var years = today.year - dob.year;
  var months = today.month - dob.month;
  var days = today.day - dob.day;

  if (days < 0) {
    months--;
    final prevMonthLastDay = DateTime(today.year, today.month, 0).day;
    days += prevMonthLastDay;
  }
  if (months < 0) {
    years--;
    months += 12;
  }

  if (years > 0 && months > 0) return '${years}y ${months}m';
  if (years > 0) return '${years}y';
  if (months > 0) return '${months}m';
  if (days > 0) return '${days}d';
  return 'Newborn';
}

String? validateAnimalDates({
  DateTime? dateOfBirth,
  DateTime? purchaseDate,
  DateTime? now,
}) {
  final reference = now ?? DateTime.now();
  final today = DateTime(reference.year, reference.month, reference.day);

  if (dateOfBirth != null) {
    final dob = DateTime(dateOfBirth.year, dateOfBirth.month, dateOfBirth.day);
    if (dob.isAfter(today)) {
      return 'Date of birth cannot be in the future.';
    }
  }
  if (purchaseDate != null) {
    final pDate = DateTime(
      purchaseDate.year,
      purchaseDate.month,
      purchaseDate.day,
    );
    if (pDate.isAfter(today)) {
      return 'Purchase date cannot be in the future.';
    }
    if (dateOfBirth != null) {
      final dob = DateTime(
        dateOfBirth.year,
        dateOfBirth.month,
        dateOfBirth.day,
      );
      if (pDate.isBefore(dob)) {
        return kPurchaseBeforeBirthError;
      }
    }
  }
  return null;
}

class Animal {
  const Animal({
    required this.id,
    required this.farmId,
    required this.tag,
    required this.normalizedTag,
    required this.species,
    required this.sex,
    required this.breed,
    required this.origin,
    required this.healthStatus,
    this.customSpecies,
    this.name,
    this.herdStall,
    this.dateOfBirth,
    this.purchaseDate,
    this.purchasePriceMinor,
    this.paidAmountMinor,
    this.outstandingAmountMinor,
    this.reproductiveStatus,
    this.lactationNumber,
    this.milkTeeth,
    this.sireInfo,
    this.damInfo,
    this.notes,
    this.localPhotoPath,
    this.lifecycleStatus = AnimalLifecycleStatus.active,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String farmId;
  final String tag;
  final String normalizedTag;
  final String? name;
  final AnimalSpecies species;
  final String? customSpecies;
  final AnimalSex sex;
  final String breed;
  final String? herdStall;
  final String? dateOfBirth;
  final AnimalOrigin origin;
  final String? purchaseDate;
  final int? purchasePriceMinor;
  final int? paidAmountMinor;
  final int? outstandingAmountMinor;
  final AnimalHealthStatus healthStatus;
  final ReproductiveStatus? reproductiveStatus;
  final int? lactationNumber;
  final String? milkTeeth;
  final String? sireInfo;
  final String? damInfo;
  final String? notes;
  final String? localPhotoPath;
  final AnimalLifecycleStatus lifecycleStatus;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Tag Number is the primary identifier across the UI.
  String get displayName => tag;

  /// Legacy name preserved for backward compatibility when present in Firestore.
  String? get legacyName =>
      (name != null && name!.trim().isNotEmpty) ? name!.trim() : null;

  String get speciesDisplayLabel =>
      (species == AnimalSpecies.other &&
          customSpecies != null &&
          customSpecies!.trim().isNotEmpty)
      ? customSpecies!.trim()
      : species.label;

  bool get isActive => lifecycleStatus == AnimalLifecycleStatus.active;

  String? ageLabel({DateTime? now}) => calculateAgeLabel(dateOfBirth, now: now);

  bool get isLactating =>
      isActive &&
      sex == AnimalSex.female &&
      (reproductiveStatus == ReproductiveStatus.fresh ||
          reproductiveStatus == ReproductiveStatus.calved ||
          (lactationNumber != null &&
              lactationNumber! > 0 &&
              reproductiveStatus != ReproductiveStatus.dry));

  factory Animal.fromMap(String id, String farmId, Map<String, dynamic> data) {
    DateTime? parseTs(dynamic raw) => raw is Timestamp ? raw.toDate() : null;
    int? asInt(dynamic v) => v is int ? v : (v is num ? v.toInt() : null);

    final rawTag = (data['tag'] as String? ?? '').trim();
    return Animal(
      id: id,
      farmId: farmId,
      tag: rawTag,
      normalizedTag:
          (data['normalizedTag'] as String?) ?? normalizeAnimalTag(rawTag),
      name: data['name'] as String?,
      species: AnimalSpecies.fromValue(data['species'] as String?),
      customSpecies: data['customSpecies'] as String?,
      sex: AnimalSex.fromValue(data['sex'] as String?),
      breed: (data['breed'] as String? ?? '').trim(),
      herdStall: data['herdStall'] as String?,
      dateOfBirth: data['dateOfBirth'] as String?,
      origin: AnimalOrigin.fromValue(data['origin'] as String?),
      purchaseDate: data['purchaseDate'] as String?,
      purchasePriceMinor: asInt(data['purchasePriceMinor']),
      paidAmountMinor: asInt(data['paidAmountMinor']),
      outstandingAmountMinor: asInt(data['outstandingAmountMinor']),
      healthStatus: AnimalHealthStatus.fromValue(
        data['healthStatus'] as String?,
      ),
      reproductiveStatus: ReproductiveStatus.fromValue(
        data['reproductiveStatus'] as String?,
      ),
      lactationNumber: asInt(data['lactationNumber']),
      milkTeeth: data['milkTeeth'] as String?,
      sireInfo: data['sireInfo'] as String?,
      damInfo: data['damInfo'] as String?,
      notes: data['notes'] as String?,
      lifecycleStatus: AnimalLifecycleStatus.fromValue(
        data['lifecycleStatus'] as String?,
      ),
      createdAt: parseTs(data['createdAt']),
      updatedAt: parseTs(data['updatedAt']),
    );
  }
}

class CreateAnimalInput {
  const CreateAnimalInput({
    required this.tag,
    required this.species,
    required this.sex,
    required this.breed,
    required this.origin,
    required this.healthStatus,
    this.customSpecies,
    this.name,
    this.herdStall,
    this.dateOfBirth,
    this.purchaseDate,
    this.purchasePriceMinor,
    this.paidAmountMinor,
    this.reproductiveStatus,
    this.lactationNumber,
    this.milkTeeth,
    this.sireInfo,
    this.damInfo,
    this.notes,
    this.localPhotoPath,
  });

  final String tag;
  final String? name;
  final AnimalSpecies species;
  final String? customSpecies;
  final AnimalSex sex;
  final String breed;
  final String? herdStall;
  final String? dateOfBirth;
  final AnimalOrigin origin;
  final String? purchaseDate;
  final int? purchasePriceMinor;
  final int? paidAmountMinor;
  final AnimalHealthStatus healthStatus;
  final ReproductiveStatus? reproductiveStatus;
  final int? lactationNumber;
  final String? milkTeeth;
  final String? sireInfo;
  final String? damInfo;
  final String? notes;
  final String? localPhotoPath;

  String get normalizedTag => normalizeAnimalTag(tag);

  int? get outstandingAmountMinor {
    if (origin != AnimalOrigin.purchased || purchasePriceMinor == null) {
      return null;
    }
    final paid = paidAmountMinor ?? 0;
    final diff = purchasePriceMinor! - paid;
    return diff < 0 ? 0 : diff;
  }

  String? validate({DateTime? now}) {
    if (tag.trim().isEmpty || normalizedTag.isEmpty) {
      return 'Enter a valid tag number (letters or numbers).';
    }
    if (species == AnimalSpecies.other &&
        (customSpecies == null || customSpecies!.trim().isEmpty)) {
      return 'Specify the custom species.';
    }
    if (breed.trim().isEmpty) {
      return 'Select or enter the animal breed.';
    }

    DateTime? parsedDob;
    if (dateOfBirth != null && dateOfBirth!.trim().isNotEmpty) {
      parsedDob = parseIsoDate(dateOfBirth);
      if (parsedDob == null) return 'Enter a valid date of birth.';
    }

    DateTime? parsedPurchase;
    if (origin == AnimalOrigin.purchased &&
        purchaseDate != null &&
        purchaseDate!.trim().isNotEmpty) {
      parsedPurchase = parseIsoDate(purchaseDate);
      if (parsedPurchase == null) return 'Enter a valid purchase date.';
    }

    final dateError = validateAnimalDates(
      dateOfBirth: parsedDob,
      purchaseDate: parsedPurchase,
      now: now,
    );
    if (dateError != null) return dateError;

    if (origin == AnimalOrigin.purchased) {
      if (purchasePriceMinor != null && purchasePriceMinor! < 0) {
        return 'Purchase price cannot be negative.';
      }
      if (paidAmountMinor != null && paidAmountMinor! < 0) {
        return 'Paid amount cannot be negative.';
      }
      if (purchasePriceMinor != null &&
          paidAmountMinor != null &&
          paidAmountMinor! > purchasePriceMinor!) {
        return 'Paid amount cannot exceed purchase price.';
      }
      if (purchasePriceMinor == null &&
          paidAmountMinor != null &&
          paidAmountMinor! > 0) {
        return 'Enter a purchase price before entering a paid amount.';
      }
    }
    if (sex == AnimalSex.female &&
        lactationNumber != null &&
        (lactationNumber! < 0 || lactationNumber! > 30)) {
      return 'Lactation number must be between 0 and 30.';
    }
    return null;
  }
}
