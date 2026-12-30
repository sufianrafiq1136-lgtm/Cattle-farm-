import 'package:cloud_firestore/cloud_firestore.dart';
import '../../herd/domain/animal.dart';

const int kMaxSingleSessionVolumeMl = 200000; // 200 L upper sanity cap

enum MilkingSession {
  morning('morning', 'Morning'),
  evening('evening', 'Evening'),
  other('other', 'Other');

  const MilkingSession(this.value, this.label);
  final String value;
  final String label;

  static MilkingSession fromValue(String? raw) => MilkingSession.values
      .firstWhere((e) => e.value == raw, orElse: () => MilkingSession.morning);
}

enum MilkRecordStatus {
  active('active'),
  deleted('deleted');

  const MilkRecordStatus(this.value);
  final String value;

  static MilkRecordStatus fromValue(String? raw) =>
      raw == 'deleted' ? MilkRecordStatus.deleted : MilkRecordStatus.active;
}

/// Only active female animals are eligible for milk production entries.
bool isMilkEligibleAnimal(Animal animal) =>
    animal.isActive && animal.sex == AnimalSex.female;

/// Decimal-safe conversion from user litres input to integer millilitres.
/// Returns null if invalid, zero, negative, or unrealistic (> 200 L).
int? parseLitresToMl(String raw) {
  final trimmed = raw.trim().replaceAll(',', '');
  if (trimmed.isEmpty) return null;
  final parsed = double.tryParse(trimmed);
  if (parsed == null || parsed.isNaN || parsed.isInfinite) return null;
  if (parsed <= 0) return null;
  final ml = (parsed * 1000).round();
  if (ml <= 0 || ml > kMaxSingleSessionVolumeMl) return null;
  return ml;
}

String formatMlValue(int ml) {
  final litres = ml / 1000.0;
  if (ml % 1000 == 0) return litres.toInt().toString();
  if (ml % 100 == 0) return litres.toStringAsFixed(1);
  return litres.toStringAsFixed(2);
}

String formatMlWithUnit(int ml, [String unit = 'L']) =>
    '${formatMlValue(ml)} $unit';

class MilkRecord {
  const MilkRecord({
    required this.id,
    required this.farmId,
    required this.animalId,
    required this.animalTag,
    required this.animalSpecies,
    required this.localDate,
    required this.session,
    required this.volumeMl,
    this.milkingTime,
    this.notes,
    this.status = MilkRecordStatus.active,
    this.createdBy,
    this.createdAt,
    this.updatedBy,
    this.updatedAt,
    this.deletedBy,
    this.deletedAt,
  });

  final String id;
  final String farmId;
  final String animalId;
  final String animalTag;
  final AnimalSpecies animalSpecies;
  final String localDate;
  final MilkingSession session;
  final int volumeMl;
  final String? milkingTime;
  final String? notes;
  final MilkRecordStatus status;
  final String? createdBy;
  final DateTime? createdAt;
  final String? updatedBy;
  final DateTime? updatedAt;
  final String? deletedBy;
  final DateTime? deletedAt;

  double get litres => volumeMl / 1000.0;
  bool get isActive => status == MilkRecordStatus.active;

  factory MilkRecord.fromMap(
    String id,
    String farmId,
    Map<String, dynamic> data,
  ) {
    DateTime? parseTs(dynamic raw) => raw is Timestamp ? raw.toDate() : null;
    int asInt(dynamic v) => v is int ? v : (v is num ? v.toInt() : 0);

    return MilkRecord(
      id: id,
      farmId: farmId,
      animalId: (data['animalId'] as String? ?? '').trim(),
      animalTag: (data['animalTag'] as String? ?? '').trim(),
      animalSpecies: AnimalSpecies.fromValue(data['animalSpecies'] as String?),
      localDate: (data['localDate'] as String? ?? '').trim(),
      session: MilkingSession.fromValue(data['session'] as String?),
      volumeMl: asInt(data['volumeMl']),
      milkingTime: data['milkingTime'] as String?,
      notes: data['notes'] as String?,
      status: MilkRecordStatus.fromValue(data['status'] as String?),
      createdBy: data['createdBy'] as String?,
      createdAt: parseTs(data['createdAt']),
      updatedBy: data['updatedBy'] as String?,
      updatedAt: parseTs(data['updatedAt']),
      deletedBy: data['deletedBy'] as String?,
      deletedAt: parseTs(data['deletedAt']),
    );
  }
}

class MilkRecordInput {
  const MilkRecordInput({
    required this.animalId,
    required this.animalTag,
    required this.animalSpecies,
    required this.localDate,
    required this.session,
    required this.volumeMl,
    this.milkingTime,
    this.notes,
  });

  final String animalId;
  final String animalTag;
  final AnimalSpecies animalSpecies;
  final String localDate;
  final MilkingSession session;
  final int volumeMl;
  final String? milkingTime;
  final String? notes;

