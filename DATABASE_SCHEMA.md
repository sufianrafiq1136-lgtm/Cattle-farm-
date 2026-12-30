# Proposed Firestore schema and security model

Date: 2026-12-26. Status: **Pending** architectural approval and implementation. No database, rules or indexes were created or deployed. Live database location, existing collections, indexes and rules are **Blocked** from verification by missing remote access; inspect them before applying any change.

## Data boundaries

Use `/users/{uid}` for private account preferences and `/farms/{farmId}` as the tenant boundary. All business records live beneath a farm. A profile's `activeFarmId` is only a navigation preference; authorization always checks a real membership. Proposed roles are owner, manager, staff and viewer; confirm multi-user scope before enabling invitations.

| Path | Principal fields / purpose | Status |
|---|---|---|
| users/{uid} | displayName, activeFarmId?, locale, createdAt, updatedAt; no password/token or authoritative role | Pending |
| users/{uid}/farmLinks/{farmId} | farmId, displayName cache; navigation hint only, never a grant | Pending |
| farms/{farmId} | name, ownerUid, ownerName, timezone (IANA), currency (ISO), cityDistrict, milkDisplayUnit, estimatedAnimalCount? (optional initial estimate; actual counts derived from `animals` in Phase 5), status, createdBy, createdAt, updatedBy, updatedAt, schemaVersion. Legacy `speciesKept` is optional for backward compatibility only and is no longer required or written on new farms. | Active (Phase 2 Checkpoint 2; updated rules tested in Emulator, pending deployment approval) |
| farms/{farmId}/members/{uid} | uid, role, status, joinedAt, createdAt, updatedAt; authoritative membership | Active (Phase 2 Checkpoint 2) |
| farms/{farmId}/herds/{herdId} | name, description, archivedAt? | Pending |
| farms/{farmId}/animals/{animalId} | tag, normalizedTag, name?, normalizedName?, species (default options: Cow, Buffalo, Goat, Sheep, Camel, Other — stored per animal, allowing multi-species coexistence in one farm), animalType, breed? (species-specific), sex, birthDate?, herdId?, lifecycleStatus, healthStatus, lactationStatus, lactationNumber?, acquisitionDate?, archivedAt? | Pending (Phase 5) |
| farms/{farmId}/animalTags/{normalizedTag} | animalId; uniqueness reservation committed with animal | Pending |
| farms/{farmId}/animalPurchases/{id} | animalId, purchaseDate, supplierId?, amountMinor, currency, journalId, operationId | Pending |
| farms/{farmId}/animalSales/{id} | animalId, date, buyerId?, amountMinor, currency, journalId, status, operationId | Pending |
| farms/{farmId}/milkRecords/{id} | animalId, localDate, occurredAt, session, volumeMl, fatBasisPoints?, notes?, eligibility, operationId | Pending |
| farms/{farmId}/milkRecordKeys/{key} | recordId; optional one-record-per-animal/date/session uniqueness key if confirmed | Pending |
| farms/{farmId}/milkLots/{id} | productionDate, expiryDate?, availableMl, revision; stock control per approved lot policy | Pending |
| farms/{farmId}/milkMovements/{id} | lotId, kind, deltaMl, sourceType, sourceId, operationId | Pending |
| farms/{farmId}/milkSales/{id} | date, buyerId?, volumeMl, totalMinor, currency, journalId, operationId, status | Pending |
| farms/{farmId}/feedItems/{id} | name, category, canonicalUnit, reorderLevelScaled, archivedAt? | Pending |
| farms/{farmId}/feedStock/{itemId} | availableScaled, totalValueMinor, revision; valuation policy to approve | Pending |
| farms/{farmId}/feedPurchases/{id} | supplierId?, date, currency, totalMinor, journalId, operationId | Pending |
| farms/{farmId}/feedPurchases/{id}/lines/{lineId} | itemId, quantityScaled, unitPriceScaled, lineTotalMinor; bounded lines per posting | Pending |
| farms/{farmId}/feedMovements/{id} | itemId, deltaScaled, kind (purchase/consume/adjust/reverse), reason?, sourceId, operationId | Pending |
| farms/{farmId}/rations/{id} | name, version, ingredients [{itemId, quantityScaled}], targetType, archivedAt?; bounded ingredient count | Pending |
| farms/{farmId}/feedingSessions/{id} | occurredAt, rationSnapshot, targetType, targetId, totalQuantityScaled, operationId | Pending |
| farms/{farmId}/feedingSessions/{id}/allocations/{animalId} | quantityScaled, costMinor; use documented allocation method for per-animal reporting | Pending |
| farms/{farmId}/contacts/{id} | name, type (buyer/supplier/vet), optional contact fields; minimum necessary PII | Pending |
| farms/{farmId}/journalEntries/{id} | date, currency, sourceType, sourceId, lines [{accountId,debitMinor,creditMinor}], operationId, reversalOf? | Pending |
| farms/{farmId}/accounts/{id} | name, type, archivedAt?; chart of accounts requires finance design | Pending |
| farms/{farmId}/payments/{id} | contactId?, sourceId, amountMinor, currency, method, date, journalId | Pending |
| farms/{farmId}/reproductionEvents/{id} | animalId, type, occurredAt, relatedEventId?, expectedDate?, outcome?, notes | Pending |
| farms/{farmId}/healthEvents/{id} | animalId, type, occurredAt, diagnosis?, treatment?, withdrawalEndsAt?, followUpAt?, notes | Pending |
| farms/{farmId}/weightRecords/{id} | animalId, occurredAt, weightGrams, method, notes? | Pending |
| farms/{farmId}/reminders/{id} | title, dueAt, timezone, sourceType, sourceId, assignedUid?, status | Pending |
| farms/{farmId}/members/{uid}/notificationStates/{id} | readAt?, dismissedAt?; private per-user state | Pending |
| farms/{farmId}/operations/{id} | type, sourceId, createdBy, createdAt; idempotency marker, bounded transaction envelope | Pending |
| farms/{farmId}/dailySummaries/{localDate} | bounded counters for dashboard; only add with validated source-linked updates | Pending |
| farms/{farmId}/auditEvents/{id} | actorUid, occurredAt, operationId, entityType, entityId, action; append-only, not independently trusted evidence | Pending |
| farms/{farmId}/settings/{id} | restricted named configuration documents; no arbitrary policy documents | Pending |

