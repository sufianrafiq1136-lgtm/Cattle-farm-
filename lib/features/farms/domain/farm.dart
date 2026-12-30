class Farm {
  const Farm({
    required this.id,
    required this.name,
    required this.ownerUid,
    required this.ownerName,
    required this.cityDistrict,
    required this.milkDisplayUnit,
    required this.currency,
    required this.timezone,
    this.estimatedAnimalCount,
    this.status = 'active',
  });

  final String id;
  final String name;
  final String ownerUid;
  final String ownerName;
  final String cityDistrict;
  final int? estimatedAnimalCount;
  final String milkDisplayUnit;
  final String currency;
  final String timezone;
  final String status;

  /// Parses both new species-agnostic farm documents and legacy documents
  /// that still carry the removed `speciesKept` field.
  factory Farm.fromMap(String id, Map<String, dynamic> data) => Farm(
    id: id,
    name: (data['name'] as String? ?? '').trim(),
    ownerUid: (data['ownerUid'] as String? ?? '').trim(),
    ownerName: (data['ownerName'] as String? ?? '').trim(),
    cityDistrict: (data['cityDistrict'] as String? ?? '').trim(),
    estimatedAnimalCount: data['estimatedAnimalCount'] is int
        ? data['estimatedAnimalCount'] as int
        : null,
    milkDisplayUnit: (data['milkDisplayUnit'] as String? ?? 'Litres').trim(),
    currency: (data['currency'] as String? ?? 'PKR').trim(),
    timezone: (data['timezone'] as String? ?? 'Asia/Karachi').trim(),
    status: (data['status'] as String? ?? 'active').trim(),
  );
}

class CreateFarmInput {
  const CreateFarmInput({
    required this.farmId,
    required this.name,
    required this.ownerName,
    required this.cityDistrict,
    required this.milkDisplayUnit,
    required this.currency,
    this.estimatedAnimalCount,
    this.timezone = 'Asia/Karachi',
  });

  final String farmId;
  final String name;
  final String ownerName;
  final String cityDistrict;
  final int? estimatedAnimalCount;
  final String milkDisplayUnit;
  final String currency;
  final String timezone;
}

abstract final class FarmValidators {
  static String? farmName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty || trimmed.length > 100) {
      return 'Enter a farm name between 1 and 100 characters.';
    }
    return null;
  }

  static String? ownerName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty || trimmed.length > 100) {
      return 'Enter an owner name between 1 and 100 characters.';
    }
    return null;
  }

  static String? cityDistrict(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty || trimmed.length > 100) {
      return 'Enter a city or district between 1 and 100 characters.';
    }
    return null;
  }

  static String? estimatedAnimals(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 0 || parsed > 100000) {
      return 'Enter a whole number between 0 and 100,000.';
    }
    return null;
  }
}
