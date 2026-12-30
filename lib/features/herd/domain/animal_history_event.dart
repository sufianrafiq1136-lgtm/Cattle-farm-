import 'package:cloud_firestore/cloud_firestore.dart';
import 'animal.dart';

enum AnimalHistoryCategory {
  all('all', 'All'),
  profile('profile', 'Profile'),
  health('health', 'Health'),
  reproduction('reproduction', 'Breeding'),
  finance('finance', 'Purchase'),
  lifecycle('lifecycle', 'Lifecycle');

  const AnimalHistoryCategory(this.value, this.label);
  final String value;
  final String label;
}

enum AnimalHistoryEventType {
  registered('registered', 'Registered', AnimalHistoryCategory.profile),
  tagChanged('tag_changed', 'Tag changed', AnimalHistoryCategory.profile),
  speciesBreedChanged(
    'species_breed_changed',
    'Species / breed updated',
    AnimalHistoryCategory.profile,
  ),
  stallChanged('stall_changed', 'Stall updated', AnimalHistoryCategory.profile),
  healthStatusChanged(
    'health_status_changed',
    'Health status changed',
    AnimalHistoryCategory.health,
  ),
  reproductiveStatusChanged(
    'reproductive_status_changed',
    'Reproductive status changed',
    AnimalHistoryCategory.reproduction,
  ),
  purchaseUpdated(
    'purchase_updated',
    'Purchase info updated',
    AnimalHistoryCategory.finance,
  ),
  lifecycleChanged(
    'lifecycle_changed',
    'Lifecycle status changed',
    AnimalHistoryCategory.lifecycle,
  ),
  profileUpdated(
    'profile_updated',
    'Profile updated',
    AnimalHistoryCategory.profile,
  );

  const AnimalHistoryEventType(this.value, this.label, this.category);
  final String value;
  final String label;
  final AnimalHistoryCategory category;

  static AnimalHistoryEventType fromValue(String? raw) =>
      AnimalHistoryEventType.values.firstWhere(
        (e) => e.value == raw,
        orElse: () => AnimalHistoryEventType.profileUpdated,
      );
}

class AnimalHistoryEvent {
  const AnimalHistoryEvent({
    required this.id,
    required this.animalId,
    required this.farmId,
    required this.eventType,
    required this.description,
    required this.actorUid,
    this.oldValues = const <String, String>{},
    this.newValues = const <String, String>{},
    this.occurredAt,
  });

  final String id;
  final String animalId;
  final String farmId;
  final AnimalHistoryEventType eventType;
  final String description;
  final String actorUid;
  final Map<String, String> oldValues;
  final Map<String, String> newValues;
  final DateTime? occurredAt;

  factory AnimalHistoryEvent.fromMap(
    String id,
    String farmId,
    String animalId,
    Map<String, dynamic> data,
  ) {
    Map<String, String> parseStringMap(dynamic raw) {
      if (raw is! Map) return const <String, String>{};
      return {
        for (final entry in raw.entries)
          entry.key.toString(): entry.value?.toString() ?? '',
      };
    }

    final rawTs = data['occurredAt'];
    return AnimalHistoryEvent(
      id: id,
      animalId: animalId,
      farmId: farmId,
      eventType: AnimalHistoryEventType.fromValue(data['eventType'] as String?),
      description: (data['description'] as String? ?? '').trim(),
      actorUid: (data['actorUid'] as String? ?? '').trim(),
      oldValues: parseStringMap(data['oldValues']),
      newValues: parseStringMap(data['newValues']),
      occurredAt: rawTs is Timestamp ? rawTs.toDate() : null,
    );
  }
}

class AnimalHistoryDraft {
  const AnimalHistoryDraft({
    required this.eventType,
    required this.description,
    this.oldValues = const <String, String>{},
    this.newValues = const <String, String>{},
  });

  final AnimalHistoryEventType eventType;
  final String description;
  final Map<String, String> oldValues;
  final Map<String, String> newValues;
}