Every mutable business document has `createdBy`, `createdAt`, `updatedBy`, `updatedAt` and `schemaVersion`. Use server timestamps for audit fields and explicit event timestamps for historical entry. Immutable posted documents omit arbitrary update capability. Store date-only values as validated `YYYY-MM-DD` plus farm timezone context; use UTC timestamps for instants. Proposed field bounds and enumerations must become per-collection validators before enabling writes.

Design-driven optional extensions: farm owner display name/contact, area with unit, sheds and establishment year (screen 14); onboarding estimated animal count (screen 08) kept distinct from actual animal counts; animal acquisition transport/market/payment details (32); milk sale unit-rate snapshot and receipt/payment allocations including partial amounts (45–46); feed ration group assignments and explicit session portion/date/planned-versus-posted status (57–62). Store local photo paths only on-device, not as shared Firestore URLs. No cloud photo field is enabled until storage is approved. Name/tag search indexes are added only for validated query combinations.

Use integer minor currency units and integer canonical quantities (milk millilitres, weight grams); feed quantities use a documented integer scale per canonical unit. Keep currency on every financial posting; reject cross-currency totals until an explicit conversion model is approved. Avoid floating-point money. References are IDs resolved beneath the current farm and checked for existence in rules, not caller-provided cross-farm paths.

## Authorization matrix — Pending