  String? validate({DateTime? now}) {
    if (animalId.trim().isEmpty || animalTag.trim().isEmpty) {
      return 'Select an eligible animal.';
    }
    final parsedDate = parseIsoDate(localDate);
    if (parsedDate == null) {
      return 'Enter a valid milking date.';
    }
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    if (parsedDate.isAfter(today)) {
      return 'Milk date cannot be in the future.';
    }
    if (volumeMl <= 0) {
      return 'Milk quantity must be greater than zero.';
    }
    if (volumeMl > kMaxSingleSessionVolumeMl) {
      return 'Milk quantity exceeds the realistic single-session limit (200 L).';
    }
    if (milkingTime != null && milkingTime!.trim().isNotEmpty) {
      if (!RegExp(r'^\d{2}:\d{2}$').hasMatch(milkingTime!.trim())) {
        return 'Enter milking time in HH:mm format.';
      }
    }
    if (notes != null && notes!.trim().length > 300) {
      return 'Notes cannot exceed 300 characters.';
    }
    return null;
  }
}

class MilkDayBucket {
  const MilkDayBucket({
    required this.date,
    required this.totalMl,
    required this.morningMl,
    required this.eveningMl,
    required this.otherMl,
  });

  final DateTime date;
  final int totalMl;
  final int morningMl;
  final int eveningMl;
  final int otherMl;

  double get totalLitres => totalMl / 1000.0;
}

class MilkPeriodBucket {
  const MilkPeriodBucket({required this.label, required this.totalMl});
  final String label;
  final int totalMl;

  double get totalLitres => totalMl / 1000.0;
}

class AnimalMilkTotal {
  const AnimalMilkTotal({
    required this.animalId,
    required this.animalTag,
    required this.species,
    required this.totalMl,
    required this.recordCount,
  });

  final String animalId;
  final String animalTag;
  final AnimalSpecies species;
  final int totalMl;
  final int recordCount;
}

class MilkAnalyticsSummary {
  const MilkAnalyticsSummary({
    this.todayTotalMl = 0,
    this.todayMorningMl = 0,
    this.todayEveningMl = 0,
    this.todayOtherMl = 0,
    this.yesterdayTotalMl = 0,
    this.todayProducingAnimals = 0,
    this.weeklyTotalMl = 0,
    this.monthlyTotalMl = 0,
    this.last7Days = const <MilkDayBucket>[],
    this.last4Weeks = const <MilkPeriodBucket>[],
    this.last6Months = const <MilkPeriodBucket>[],
    this.animalTotals = const <AnimalMilkTotal>[],
    this.bestDay,
    this.lowestDay,
  });

  final int todayTotalMl;
  final int todayMorningMl;
  final int todayEveningMl;
  final int todayOtherMl;
  final int yesterdayTotalMl;
  final int todayProducingAnimals;
  final int weeklyTotalMl;
  final int monthlyTotalMl;
  final List<MilkDayBucket> last7Days;
  final List<MilkPeriodBucket> last4Weeks;
  final List<MilkPeriodBucket> last6Months;
  final List<AnimalMilkTotal> animalTotals;
  final MilkDayBucket? bestDay;
  final MilkDayBucket? lowestDay;

  int get todayAveragePerAnimalMl => todayProducingAnimals <= 0
      ? 0
      : (todayTotalMl / todayProducingAnimals).round();

  int get totalMorningMl7d => last7Days.fold(0, (s, d) => s + d.morningMl);
  int get totalEveningMl7d => last7Days.fold(0, (s, d) => s + d.eveningMl);
  int get totalOtherMl7d => last7Days.fold(0, (s, d) => s + d.otherMl);

  bool get hasAnyData =>
      todayTotalMl > 0 || weeklyTotalMl > 0 || monthlyTotalMl > 0;

  String get todayDeltaLabel {
    if (yesterdayTotalMl <= 0) {
      return todayTotalMl > 0 ? 'First recorded day' : 'No records yet';
    }
    final pct = (((todayTotalMl - yesterdayTotalMl) / yesterdayTotalMl) * 100)
        .round();
    final sign = pct >= 0 ? '+' : '';
    return '$sign$pct% vs yesterday';
  }
}