/// Computes granular, human-readable history events for an animal profile edit.
List<AnimalHistoryDraft> buildAnimalEditHistoryDrafts({
  required Animal previous,
  required CreateAnimalInput next,
}) {
  final drafts = <AnimalHistoryDraft>[];
  String clean(String? v) => (v ?? '').trim();

  // 1. Tag change
  if (previous.tag != next.tag.trim()) {
    drafts.add(
      AnimalHistoryDraft(
        eventType: AnimalHistoryEventType.tagChanged,
        description: 'Tag changed from ${previous.tag} to ${next.tag.trim()}',
        oldValues: {'tag': previous.tag},
        newValues: {'tag': next.tag.trim()},
      ),
    );
  }

  // 2. Species / breed change
  final nextSpeciesLabel =
      (next.species == AnimalSpecies.other &&
          clean(next.customSpecies).isNotEmpty)
      ? clean(next.customSpecies)
      : next.species.label;
  if (previous.species != next.species ||
      clean(previous.customSpecies) != clean(next.customSpecies) ||
      previous.breed != next.breed.trim()) {
    drafts.add(
      AnimalHistoryDraft(
        eventType: AnimalHistoryEventType.speciesBreedChanged,
        description:
            'Updated to ${next.breed.trim()} $nextSpeciesLabel (was ${previous.breed} ${previous.speciesDisplayLabel})',
        oldValues: {
          'species': previous.speciesDisplayLabel,
          'breed': previous.breed,
        },
        newValues: {'species': nextSpeciesLabel, 'breed': next.breed.trim()},
      ),
    );
  }

  // 3. Stall change
  if (clean(previous.herdStall) != clean(next.herdStall)) {
    final oldStall = clean(previous.herdStall).isEmpty
        ? 'Unassigned'
        : clean(previous.herdStall);
    final newStall = clean(next.herdStall).isEmpty
        ? 'Unassigned'
        : clean(next.herdStall);
    drafts.add(
      AnimalHistoryDraft(
        eventType: AnimalHistoryEventType.stallChanged,
        description: 'Herd/stall changed from $oldStall to $newStall',
        oldValues: {'herdStall': oldStall},
        newValues: {'herdStall': newStall},
      ),
    );
  }

  // 4. Health status change
  if (previous.healthStatus != next.healthStatus) {
    drafts.add(
      AnimalHistoryDraft(
        eventType: AnimalHistoryEventType.healthStatusChanged,
        description:
            'Health status changed from ${previous.healthStatus.label} to ${next.healthStatus.label}',
        oldValues: {'healthStatus': previous.healthStatus.label},
        newValues: {'healthStatus': next.healthStatus.label},
      ),
    );
  }

  // 5. Reproductive status change
  final nextRepro = next.sex == AnimalSex.female
      ? next.reproductiveStatus
      : null;
  if (previous.reproductiveStatus != nextRepro) {
    final oldLabel = previous.reproductiveStatus?.label ?? 'Not set';
    final newLabel = nextRepro?.label ?? 'Not set';
    drafts.add(
      AnimalHistoryDraft(
        eventType: AnimalHistoryEventType.reproductiveStatusChanged,
        description: 'Reproductive status changed from $oldLabel to $newLabel',
        oldValues: {'reproductiveStatus': oldLabel},
        newValues: {'reproductiveStatus': newLabel},
      ),
    );
  }

  // 6. Purchase details change
  final nextPurchaseDate = next.origin == AnimalOrigin.purchased
      ? clean(next.purchaseDate)
      : '';
  final nextPrice = next.origin == AnimalOrigin.purchased
      ? next.purchasePriceMinor
      : null;
  final nextPaid = next.origin == AnimalOrigin.purchased
      ? next.paidAmountMinor
      : null;
  if (previous.origin != next.origin ||
      clean(previous.purchaseDate) != nextPurchaseDate ||
      previous.purchasePriceMinor != nextPrice ||
      previous.paidAmountMinor != nextPaid) {
    drafts.add(
      AnimalHistoryDraft(
        eventType: AnimalHistoryEventType.purchaseUpdated,
        description: next.origin == AnimalOrigin.purchased
            ? 'Purchase information updated'
            : 'Origin changed to Born on Farm (purchase details cleared)',
        oldValues: {
          'origin': previous.origin.label,
          if (previous.purchasePriceMinor != null)
            'purchasePriceMinor': '${previous.purchasePriceMinor}',
          if (previous.paidAmountMinor != null)
            'paidAmountMinor': '${previous.paidAmountMinor}',
        },
        newValues: {
          'origin': next.origin.label,
          if (nextPrice != null) 'purchasePriceMinor': '$nextPrice',
          if (nextPaid != null) 'paidAmountMinor': '$nextPaid',
        },
      ),
    );
  }

  // 7. Other profile fields (sex, DOB, lactation, milk teeth, sire, dam, notes)
  final otherOld = <String, String>{};
  final otherNew = <String, String>{};
  if (previous.sex != next.sex) {
    otherOld['sex'] = previous.sex.label;
    otherNew['sex'] = next.sex.label;
  }
  if (clean(previous.dateOfBirth) != clean(next.dateOfBirth)) {
    otherOld['dateOfBirth'] = clean(previous.dateOfBirth).isEmpty
        ? 'Not set'
        : clean(previous.dateOfBirth);
    otherNew['dateOfBirth'] = clean(next.dateOfBirth).isEmpty
        ? 'Not set'
        : clean(next.dateOfBirth);
  }
  final nextLact = next.sex == AnimalSex.female ? next.lactationNumber : null;
  if (previous.lactationNumber != nextLact) {
    otherOld['lactationNumber'] = previous.lactationNumber?.toString() ?? '—';
    otherNew['lactationNumber'] = nextLact?.toString() ?? '—';
  }
  if (clean(previous.milkTeeth) != clean(next.milkTeeth)) {
    otherOld['milkTeeth'] = clean(previous.milkTeeth).isEmpty
        ? '—'
        : clean(previous.milkTeeth);
    otherNew['milkTeeth'] = clean(next.milkTeeth).isEmpty
        ? '—'
        : clean(next.milkTeeth);
  }
  if (clean(previous.sireInfo) != clean(next.sireInfo)) {
    otherOld['sireInfo'] = clean(previous.sireInfo).isEmpty
        ? '—'
        : clean(previous.sireInfo);
    otherNew['sireInfo'] = clean(next.sireInfo).isEmpty
        ? '—'
        : clean(next.sireInfo);
  }
  if (clean(previous.damInfo) != clean(next.damInfo)) {
    otherOld['damInfo'] = clean(previous.damInfo).isEmpty
        ? '—'
        : clean(previous.damInfo);
    otherNew['damInfo'] = clean(next.damInfo).isEmpty
        ? '—'
        : clean(next.damInfo);
  }
  if (clean(previous.notes) != clean(next.notes)) {
    otherOld['notes'] = clean(previous.notes).isEmpty
        ? '—'
        : clean(previous.notes);
    otherNew['notes'] = clean(next.notes).isEmpty ? '—' : clean(next.notes);
  }
  if (otherNew.isNotEmpty) {
    drafts.add(
      AnimalHistoryDraft(
        eventType: AnimalHistoryEventType.profileUpdated,
        description: 'Updated ${otherNew.keys.join(', ')}',
        oldValues: otherOld,
        newValues: otherNew,
      ),
    );
  }

  return drafts;
}