| Operation | Owner | Manager | Staff | Viewer |
|---|---|---|---|---|
| Read operational farm records | Yes | Yes | Yes | Yes |
| Read financial/PII records | Yes | Yes | No by default | No by default |
| Enter milk, feeding, weight, health observations | Yes | Yes | Yes, restricted fields | No |
| Manage animals, rations and stock adjustments | Yes | Yes | No by default | No |
| Post financial transactions / animal sales | Yes | Yes | No | No |
| Manage members / roles / protected settings | Yes | No | No | No |
| Change owner / delete farm | Dedicated future workflow | No | No | No |

Unauthenticated, unverified and inactive-member access is denied. Private user profiles are accessible only to that UID. Do not grant a staff member whole-document access to financial fields through an otherwise readable operational record; separate restricted fields/documents where necessary.

## Security rules proposal — Pending implementation and Emulator tests

This is a policy specification, not a deployable permissive rule file. All unknown paths and operations deny by default. Do not use a recursive farm wildcard to authorize all collections, because it would also expose membership/settings/finance writes. Introduce explicit matches for every supported collection and subcollection.

Suggested helper shape:

```text
verified() = request.auth exists AND request.auth.token.email_verified == true
member(farmId) = get(/farms/{farmId}/members/{request.auth.uid})
canReadOperations(farmId) = verified() AND member.status == active
canManage(farmId) = canReadOperations AND member.role in [owner, manager]
isOwner(farmId) = canReadOperations AND farm.ownerUid == request.auth.uid
```

Rules requirements for each path:

1. **Profiles:** self-only reads/writes with exact field allowlists, length/type validation and immutable creation metadata. A supplied farm ID never changes membership rights. Navigation links do not confer access.
2. **Farm bootstrap:** allow a verified user to create a new farm with `ownerUid == auth.uid` only when `getAfter()` confirms an active owner membership at that UID. The self-owner membership create requires the farm not to exist before the batch and the matching owner in `getAfter()`. Validate both documents' exact fields and timestamps. Create the private navigation link in the same bounded batch. Deny blind ownership overwrite.
3. **Membership:** owner-authorized changes only; prevent owner demotion/deletion and ownerUid changes. A non-owner cannot create their own membership or increase a role. UID-based membership additions require an approved invitation/consent workflow; no client-side admin account lookup or custom claim issuance. Cross-user navigation links need an explicit rule or recipient-mediated creation.
4. **Farm updates:** authorized owner/manager fields only, immutable ownerUid/creation metadata; protect timezone/currency changes once posted history exists. Direct farm deletion denied until a reviewed recursive retention/delete workflow exists.
5. **Business writes:** per-role, per-collection permissions, `keys().hasOnly()`/required fields, field types, bounded strings/arrays, numeric bounds, date validity where rules support it, actor UID and server timestamp checks. Updates restrict changed keys, preserve immutable IDs/source/createdBy and require same-farm referenced documents.
6. **Uniqueness:** tag reservation and animal creation/update are mutually checked with `getAfter()` in one atomic operation. Never rely on a pre-write search. Deny sold/dead animal transitions without the corresponding approved event and prevent reuse according to the chosen retention policy.
7. **Stock and money:** online transaction reads stock/revision, creates immutable source+movement+operation documents, updates stock by exactly the movement delta and checks nonnegative balance with `getAfter()`. Reciprocal rules reject a stock update without its movement, a fabricated movement without its source, duplicate operation IDs and a source with forged totals. Restrict each transaction to a small, validated shape; batch envelopes cannot evade per-document validation.
8. **Accounting:** bounded journal lines, allowed accounts, equal debit/credit totals, same currency and reciprocal linkage to a source/payment. Firestore rules lack arbitrary loops; choose explicit bounded shapes or redesign before enabling complex journal writes. An unenforceable client-side calculation is a blocker, not a reason to grant generic write access.
9. **Corrections:** posted sales, stock movements and journal entries are immutable. Correct by a source-linked reversal and replacement; unposted drafts may be edited/deleted. The Figma delete/edit controls must distinguish draft deletion from posted reversal without silently breaking accounting.
10. **Read queries:** scope to the farm path and authorized collections. Rules are not filters; queries must satisfy role, filters and proposed page-size limits. Deny collection-group access unless separately designed and tested.
11. **Reminders/read state:** reminder creation requires access to its same-farm source; private notification state is writable only by the matching member UID. Local scheduler IDs contain farm/user context, not sensitive notification content.
12. **Audit/summary:** deny direct arbitrary summary edits. Atomically link approved summary/audit updates to an operation and validate bounded arithmetic. Client-only audit records are not tamper-proof against project administrators and do not guarantee completeness unless reciprocal source rules require them.

