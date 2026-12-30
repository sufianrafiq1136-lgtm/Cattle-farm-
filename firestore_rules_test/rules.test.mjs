import { readFileSync } from 'node:fs';
import { describe, it, before, after, beforeEach } from 'node:test';
import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} from '@firebase/rules-unit-testing';
import {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  deleteField,
  writeBatch,
  serverTimestamp,
} from 'firebase/firestore';

const PROJECT_ID = 'cattlefarm-3132';
const RULES = readFileSync('../firestore.rules', 'utf8');

let testEnv;

function verifiedContext(uid) {
  return testEnv.authenticatedContext(uid, { email_verified: true });
}

function unverifiedContext(uid) {
  return testEnv.authenticatedContext(uid, { email_verified: false });
}

async function createFarmAtomically(
  db,
  uid,
  farmId,
  name = 'Green Valley Farm',
  { includeLegacySpecies = false } = {}
) {
  const batch = writeBatch(db);
  batch.set(doc(db, 'farms', farmId), {
    name,
    ownerUid: uid,
    ownerName: 'Ahmed Khan',
    cityDistrict: 'Rawalpindi',
    ...(includeLegacySpecies ? { speciesKept: 'both' } : {}),
    estimatedAnimalCount: 86,
    milkDisplayUnit: 'Litres',
    currency: 'PKR',
    timezone: 'Asia/Karachi',
    status: 'active',
    schemaVersion: 1,
    createdBy: uid,
    createdAt: serverTimestamp(),
    updatedBy: uid,
    updatedAt: serverTimestamp(),
  });
  batch.set(doc(db, 'farms', farmId, 'members', uid), {
    uid,
    role: 'owner',
    status: 'active',
    joinedAt: serverTimestamp(),
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  });
  batch.set(
    doc(db, 'users', uid),
    {
      displayName: 'Ahmed Khan',
      activeFarmId: farmId,
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    },
    { merge: true }
  );
  batch.set(doc(db, 'users', uid, 'farmLinks', farmId), {
    farmId,
    displayName: name,
    cityDistrict: 'Rawalpindi',
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  });
  return batch.commit();
}