MilkAnalyticsSummary computeMilkAnalytics(
  List<MilkRecord> allRecords, {
  DateTime? now,
}) {
  final active = allRecords.where((r) => r.isActive).toList(growable: false);
  final ref = now ?? DateTime.now();
  final today = DateTime(ref.year, ref.month, ref.day);
  final todayIso = formatIsoDate(today);
  final yesterdayIso = formatIsoDate(today.subtract(const Duration(days: 1)));

  var todayTotal = 0;
  var todayMorning = 0;
  var todayEvening = 0;
  var todayOther = 0;
  var yesterdayTotal = 0;
  final todayAnimals = <String>{};

  final byDate = <String, List<MilkRecord>>{};
  for (final r in active) {
    byDate.putIfAbsent(r.localDate, () => []).add(r);
    if (r.localDate == todayIso) {
      todayTotal += r.volumeMl;
      todayAnimals.add(r.animalId);
      switch (r.session) {
        case MilkingSession.morning:
          todayMorning += r.volumeMl;
        case MilkingSession.evening:
          todayEvening += r.volumeMl;
        case MilkingSession.other:
          todayOther += r.volumeMl;
      }
    } else if (r.localDate == yesterdayIso) {
      yesterdayTotal += r.volumeMl;
    }
  }

  // Last 7 days buckets (missing dates explicitly 0).
  final last7Days = List<MilkDayBucket>.generate(7, (index) {
    final day = today.subtract(Duration(days: 6 - index));
    final iso = formatIsoDate(day);
    final dayRecs = byDate[iso] ?? const <MilkRecord>[];
    var total = 0;
    var morning = 0;
    var evening = 0;
    var other = 0;
    for (final r in dayRecs) {
      total += r.volumeMl;
      switch (r.session) {
        case MilkingSession.morning:
          morning += r.volumeMl;
        case MilkingSession.evening:
          evening += r.volumeMl;
        case MilkingSession.other:
          other += r.volumeMl;
      }
    }
    return MilkDayBucket(
      date: day,
      totalMl: total,
      morningMl: morning,
      eveningMl: evening,
      otherMl: other,
    );
  });

  final weeklyTotal = last7Days.fold<int>(0, (acc, d) => acc + d.totalMl);

  // Last 30 days / month total & animal-wise totals.
  final monthCutoff = today.subtract(const Duration(days: 29));
  var monthlyTotal = 0;
  final animalAcc = <String, ({String tag, AnimalSpecies sp, int ml, int n})>{};
  for (final r in active) {
    final d = parseIsoDate(r.localDate);
    if (d != null && !d.isBefore(monthCutoff) && !d.isAfter(today)) {
      monthlyTotal += r.volumeMl;
      final prev = animalAcc[r.animalId];
      animalAcc[r.animalId] = (
        tag: r.animalTag,
        sp: r.animalSpecies,
        ml: (prev?.ml ?? 0) + r.volumeMl,
        n: (prev?.n ?? 0) + 1,
      );
    }
  }

  // Last 4 weeks buckets (W1 oldest .. W4 most recent).
  final last4Weeks = List<MilkPeriodBucket>.generate(4, (wIndex) {
    final end = today.subtract(Duration(days: (3 - wIndex) * 7));
    final start = end.subtract(const Duration(days: 6));
    var sum = 0;
    for (final r in active) {
      final d = parseIsoDate(r.localDate);
      if (d != null && !d.isBefore(start) && !d.isAfter(end)) {
        sum += r.volumeMl;
      }
    }
    return MilkPeriodBucket(label: 'W${wIndex + 1}', totalMl: sum);
  });

  // Last 6 months buckets.
  const monthShorts = [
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
  final last6Months = List<MilkPeriodBucket>.generate(6, (mIndex) {
    final monthDate = DateTime(today.year, today.month - (5 - mIndex), 1);
    var sum = 0;
    for (final r in active) {
      final d = parseIsoDate(r.localDate);
      if (d != null && d.year == monthDate.year && d.month == monthDate.month) {
        sum += r.volumeMl;
      }
    }
    return MilkPeriodBucket(
      label: monthShorts[monthDate.month - 1],
      totalMl: sum,
    );
  });

  final animalTotals =
      animalAcc.entries
          .map(
            (e) => AnimalMilkTotal(
              animalId: e.key,
              animalTag: e.value.tag,
              species: e.value.sp,
              totalMl: e.value.ml,
              recordCount: e.value.n,
            ),
          )
          .toList()
        ..sort((a, b) => b.totalMl.compareTo(a.totalMl));

  final nonZeroDays = last7Days.where((d) => d.totalMl > 0).toList();
  MilkDayBucket? bestDay;
  MilkDayBucket? lowestDay;
  if (nonZeroDays.isNotEmpty) {
    nonZeroDays.sort((a, b) => b.totalMl.compareTo(a.totalMl));
    bestDay = nonZeroDays.first;
    lowestDay = nonZeroDays.last;
  }

  return MilkAnalyticsSummary(
    todayTotalMl: todayTotal,
    todayMorningMl: todayMorning,
    todayEveningMl: todayEvening,
    todayOtherMl: todayOther,
    yesterdayTotalMl: yesterdayTotal,
    todayProducingAnimals: todayAnimals.length,
    weeklyTotalMl: weeklyTotal,
    monthlyTotalMl: monthlyTotal,
    last7Days: last7Days,
    last4Weeks: last4Weeks,
    last6Months: last6Months,
    animalTotals: animalTotals,
    bestDay: bestDay,
    lowestDay: lowestDay,
  );
}