Transactions and rules have access-call limits (normally 10 per individual operation and 20 per transaction/batch, with per-operation limits still applying). Measure the proposed rules against those limits before shipping multi-item feed sessions or journals. [Firebase transactions and rules validation](https://firebase.google.com/docs/firestore/manage-data/transactions).

## Offline behavior and concurrency — Pending

- Use cached farm data for browsing with cache/staleness indicators; an empty cache does not prove an empty server collection.
- Pending observations can queue where rules do not need an online transaction. Surface `hasPendingWrites` and rejected sync outcomes.
- Unique-tag operations, setup, sales, stock consumption/adjustment, and accounting posting require online transactions. Allow clearly marked local drafts; never promise offline final stock or finance posting.
- Use stable generated operation IDs through retries, disable duplicate submissions, and test two-device conflicts. Do not calculate stock from last-write-wins document edits.
- Revocation is enforced on the server when connected, but cannot retract data already cached on an offline device. Define shared-device cache clearing, pending-write handling and logout behavior explicitly. Rules alone do not erase local data.
- Farm switch disposes listeners and notification schedules and rebuilds scoped providers. Account switch must not expose the prior account's cache.

## Queries and proposed indexes — Pending

Use page limits (initial proposal 25, maximum 100), cursors and date ranges. Avoid offsets and unbounded all-farm reads. Confirm actual query combinations against screens before creating indexes.

| Collection | Proposed composite index / use |
|---|---|
| animals | lifecycleStatus + normalizedTag; herdId + lifecycleStatus + normalizedTag; healthStatus + normalizedTag |
| milkRecords | localDate + session + occurredAt; animalId + occurredAt descending |
| milkSales, animalSales | status + date descending |
| feedPurchases | supplierId + date descending |
| feedMovements | itemId + createdAt descending |
| feedingSessions | targetId + occurredAt descending |
| healthEvents, reproductionEvents, weightRecords | animalId + occurredAt descending |
| reminders | status + dueAt; assignedUid + status + dueAt |
| journalEntries | sourceType + date descending |

Disable indexing on unused long notes, snapshots and large bounded arrays. Global search initially supports bounded tag/name prefix queries; Firestore is not a general full-text search engine. Low-stock comparisons need a queryable derived flag maintained in a validated write, or a bounded cached inventory calculation; Firestore cannot query arbitrary field-to-field inequalities. Do not deploy unused indexes.

## Required security and business tests — Pending

Test unauthenticated/unverified access; farm A attempting every read/write in farm B; revoked members; profile/role forgery; self-join and owner takeover; malformed/unknown fields; cross-farm animal/item references; duplicate tags/operations; negative/overflow quantities; stock races; forged totals; missing reciprocal movement/journal writes; immutable posted records; unauthorized collection-group reads; notification state isolation; and rules access-call limits. Test atomic bootstrap failures and retries, viewer/staff financial denial, timezone date boundaries, quota failures and rejected offline writes.

Use Firebase Emulator Suite locally before any deployment. Never substitute test-mode public rules. Backup/restore and retention procedures remain **Pending**; do not assume paid managed backups or TTL are free on Spark. Schema changes require versioned migration plans with explicit authorization for production data changes.