describe('Cattle Farm Firestore Security Rules', () => {
  before(async () => {
    testEnv = await initializeTestEnvironment({
      projectId: PROJECT_ID,
      firestore: {
        rules: RULES,
        host: '127.0.0.1',
        port: 8080,
      },
    });
  });

  beforeEach(async () => {
    await testEnv.clearFirestore();
  });

  after(async () => {
    await testEnv.cleanup();
  });

  it('denies unauthenticated reads and writes everywhere', async () => {
    const db = testEnv.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, 'users', 'u1')));
    await assertFails(getDoc(doc(db, 'farms', 'f1')));
    await assertFails(setDoc(doc(db, 'farms', 'f1'), { name: 'Hack' }));
    await assertFails(getDoc(doc(db, 'phase1RuntimeChecks', 'read_only_probe')));
  });

  it('denies authenticated but unverified users from reading or creating farms', async () => {
    const db = unverifiedContext('u-unverified').firestore();
    await assertFails(getDoc(doc(db, 'users', 'u-unverified')));
    await assertFails(createFarmAtomically(db, 'u-unverified', 'farm-1'));
  });

  it('allows a verified user to atomically create a species-agnostic farm and preserves legacy compatibility', async () => {
    const db = verifiedContext('owner-a').firestore();
    await assertSucceeds(createFarmAtomically(db, 'owner-a', 'farm-a'));
    await assertSucceeds(getDoc(doc(db, 'farms', 'farm-a')));
    await assertSucceeds(getDoc(doc(db, 'farms', 'farm-a', 'members', 'owner-a')));
    await assertSucceeds(getDoc(doc(db, 'users', 'owner-a')));
    await assertSucceeds(getDoc(doc(db, 'users', 'owner-a', 'farmLinks', 'farm-a')));

    // Legacy farm documents containing speciesKept remain valid and readable.
    await assertSucceeds(
      createFarmAtomically(db, 'owner-a', 'farm-legacy', 'Legacy Farm', {
        includeLegacySpecies: true,
      })
    );
    await assertSucceeds(getDoc(doc(db, 'farms', 'farm-legacy')));
  });

  it('denies creating a farm without atomic owner membership or with forged ownerUid', async () => {
    const db = verifiedContext('owner-a').firestore();
    await assertFails(
      setDoc(doc(db, 'farms', 'farm-no-member'), {
        name: 'Orphan Farm',
        ownerUid: 'owner-a',
        ownerName: 'Ahmed',
        cityDistrict: 'Lahore',
        speciesKept: 'cows',
        milkDisplayUnit: 'Litres',
        currency: 'PKR',
        timezone: 'Asia/Karachi',
        status: 'active',
        schemaVersion: 1,
        createdBy: 'owner-a',
        createdAt: serverTimestamp(),
        updatedBy: 'owner-a',
        updatedAt: serverTimestamp(),
      })
    );
    await assertFails(createFarmAtomically(db, 'someone-else', 'farm-forged'));
  });

  it('prevents cross-farm access, self-join, and cross-user profile access', async () => {
    const dbA = verifiedContext('owner-a').firestore();
    await assertSucceeds(createFarmAtomically(dbA, 'owner-a', 'farm-a'));

    const dbB = verifiedContext('user-b').firestore();
    await assertFails(getDoc(doc(dbB, 'farms', 'farm-a')));
    await assertFails(getDoc(doc(dbB, 'farms', 'farm-a', 'members', 'owner-a')));
    await assertFails(
      updateDoc(doc(dbB, 'farms', 'farm-a'), {
        name: 'Hijacked',
        updatedBy: 'user-b',
        updatedAt: serverTimestamp(),
      })
    );
    await assertFails(
      setDoc(doc(dbB, 'farms', 'farm-a', 'members', 'user-b'), {
        uid: 'user-b',
        role: 'owner',
        status: 'active',
        joinedAt: serverTimestamp(),
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      })
    );
    await assertFails(
      setDoc(doc(dbB, 'users', 'user-b', 'farmLinks', 'farm-a'), {
        farmId: 'farm-a',
        displayName: 'Stolen Link',
        cityDistrict: 'Rawalpindi',
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      })
    );
    await assertFails(getDoc(doc(dbB, 'users', 'owner-a')));
  });

  it('prevents farm deletion and immutable metadata tampering, and denies unknown paths', async () => {
    const dbA = verifiedContext('owner-a').firestore();
    await assertSucceeds(createFarmAtomically(dbA, 'owner-a', 'farm-a'));
    await assertFails(deleteDoc(doc(dbA, 'farms', 'farm-a')));
    await assertFails(
      updateDoc(doc(dbA, 'farms', 'farm-a'), {
        ownerUid: 'user-b',
        updatedBy: 'owner-a',
        updatedAt: serverTimestamp(),
      })
    );
    await assertFails(getDoc(doc(dbA, 'phase1RuntimeChecks', 'read_only_probe')));
  });

  async function createAnimalAtomically(
    db,
    uid,
    farmId,
    animalId,
    tag = 'CF-014',
    extra = {}
  ) {
    const normalizedTag = tag.trim().toUpperCase().replace(/\s+/g, '-');
    const batch = writeBatch(db);
    const rawAnimal = {
      tag,
      normalizedTag,
      name: 'Noor',
      normalizedName: 'noor',
      species: 'cow',
      sex: 'female',
      breed: 'Sahiwal',
      origin: 'born_on_farm',
      healthStatus: 'healthy',
      reproductiveStatus: 'fresh',
      lactationNumber: 2,
      lifecycleStatus: 'active',
      schemaVersion: 1,
      createdBy: uid,
      createdAt: serverTimestamp(),
      updatedBy: uid,
      updatedAt: serverTimestamp(),
      ...extra,
    };
    const animalPayload = Object.fromEntries(
      Object.entries(rawAnimal).filter(([, v]) => v !== undefined)
    );
    batch.set(doc(db, 'farms', farmId, 'animals', animalId), animalPayload);
    batch.set(doc(db, 'farms', farmId, 'animalTags', normalizedTag), {
      animalId,
      tag,
      normalizedTag,
      createdBy: uid,
      createdAt: serverTimestamp(),
    });
    return batch.commit();
  }

  it('allows atomic animal + unique tag creation and rejects duplicate tags within the same farm', async () => {
    const dbA = verifiedContext('owner-a').firestore();
    await assertSucceeds(createFarmAtomically(dbA, 'owner-a', 'farm-a'));

    // First animal with tag CF-014 succeeds.
    await assertSucceeds(
      createAnimalAtomically(dbA, 'owner-a', 'farm-a', 'animal-1', 'CF-014', {
        origin: 'purchased',
        purchaseDate: '2026-10-01',
        purchasePriceMinor: 25000000,
        paidAmountMinor: 15000000,
        outstandingAmountMinor: 10000000,
      })
    );
    await assertSucceeds(getDoc(doc(dbA, 'farms', 'farm-a', 'animals', 'animal-1')));
    await assertSucceeds(getDoc(doc(dbA, 'farms', 'farm-a', 'animalTags', 'CF-014')));

    // Duplicate tag in the same farm is rejected atomically.
    await assertFails(
      createAnimalAtomically(dbA, 'owner-a', 'farm-a', 'animal-2', 'CF-014')
    );

    // Different tag in the same farm succeeds (multi-species: goat, male).
    await assertSucceeds(
      createAnimalAtomically(dbA, 'owner-a', 'farm-a', 'animal-3', 'CF-015', {
        species: 'goat',
        sex: 'male',
        breed: 'Beetal',
        reproductiveStatus: undefined,
        lactationNumber: undefined,
      })
    );
  });

  it('enforces tenant isolation for animals and allows the same tag in a different farm', async () => {
    const dbA = verifiedContext('owner-a').firestore();
    const dbB = verifiedContext('owner-b').firestore();
    await assertSucceeds(createFarmAtomically(dbA, 'owner-a', 'farm-a'));
    await assertSucceeds(createFarmAtomically(dbB, 'owner-b', 'farm-b', 'Farm B'));

    await assertSucceeds(
      createAnimalAtomically(dbA, 'owner-a', 'farm-a', 'animal-a1', 'CF-014')
    );

    // Farm B can use the same tag CF-014 independently.
    await assertSucceeds(
      createAnimalAtomically(dbB, 'owner-b', 'farm-b', 'animal-b1', 'CF-014')
    );

    // Cross-farm reads and writes are denied.
    await assertFails(getDoc(doc(dbB, 'farms', 'farm-a', 'animals', 'animal-a1')));
    await assertFails(getDoc(doc(dbB, 'farms', 'farm-a', 'animalTags', 'CF-014')));
    await assertFails(
      createAnimalAtomically(dbB, 'owner-b', 'farm-a', 'animal-hijack', 'CF-999')
    );

    // Unauthenticated & unverified users cannot read or write animals.
    const unauthDb = testEnv.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(unauthDb, 'farms', 'farm-a', 'animals', 'animal-a1')));
    const unverifiedDb = unverifiedContext('u-unverified').firestore();
    await assertFails(
      createAnimalAtomically(unverifiedDb, 'u-unverified', 'farm-a', 'animal-u', 'CF-888')
    );
  });

  it('rejects orphan animal writes without tag reservation, forged outstanding amounts, or invalid species', async () => {
    const dbA = verifiedContext('owner-a').firestore();
    await assertSucceeds(createFarmAtomically(dbA, 'owner-a', 'farm-a'));

    // Animal without reciprocal animalTags reservation fails.
    await assertFails(
      setDoc(doc(dbA, 'farms', 'farm-a', 'animals', 'orphan-animal'), {
        tag: 'CF-777',
        normalizedTag: 'CF-777',
        species: 'cow',
        sex: 'female',
        breed: 'Sahiwal',
        origin: 'born_on_farm',
        healthStatus: 'healthy',
        lifecycleStatus: 'active',
        schemaVersion: 1,
        createdBy: 'owner-a',
        createdAt: serverTimestamp(),
        updatedBy: 'owner-a',
        updatedAt: serverTimestamp(),
      })
    );

    // Forged outstandingAmountMinor fails.
    await assertFails(
      createAnimalAtomically(dbA, 'owner-a', 'farm-a', 'bad-math', 'CF-778', {
        origin: 'purchased',
        purchasePriceMinor: 25000000,
        paidAmountMinor: 10000000,
        outstandingAmountMinor: 5000000, // should be 15000000
      })
    );

    // Invalid species fails.
    await assertFails(
      createAnimalAtomically(dbA, 'owner-a', 'farm-a', 'bad-species', 'CF-779', {
        species: 'dog',
      })
    );

    // Reproductive status on Male fails.
    await assertFails(
      createAnimalAtomically(dbA, 'owner-a', 'farm-a', 'bad-male-repro', 'CF-780', {
        sex: 'male',
        reproductiveStatus: 'pregnant',
        lactationNumber: 1,
      })
    );

    // Purchase date earlier than Date of Birth fails in Firestore rules.
    await assertFails(
      createAnimalAtomically(dbA, 'owner-a', 'farm-a', 'bad-dates', 'CF-781', {
        origin: 'purchased',
        dateOfBirth: '2024-12-28',
        purchaseDate: '2011-12-28',
      })
    );

    // Custom species with species='other' succeeds.
    await assertSucceeds(
      createAnimalAtomically(dbA, 'owner-a', 'farm-a', 'custom-sp', '001', {
        species: 'other',
        customSpecies: 'Yak',
        breed: 'Northern Yak',
        sex: 'male',
        reproductiveStatus: undefined,
        lactationNumber: undefined,
      })
    );
  });

  it('supports atomic tag renaming, lifecycle updates, and append-only history while denying deletion & cross-farm edits', async () => {
    const dbA = verifiedContext('owner-a').firestore();
    const dbB = verifiedContext('owner-b').firestore();
    await assertSucceeds(createFarmAtomically(dbA, 'owner-a', 'farm-a'));
    await assertSucceeds(createFarmAtomically(dbB, 'owner-b', 'farm-b', 'Farm B'));
    await assertSucceeds(
      createAnimalAtomically(dbA, 'owner-a', 'farm-a', 'animal-1', '001')
    );

    // Atomic tag rename: update animal + delete old tag + create new tag + append history.
    const renameBatch = writeBatch(dbA);
    renameBatch.update(doc(dbA, 'farms', 'farm-a', 'animals', 'animal-1'), {
      tag: '002',
      normalizedTag: '002',
      updatedBy: 'owner-a',
      updatedAt: serverTimestamp(),
    });
    renameBatch.delete(doc(dbA, 'farms', 'farm-a', 'animalTags', '001'));
    renameBatch.set(doc(dbA, 'farms', 'farm-a', 'animalTags', '002'), {
      animalId: 'animal-1',
      tag: '002',
      normalizedTag: '002',
      createdBy: 'owner-a',
      createdAt: serverTimestamp(),
    });
    renameBatch.set(doc(dbA, 'farms', 'farm-a', 'animals', 'animal-1', 'history', 'h1'), {
      eventType: 'tag_changed',
      description: 'Tag changed from 001 to 002',
      oldValues: { tag: '001' },
      newValues: { tag: '002' },
      actorUid: 'owner-a',
      occurredAt: serverTimestamp(),
    });
    await assertSucceeds(renameBatch.commit());
    await assertSucceeds(getDoc(doc(dbA, 'farms', 'farm-a', 'animals', 'animal-1', 'history', 'h1')));

    // Standalone tag deletion without renaming animal is denied.
    await assertFails(deleteDoc(doc(dbA, 'farms', 'farm-a', 'animalTags', '002')));

    // Lifecycle update + history succeeds.
    const lcBatch = writeBatch(dbA);
    lcBatch.update(doc(dbA, 'farms', 'farm-a', 'animals', 'animal-1'), {
      lifecycleStatus: 'archived',
      updatedBy: 'owner-a',
      updatedAt: serverTimestamp(),
    });
    lcBatch.set(doc(dbA, 'farms', 'farm-a', 'animals', 'animal-1', 'history', 'h2'), {
      eventType: 'lifecycle_changed',
      description: 'Status changed from Active to Archived',
      oldValues: { lifecycleStatus: 'Active' },
      newValues: { lifecycleStatus: 'Archived' },
      actorUid: 'owner-a',
      occurredAt: serverTimestamp(),
    });
    await assertSucceeds(lcBatch.commit());

    // Physical deletion of animal or history is denied; history mutation is denied.
    await assertFails(deleteDoc(doc(dbA, 'farms', 'farm-a', 'animals', 'animal-1')));
    await assertFails(deleteDoc(doc(dbA, 'farms', 'farm-a', 'animals', 'animal-1', 'history', 'h1')));
    await assertFails(
      updateDoc(doc(dbA, 'farms', 'farm-a', 'animals', 'animal-1', 'history', 'h1'), {
        description: 'Tampered',
      })
    );

    // Cross-farm history read and animal update are denied.
    await assertFails(getDoc(doc(dbB, 'farms', 'farm-a', 'animals', 'animal-1', 'history', 'h1')));
    await assertFails(
      updateDoc(doc(dbB, 'farms', 'farm-a', 'animals', 'animal-1'), {
        healthStatus: 'sick',
        updatedBy: 'owner-b',
        updatedAt: serverTimestamp(),
      })
    );
  });

  it('enforces secure milk record creation, edits, soft deletion, quantity/animal validation, and cross-farm isolation', async () => {
    const dbA = verifiedContext('owner-a').firestore();
    const dbB = verifiedContext('owner-b').firestore();
    await assertSucceeds(createFarmAtomically(dbA, 'owner-a', 'farm-a'));
    await assertSucceeds(createFarmAtomically(dbB, 'owner-b', 'farm-b', 'Farm B'));
    await assertSucceeds(
      createAnimalAtomically(dbA, 'owner-a', 'farm-a', 'cow-1', '001')
    );
    await assertSucceeds(
      createAnimalAtomically(dbA, 'owner-a', 'farm-a', 'bull-1', '002', {
        sex: 'male',
        reproductiveStatus: undefined,
        lactationNumber: undefined,
      })
    );

    const validMilk = {
      animalId: 'cow-1',
      animalTag: '001',
      animalSpecies: 'cow',
      localDate: '2026-12-29',
      session: 'morning',
      volumeMl: 8500,
      milkingTime: '06:00',
      notes: 'Good yield',
      status: 'active',
      schemaVersion: 1,
      createdBy: 'owner-a',
      createdAt: serverTimestamp(),
      updatedBy: 'owner-a',
      updatedAt: serverTimestamp(),
    };

    // Authorized milk creation for active female succeeds.
    await assertSucceeds(
      setDoc(doc(dbA, 'farms', 'farm-a', 'milkRecords', 'm1'), validMilk)
    );
    await assertSucceeds(getDoc(doc(dbA, 'farms', 'farm-a', 'milkRecords', 'm1')));

    // Male animal rejected.
    await assertFails(
      setDoc(doc(dbA, 'farms', 'farm-a', 'milkRecords', 'm-male'), {
        ...validMilk,
        animalId: 'bull-1',
        animalTag: '002',
      })
    );

    // Zero / negative / unrealistic quantity rejected.
    await assertFails(
      setDoc(doc(dbA, 'farms', 'farm-a', 'milkRecords', 'm-zero'), {
        ...validMilk,
        volumeMl: 0,
      })
    );
    await assertFails(
      setDoc(doc(dbA, 'farms', 'farm-a', 'milkRecords', 'm-huge'), {
        ...validMilk,
        volumeMl: 500000,
      })
    );

    // Authorized edit succeeds (including clearing optional milkingTime/notes via deleteField).
    await assertSucceeds(
      updateDoc(doc(dbA, 'farms', 'farm-a', 'milkRecords', 'm1'), {
        volumeMl: 9200,
        milkingTime: deleteField(),
        notes: deleteField(),
        updatedBy: 'owner-a',
        updatedAt: serverTimestamp(),
      })
    );

    // Editing to reference a male animal is rejected.
    await assertFails(
      updateDoc(doc(dbA, 'farms', 'farm-a', 'milkRecords', 'm1'), {
        animalId: 'bull-1',
        animalTag: '002',
        updatedBy: 'owner-a',
        updatedAt: serverTimestamp(),
      })
    );

    // Unauthenticated & unverified users cannot read or write milk records.
    const unauthDb = testEnv.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(unauthDb, 'farms', 'farm-a', 'milkRecords', 'm1')));
    const unverifiedDb = unverifiedContext('u-unverified').firestore();
    await assertFails(
      setDoc(doc(unverifiedDb, 'farms', 'farm-a', 'milkRecords', 'm-unver'), {
        ...validMilk,
        createdBy: 'u-unverified',
        updatedBy: 'u-unverified',
      })
    );

    // Cross-farm read & write denied.
    await assertFails(getDoc(doc(dbB, 'farms', 'farm-a', 'milkRecords', 'm1')));
    await assertFails(
      setDoc(doc(dbB, 'farms', 'farm-a', 'milkRecords', 'm-hack'), {
        ...validMilk,
        createdBy: 'owner-b',
        updatedBy: 'owner-b',
      })
    );

    // Physical delete denied; audit-friendly soft delete succeeds.
    await assertFails(deleteDoc(doc(dbA, 'farms', 'farm-a', 'milkRecords', 'm1')));
    await assertSucceeds(
      updateDoc(doc(dbA, 'farms', 'farm-a', 'milkRecords', 'm1'), {
        status: 'deleted',
        deletedBy: 'owner-a',
        deletedAt: serverTimestamp(),
        updatedBy: 'owner-a',
        updatedAt: serverTimestamp(),
      })
    );

    // Soft-deleted milk record cannot be modified again.
    await assertFails(
      updateDoc(doc(dbA, 'farms', 'farm-a', 'milkRecords', 'm1'), {
        volumeMl: 9500,
        updatedBy: 'owner-a',
        updatedAt: serverTimestamp(),
      })
    );
  });

  it('enforces Farm Owner-only atomic feed CRUD, purchases, consumption, adjustments, no negative stock, and cross-farm isolation', async () => {
    const dbA = verifiedContext('owner-a').firestore();
    const dbB = verifiedContext('owner-b').firestore();
    await assertSucceeds(createFarmAtomically(dbA, 'owner-a', 'farm-a'));
    await assertSucceeds(createFarmAtomically(dbB, 'owner-b', 'farm-b', 'Farm B'));
    await assertSucceeds(
      createAnimalAtomically(dbA, 'owner-a', 'farm-a', 'cow-1', '001')
    );

    // 1. Atomic feed item creation with opening stock + opening transaction.
    const createBatch = writeBatch(dbA);
    createBatch.set(doc(dbA, 'farms', 'farm-a', 'feedItems', 'fi-1'), {
      name: 'Cattle Wanda',
      normalizedName: 'cattle-wanda',
      category: 'wanda',
      feedType: 'Concentrate',
      unit: 'kg',
      currentStockMilli: 180000,
      minStockThresholdMilli: 200000,
      unitPurchaseCostMinor: 20000,
      supplier: 'Al-Rehman Feeds',
      status: 'active',
      lastTransactionId: 'tx-open-1',
      schemaVersion: 1,
      createdBy: 'owner-a',
      createdAt: serverTimestamp(),
      updatedBy: 'owner-a',
      updatedAt: serverTimestamp(),
    });
    createBatch.set(doc(dbA, 'farms', 'farm-a', 'feedItemNames', 'cattle-wanda'), {
      feedItemId: 'fi-1',
      name: 'Cattle Wanda',
      normalizedName: 'cattle-wanda',
      createdBy: 'owner-a',
      createdAt: serverTimestamp(),
    });
    createBatch.set(doc(dbA, 'farms', 'farm-a', 'feedTransactions', 'tx-open-1'), {
      type: 'adjustment',
      feedItemId: 'fi-1',
      feedItemName: 'Cattle Wanda',
      feedCategory: 'wanda',
      unit: 'kg',
      localDate: '2026-12-30',
      quantityDeltaMilli: 180000,
      quantityAbsMilli: 180000,
      stockBeforeMilli: 0,
      stockAfterMilli: 180000,
      adjustmentType: 'opening_stock',
      reason: 'Initial opening stock on item creation',
      schemaVersion: 1,
      createdBy: 'owner-a',
      createdAt: serverTimestamp(),
    });
    await assertSucceeds(createBatch.commit());

    // Duplicate active feed item name is rejected.
    const dupBatch = writeBatch(dbA);
    dupBatch.set(doc(dbA, 'farms', 'farm-a', 'feedItems', 'fi-dup'), {
      name: 'Cattle Wanda',
      normalizedName: 'cattle-wanda',
      category: 'wanda',
      feedType: 'Concentrate',
      unit: 'kg',
      currentStockMilli: 0,
      minStockThresholdMilli: 50000,
      unitPurchaseCostMinor: 20000,
      status: 'active',
      schemaVersion: 1,
      createdBy: 'owner-a',
      createdAt: serverTimestamp(),
      updatedBy: 'owner-a',
      updatedAt: serverTimestamp(),
    });
    dupBatch.set(doc(dbA, 'farms', 'farm-a', 'feedItemNames', 'cattle-wanda'), {
      feedItemId: 'fi-dup',
      name: 'Cattle Wanda',
      normalizedName: 'cattle-wanda',
      createdBy: 'owner-a',
      createdAt: serverTimestamp(),
    });
    await assertFails(dupBatch.commit());

    // 2. Silent stock overwrite without a feedTransaction is rejected.
    await assertFails(
      updateDoc(doc(dbA, 'farms', 'farm-a', 'feedItems', 'fi-1'), {
        currentStockMilli: 999000,
        updatedBy: 'owner-a',
        updatedAt: serverTimestamp(),
      })
    );

    // 3. Atomic purchase increments stock (180 -> 280 kg).
    const buyBatch = writeBatch(dbA);
    buyBatch.update(doc(dbA, 'farms', 'farm-a', 'feedItems', 'fi-1'), {
      currentStockMilli: 280000,
      lastTransactionId: 'tx-buy-1',
      updatedBy: 'owner-a',
      updatedAt: serverTimestamp(),
    });
    buyBatch.set(doc(dbA, 'farms', 'farm-a', 'feedTransactions', 'tx-buy-1'), {
      type: 'purchase',
      feedItemId: 'fi-1',
      feedItemName: 'Cattle Wanda',
      feedCategory: 'wanda',
      unit: 'kg',
      localDate: '2026-12-30',
      quantityDeltaMilli: 100000,
      quantityAbsMilli: 100000,
      stockBeforeMilli: 180000,
      stockAfterMilli: 280000,
      unitPriceMinor: 20000,
      totalPriceMinor: 2000000,
      paidAmountMinor: 1500000,
      outstandingAmountMinor: 500000,
      paymentMethod: 'cash',
      financeCategory: 'feed_purchase',
      supplier: 'Al-Rehman Feeds',
      schemaVersion: 1,
      createdBy: 'owner-a',
      createdAt: serverTimestamp(),
    });
    await assertSucceeds(buyBatch.commit());

    // 4. Atomic consumption decrements stock (280 -> 230 kg) with valid animal reference.
    const consumeBatch = writeBatch(dbA);
    consumeBatch.update(doc(dbA, 'farms', 'farm-a', 'feedItems', 'fi-1'), {
      currentStockMilli: 230000,
      lastTransactionId: 'tx-use-1',
      updatedBy: 'owner-a',
      updatedAt: serverTimestamp(),
    });
    consumeBatch.set(doc(dbA, 'farms', 'farm-a', 'feedTransactions', 'tx-use-1'), {
      type: 'consumption',
      feedItemId: 'fi-1',
      feedItemName: 'Cattle Wanda',
      feedCategory: 'wanda',
      unit: 'kg',
      localDate: '2026-12-30',
      quantityDeltaMilli: -50000,
      quantityAbsMilli: 50000,
      stockBeforeMilli: 280000,
      stockAfterMilli: 230000,
      feedingSession: 'morning',
      animalId: 'cow-1',
      animalTag: '001',
      schemaVersion: 1,
      createdBy: 'owner-a',
      createdAt: serverTimestamp(),
    });
    await assertSucceeds(consumeBatch.commit());

    // Negative stock consumption is rejected by Firestore rules.
    const negBatch = writeBatch(dbA);
    negBatch.update(doc(dbA, 'farms', 'farm-a', 'feedItems', 'fi-1'), {
      currentStockMilli: -10000,
      lastTransactionId: 'tx-neg-1',
      updatedBy: 'owner-a',
      updatedAt: serverTimestamp(),
    });
    negBatch.set(doc(dbA, 'farms', 'farm-a', 'feedTransactions', 'tx-neg-1'), {
      type: 'consumption',
      feedItemId: 'fi-1',
      feedItemName: 'Cattle Wanda',
      feedCategory: 'wanda',
      unit: 'kg',
      localDate: '2026-12-30',
      quantityDeltaMilli: -240000,
      quantityAbsMilli: 240000,
      stockBeforeMilli: 230000,
      stockAfterMilli: -10000,
      feedingSession: 'evening',
      schemaVersion: 1,
      createdBy: 'owner-a',
      createdAt: serverTimestamp(),
    });
    await assertFails(negBatch.commit());

    // 5. Transaction immutability & physical deletion denied.
    await assertFails(
      updateDoc(doc(dbA, 'farms', 'farm-a', 'feedTransactions', 'tx-buy-1'), {
        notes: 'Tampered',
      })
    );
    await assertFails(deleteDoc(doc(dbA, 'farms', 'farm-a', 'feedTransactions', 'tx-buy-1')));
    await assertFails(deleteDoc(doc(dbA, 'farms', 'farm-a', 'feedItems', 'fi-1')));

    // 6. Cross-farm reads & writes denied.
    await assertFails(getDoc(doc(dbB, 'farms', 'farm-a', 'feedItems', 'fi-1')));
    await assertFails(getDoc(doc(dbB, 'farms', 'farm-a', 'feedTransactions', 'tx-buy-1')));

    // 7. Archive releases feedItemNames atomically.
    const archiveBatch = writeBatch(dbA);
    archiveBatch.update(doc(dbA, 'farms', 'farm-a', 'feedItems', 'fi-1'), {
      status: 'archived',
      updatedBy: 'owner-a',
      updatedAt: serverTimestamp(),
    });
    archiveBatch.delete(doc(dbA, 'farms', 'farm-a', 'feedItemNames', 'cattle-wanda'));
    await assertSucceeds(archiveBatch.commit());
  });
});
