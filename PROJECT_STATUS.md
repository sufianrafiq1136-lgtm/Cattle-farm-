# Current checkpoint: Phase 6 Deployed — Feed Management Rules Live on `cattlefarm-3132` + Animal Species Emoji System (Pixel 7 Live Verification Pending Device Connection)

Updated 2026-12-30. Deployed the reviewed Phase 6 Farm Owner-only Feed Management `firestore.rules` to production Firebase project `cattlefarm-3132` after full diff audit and emulator security verification.

- **Production Firestore Rules Deployed (`cattlefarm-3132`):**
  - Verified active Firebase account (`umtsufian846@gmail.com`) and active project (`cattlefarm-3132`).
  - Diffed local `firestore.rules` against the Phase 5 deployed snapshot (`tmp/firestore-rules-phase5-milk-release-20261230.rules`): **0 lines removed**, **282 lines added** — strictly the reviewed Farm Owner-only `feedItems`, `feedItemNames`, and `feedTransactions` rules; all existing Auth, Farm, Animal/Herd, Milk, and deny-by-default rules preserved intact.
  - Re-ran all **12/12** Firestore emulator security tests (`pass: 12, fail: 0`).
  - Deployed ONLY `firestore:rules` via `firebase deploy --only firestore:rules --project cattlefarm-3132` (`+  cloud.firestore: rules file firestore.rules compiled successfully`, `+  firestore: released rules firestore.rules to cloud.firestore`, `+  Deploy complete!`).
  - Saved timestamped release snapshot to `tmp/firestore-rules-phase6-feed-release-20261230-1159.rules`.
- **Automated Validation & APK Build:**
  - `flutter analyze --no-pub lib test integration_test`: **0 issues**.
  - `flutter test --no-pub`: **57/57 passed**.
  - Firestore Emulator security tests: **12/12 passed**.
  - Debug APK rebuilt cleanly: `build/app/outputs/flutter-apk/app-debug.apk`.
- **Pending:**
  - Physical Pixel 7 (`29011FDH200B9Z`) was disconnected (`adb devices` empty), so `install -r` and live on-device verification of Feed Inventory, Purchases, Consumption, Stock Adjustments, Low-Stock Alerts, History, Dashboard calculations, and Animal Species Emojis remain pending device connection. Existing farm data, animal `001`, and all Milk records remain untouched.

---

# Previous checkpoint: Phase 6 Complete — Feed Management Module + Animal Species Emoji System (Awaiting Production Rules Deployment Approval & Pixel 7 Live Verification)

Updated 2026-12-30. Completed BOTH Task A (Phase 6 Feed Management for Farm Owner) and Task B (automatic species emojis replacing all animal photos across the app) in one continuous session while preserving all 9 approved outline icons, authentication, Milk records, animal `001`, and Firebase Spark free-plan compatibility.

- **Task A — Phase 6 Feed Management (Farm Owner only):**
  - **Feed Dashboard (`lib/features/feed/presentation/feed_dashboard_screen.dart`):** Real-time Firestore-backed stock valuation hero card, active item count, total available units, low-stock/out-of-stock count & alert banners, today's consumption, monthly consumption, monthly feed purchase costs, quick `Buy feed` / `Record feeding` tiles, navigation to Inventory/Adjustment/Analytics, recent transactions, and loading/empty/error states.
  - **Feed Inventory (`lib/features/feed/presentation/feed_inventory_screen.dart` & `add_edit_feed_item_screen.dart`):** Add, edit, view details, archive (with confirmation), search, category/low-stock/archived filters, low-stock & out-of-stock badges; supports Green fodder, Dry fodder, Silage, Concentrate, Wanda, Mineral mixture, and Custom feed; prevents duplicate active feed items via atomic `feedItemNames/{normalizedName}` reservations.
  - **Feed Purchases (`lib/features/feed/presentation/feed_purchase_screen.dart`):** Atomic stock increments using integer milli-units (`currentStockMilli`) and integer minor currency units (`unitPriceMinor`, `totalPriceMinor`, `paidAmountMinor`, `outstandingAmountMinor`), payment method, supplier, notes, dark-navy calculated unit cost & stock-after-purchase preview, and `financeCategory: 'feed_purchase'` for future Finance integration without duplicate expense documents.
  - **Daily Feed Consumption (`lib/features/feed/presentation/feed_consumption_screen.dart`):** Atomic stock decrements, strict negative-stock prevention, feeding sessions (`Morning`/`Afternoon`/`Evening`/`Other`), optional active animal reference (validated in Firestore rules) or target group, and live remaining-stock preview.
  - **Stock Adjustments (`lib/features/feed/presentation/feed_adjustment_screen.dart`):** Opening stock, Correction, Wastage, Spoilage, and Other adjustments with mandatory reason, direction enforcement, negative-stock blocking, and immutable audit trail (silent stock overwrites are blocked at both UI and Firestore rule levels).
  - **Feed History & Analytics (`lib/features/feed/presentation/feed_history_analytics_screen.dart`):** Purchase, consumption, and adjustment history with type, feed-item, and date-range filters; 7-day daily consumption chart; monthly consumption & purchase cost KPIs; feed-wise 30-day usage & cost breakdown; before/after stock audit trail.
  - **Main Dashboard & Navigation Integration:** Wired Dashboard `Feed` Quick Action and `More → Feed` to `/feed`; `FirestoreDashboardRepository` feeds real low-stock/out-of-stock alerts, recent feed activity, and monthly feed purchase costs (gracefully falling back to zeros until Phase 6 rules are deployed).
  - **Firestore Collection Design & Local Rules (`firestore.rules` — NOT DEPLOYED YET):** Farm-scoped `farms/{farmId}/feedItems/{itemId}`, `farms/{farmId}/feedItemNames/{normalizedName}`, and immutable `farms/{farmId}/feedTransactions/{txId}` restricted to verified Farm Owners (`isOwner(farmId)`), enforcing atomic stock-to-transaction consistency, non-negative stock, no transaction replay, no physical deletion, and cross-farm isolation.
- **Task B — Animal Species Emoji System (Photo Removal):**
  - Centralized species emoji mapping (`🐄 Cow`, `🐃 Buffalo`, `🐐 Goat`, `🐑 Sheep`, `🐪 Camel`, `🐾 Other` + safe fallback) in `lib/features/herd/presentation/animal_species_avatar.dart`.
  - Replaced all animal photos and removed all Add Photo / Camera / Gallery / Change Photo controls from `AddAnimalScreen`, `EditAnimalScreen`, `AnimalProfileScreen`, `AnimalHistoryScreen`, and `HerdScreen` (both list and card views).
  - Removed unused `lib/features/herd/data/local_animal_photo_store.dart`, `lib/features/herd/presentation/animal_photo_widgets.dart`, `animalPhotoStoreProvider`, `animalLocalPhotoProvider`, and unused `image_picker` / `path_provider` dependencies from `pubspec.yaml`. Existing local files and stored animal records (including `001`) were not deleted or modified.
- **Validation:**
  - `dart format`: Clean (0 changed).
  - `flutter analyze --no-pub lib test integration_test`: **0 issues**.
  - `flutter test --no-pub`: **57/57 passed** (includes new `test/phase6_feed_and_emoji_test.dart`).
  - Firestore Emulator security tests (`firestore_rules_test/rules.test.mjs`): **12/12 passed**.
  - Debug APK built cleanly: `build/app/outputs/flutter-apk/app-debug.apk`.
- **Software-rendered previews (12 PNGs):** `output/phase6-feed-emoji-review/` (`01-feed-dashboard.png` through `12-herd-listing-emoji.png`).
- **Pending:**
  1. Explicit user approval before deploying updated `firestore.rules` (Phase 6 `feedItems` / `feedItemNames` / `feedTransactions`) to `cattlefarm-3132`.
  2. Pixel 7 (`29011FDH200B9Z`) live on-device verification once connected.

---

# Previous checkpoint: Phase 5 Milk Management — Production Rules Deployed & Add Milk Saving Fixed (Pixel 7 Live Persistence Verification Ready)

Updated 2026-12-30. Investigated and resolved the Add Milk Firebase saving failure for the Farm Owner workflow.

- **Confirmed Root Cause:** Production Firestore security rules on `cattlefarm-3132` were still on Phase 4.2 (`tmp/firestore-rules-phase42-release-20261229.rules`), which did not include `farms/{farmId}/milkRecords/{recordId}`. All milk reads and writes fell through to the default deny rule (`match /{document=**} { allow read, write: if false; }`), returning `permission-denied`.
- **Fix & Security Deployment (`cattlefarm-3132`):**
  - Audited `FirestoreMilkRepository`, `MilkActions`, `AddMilkScreen`, `FirestoreDashboardRepository`, and `firestore.rules` end-to-end for Farm Owner create, read, edit (`FieldValue.delete()` for cleared optional fields), and audit-friendly soft delete (`status: 'deleted'`).
  - Confirmed the rules diff against Phase 4.2 contained strictly the reviewed Phase 5 `milkRecords` permissions (no unrelated changes, no unrestricted access, existing Animal/Herd rules intact).
  - Expanded `firestore_rules_test/rules.test.mjs` to cover `deleteField()` optional field clearing, male-animal edit rejection, unauthenticated/unverified denial, and post-soft-delete immutability.
  - All **11/11** Firestore emulator security tests passed.
  - Deployed ONLY `firestore:rules` via `firebase deploy --only firestore:rules --project cattlefarm-3132` (`+  cloud.firestore: rules file firestore.rules compiled successfully`, `+  firestore: released rules firestore.rules to cloud.firestore`, `+  Deploy complete!`).
  - Saved deployed snapshot to `tmp/firestore-rules-phase5-milk-release-20261230.rules`.
- **Validation:**
  - `dart format --output=none --set-exit-if-changed lib test integration_test`: Clean (79 files, 0 changed).
  - `flutter analyze --no-pub lib test integration_test`: **0 issues**.
  - `flutter test --no-pub`: **53/53 passed**.
  - Firestore Emulator security tests: **11/11 passed**.
  - Debug APK: `build/app/outputs/flutter-apk/app-debug.apk`.
- **Pending:**
  - Physical Pixel 7 (`29011FDH200B9Z`) was disconnected (`adb devices` empty), so live on-device milk creation, Dashboard/Records/History persistence, app restart, edit, and soft-delete verification are ready for immediate testing once the phone is connected (without altering existing animal `001`).

---

# Previous checkpoint: Phase 5 Complete — Milk Management Module Implemented (Awaiting Production Rules Deployment Approval & Pixel 7 Live Verification)

Updated 2026-12-29. Completes the entire Phase 5 Milk Management module integrated with Herd, Animal Profile, and Main Dashboard while preserving all nine approved outline icons, authentication, Spark free-plan compatibility, and existing farm/animal records.

- **Implemented:**
  - **Milk Dashboard (`lib/features/milk/presentation/milk_dashboard_screen.dart`):** Dark-navy production hero card (today's total, delta vs yesterday, morning, evening, producing animals), 3-column metrics strip (avg/animal, 7-day total, 30-day total), Last 7 days bar chart (honest 0s for missing dates), recent milk entries, empty/loading/error states, and `+ Add milk record` CTA.
  - **Add & Edit Milk Form (`lib/features/milk/presentation/add_milk_screen.dart`):** Searchable animal picker restricted to **active female** animals only, Morning/Evening/Other session selector, decimal-safe litres input stored as integer millilitres (`volumeMl`, rejecting zero/negative/invalid/>200 L), date picker blocking future dates, optional milking time and notes, duplicate-submit protection.
  - **Daily Milk Records (`lib/features/milk/presentation/milk_records_screen.dart`):** Date-preset & custom date-range filtering, session filtering, search by animal tag, chronological date grouping with daily totals, inline Edit, and confirmation-gated audit-friendly **soft deletion** (`status: 'deleted'`, `deletedBy`, `deletedAt`).
  - **Milk Analytics (`lib/features/milk/presentation/milk_analytics_screen.dart`):** Daily (7d), Weekly (4w), and Monthly (6m) bar charts, Morning vs Evening comparison bars, Animal-wise 30-day production leaderboard, and Best/Lowest/Avg insights.
  - **Animal Profile & Main Dashboard Integration:** Female-only Milk Production card on `AnimalProfileScreen` linking to `AnimalMilkHistoryScreen` (`/herd/animal/:animalId/milk`); `FirestoreDashboardRepository` feeds real today/morning/evening/7-day milk trends into Main Dashboard (gracefully falling back to zeros until Phase 5 rules are deployed); Dashboard `Add milk` Quick Action routes to `/milk/add`.
  - **Local Firestore Rules (`firestore.rules` — NOT DEPLOYED YET):** Adds farm-scoped `farms/{farmId}/milkRecords/{recordId}` enforcing active membership, active female animal existence, integer `volumeMl` (`1..200000`), immutable creation metadata, audit-friendly soft delete, and `allow delete: if false`.
- **Validation:** `dart format` clean, `flutter analyze --no-pub lib test integration_test` **0 issues**, `flutter test --no-pub` **53/53 passed**, Firestore Emulator security tests **11/11 passed**, `flutter build apk --debug` succeeded (`build/app/outputs/flutter-apk/app-debug.apk`).
- **Software-rendered previews:** `output/phase5-milk-review/` (`preview-milk-dashboard.png`, `preview-add-milk.png`, `preview-milk-animal-picker.png`, `preview-daily-milk-records.png`, `preview-milk-analytics.png`, `preview-animal-profile-milk.png`, `preview-animal-milk-history.png`).
- **Pending:**
  1. Explicit user approval before deploying updated `firestore.rules` (`milkRecords`) to `cattlefarm-3132`.
  2. Pixel 7 (`29011FDH200B9Z`) live on-device verification once connected.

---

# Previous checkpoint: Phase 4 Release — Rules Deployed & Automated Verification Complete (Pixel 7 Live Verification Pending Device Connection)

Updated 2026-12-29. Phase 4.2 Firestore security rules are audited, emulator-verified (10/10), and **deployed to `cattlefarm-3132`**. All 50 Flutter tests, `flutter analyze` (0 issues), `dart format`, and the debug APK build passed. **Full module completion is NOT yet declared** because Pixel 7 (`29011FDH200B9Z`) is currently disconnected (`adb devices` empty), leaving APK installation and live on-device edit/rename/history/lifecycle/photo verification pending.

- **Production Firestore Rules Deployed (`cattlefarm-3132`):**
  - Audited all 14 security criteria (verified email, active membership, owner/manager mutations, tenant isolation, immutable `createdBy`/`createdAt`/`schemaVersion`, atomic tag create/rename, append-only history, no animal/history deletion, date & financial bounds, Spark free plan, deny-by-default).
  - Timestamped rules snapshot saved to `tmp/firestore-rules-phase42-release-20261229.rules`.
  - Deployed ONLY `firestore:rules` via `firebase deploy --only firestore:rules --project cattlefarm-3132` (compiled and released cleanly).
- **Automated & Build Validation:**
  - `dart format --output=none --set-exit-if-changed lib test integration_test`: Clean (0 changed).
  - `flutter analyze --no-pub lib test integration_test`: **0 issues**.
  - `flutter test --no-pub`: **50/50 passed**.
  - Firestore Emulator security tests: **10/10 passed**.
  - Debug APK: `build/app/outputs/flutter-apk/app-debug.apk` built cleanly (43.8s).
- **Pending for Final Module Sign-Off:**
  - Reconnect Pixel 7 (`29011FDH200B9Z`), install `app-debug.apk` with `-r` (preserving app data and animal `001`), and complete live verification of Profile, Edit, Atomic Tag Rename, History, Lifecycle (on a separate test animal), and Local Photo persistence.

---

# Previous checkpoint: Phase 4 Complete — Full Animal / Herd Management Module (implementation & emulator verification)

Updated 2026-12-29. Completes the entire Animal / Herd Management module on top of Phase 4.1 while preserving all nine approved outline icons, Dashboard, navigation, authentication, and Firebase Spark free-plan compatibility.

- **Implemented:**
  - **Animal Profile (`lib/features/herd/presentation/animal_profile_screen.dart`):** Hero photo/placeholder banner, Tag Number primary identifier, species/breed/sex/DOB + calculated age, stall, health & lifecycle badges, reproductive status & lactation number (female only), milk teeth, sire/dam pedigree, notes, origin & purchase summary (date, price, paid, outstanding), recent Firestore activity preview, created/updated timestamps, pull-to-refresh, and loading/not-found/error states.
  - **Edit Animal (`lib/features/herd/presentation/edit_animal_screen.dart` & `add_animal_screen.dart`):** Prepopulates all existing fields and local photo, preserves emoji species dropdown, dynamic searchable breed dropdown, custom species/breed, date & financial validation, leading-zero tag support, confirmation dialog for significant changes, atomic tag renaming (`animals` + old tag delete + new tag reserve + `history` event), duplicate-submit guard, and returns to updated profile.
  - **Animal History & Activity Timeline (`lib/features/herd/presentation/animal_history_screen.dart` & `animal_history_event.dart`):** Firestore-backed append-only timeline (`farms/{farmId}/animals/{animalId}/history/{eventId}`) tracking registration, tag changes, species/breed changes, stall changes, health/reproductive status changes, purchase updates, lifecycle changes, and other profile edits; grouped chronologically (`Today` / `Earlier`) with category filter chips; never fabricates history for legacy pre-history records.
  - **Animal Lifecycle Management:** Supports `Active`, `Sold`, `Deceased`, and `Archived` with confirmation dialog + optional reason, recorded in history; no physical deletion by default; inactive animals do not inflate active-herd counts in Herd or Dashboard.
  - **Enhanced Herd Listing (`lib/features/herd/presentation/herd_screen.dart`):** Search by tag, filters for species, breed, sex, health status, lifecycle status (defaults to Active with All/Sold/Deceased/Archived toggle), and stall; sort by `Newest`, `Oldest`, `Tag number`, and `Species`; Clear all filters; List & Card views; tapping an animal opens Animal Profile.
  - **Device-Local Photo Management (`lib/features/herd/data/local_animal_photo_store.dart` & `animal_photo_widgets.dart`):** Gallery & camera selection (`image_picker` + `path_provider`), preview, replace, and remove, with explicit device-local limitation notice (Spark free plan — no Firebase Storage, no base64 in Firestore, no cross-device sync).
  - **Updated Firestore Security Rules (`firestore.rules` — LOCAL ONLY, NOT DEPLOYED YET):** Extends `animals`, `animalTags`, and adds append-only `animals/{animalId}/history/{eventId}` supporting profile reads, authorized owner/manager updates, atomic tag renames, and lifecycle updates while denying animal/history deletion, history mutation, and cross-farm access.
- **Validation:** `dart format` clean, `flutter analyze --no-pub lib test integration_test` **0 issues**, `flutter test --no-pub` **50/50 passed**, Firestore Emulator security tests **10/10 passed**, `flutter build apk --debug` succeeded (`build/app/outputs/flutter-apk/app-debug.apk`).
- **Software-rendered previews:** `output/phase4-complete-review/` (`preview-herd-listing.png`, `preview-herd-filters.png`, `preview-animal-profile.png`, `preview-edit-animal.png`, `preview-animal-history.png`).
- **Pending gates:**
  1. Explicit user approval before deploying updated `firestore.rules` to `cattlefarm-3132` (required for live animal edits, tag renames, lifecycle updates, and history writes/reads).
  2. Pixel 7 (`29011FDH200B9Z`) was disconnected (`adb devices` empty); physical-device verification is pending reconnection.

---

# Previous checkpoint: Phase 4, Checkpoint 4.1 — Herd Listing, Upgraded Add Animal UI, Validation & Firestore Rules Deployed

Updated 2026-12-28. Upgraded Add Animal UI, date/financial validation, and resolved the live Firestore permission error (`"You do not have access to this data."`).

- **Add Animal UI & Validation Upgrades:**
  - Replaced species chips with a single compact emoji dropdown (`🐄 Cow`, `🐃 Buffalo`, `🐐 Goat`, `🐑 Sheep`, `🐪 Camel`, `🐾 Other`) with conditional `Custom species` input when `Other` is selected.
  - Replaced breed text field and chips with a dynamic searchable breed dropdown tailored per species (Pakistani breeds + `Custom Breed` option), automatically resetting incompatible breeds on species change.
  - Removed `Animal Name` from the Add Animal form while preserving backward compatibility with legacy Firestore records; Tag Number (preserving leading zeros like `001`) is the primary UI identifier.
  - Simplified the photo row (`Add photo (optional)` — removed technical `"local placeholder used"` text) and compacted vertical spacing while keeping the sticky `Save animal` CTA.
  - Fixed critical date validation bug: DOB and purchase date cannot be in the future; purchase date cannot be earlier than DOB (enforced in date picker bounds, inline cross-revalidation, `CreateAnimalInput.validate()`, and `firestore.rules` with `"Purchase date cannot be earlier than the animal's date of birth."`).
  - Financial validation for `Purchased` origin: Purchase price, Paid amount, live auto-calculated Outstanding amount, rejecting negative/invalid/overpaid inputs and clearing stale purchase values when `Born on Farm` is selected.
- **Firebase Permission Error Root Cause & Fix:**
  - Confirmed root cause: live `cattlefarm-3132` was still running Phase 2 rules (which had no `animals` or `animalTags` matches and denied them via `match /{document=**}`).
  - Verified active project `cattlefarm-3132`, passed all **9/9** Firestore Emulator security tests (including `purchaseDate >= dateOfBirth`, `customSpecies`, atomic tag uniqueness, tenant isolation, and deny-by-default), and deployed ONLY `firestore:rules` (`firebase deploy --only firestore:rules --project cattlefarm-3132`).
- **Validation:** `dart format` clean, `flutter analyze --no-pub` **0 issues**, `flutter test --no-pub` **48/48 passed**, Firestore Emulator tests **9/9 passed**, `flutter build apk --debug` succeeded and installed/launched on physical Pixel 7 (`29011FDH200B9Z`). Live end-to-end animal creation on Pixel 7 is ready for user verification.
- **Software-rendered previews:** `output/phase4-herd-review/` (`preview-add-animal.png`, `preview-species-dropdown.png`, `preview-breed-dropdown.png`, `preview-date-validation.png`, `preview-herd-after-create.png`).

---

# Previous checkpoint: Phase 3.1 — Dashboard & Bottom Nav Outline Icons (approved & integrated)

Updated 2026-12-28. Targeted UI/UX enhancement on top of Phase 3 Dashboard and Navigation.

- **Replaced the four Dashboard Quick Action icons** with custom **3D realistic full-color transparent PNGs** (`256 × 256` RGBA, rendered at `42 × 42` with `FilterQuality.high` inside the unchanged `56 × 56` blue gradient tiles) under `assets/icons/quick_actions/` per user visual review preference:
  - `add_milk.png` (realistic brushed stainless-steel dairy milk can with lid, handles, and glossy milk drop)
  - `add_animal.png` (realistic 3D livestock group: Holstein dairy cow, dark water buffalo with sweeping curved horns, and farm goat — reflecting our multi-species farm model)
  - `feed_stock.png` (realistic woven burlap/jute vanda feed sack with wheat/pellet emblem + fresh green fodder grass bundle)
  - `veterinary_health.png` (realistic glossy white veterinary medical kit with red cross + brushed silver/charcoal stethoscope)
- *(Earlier white vector SVGs `add_milk.svg`, `add_animal.svg`, `feed_stock.svg`, `veterinary_health.svg` remain preserved in `assets/icons/quick_actions/`.)*
- **Dependency added:** `flutter_svg: ^2.0.17` (resolved `2.3.4`, kept to support the 25 previously recovered `assets/icons/*.svg`); all Firebase/Riverpod/GoRouter/GoogleSignIn versions preserved.
- **Unchanged:** Tile dimensions (`56 × 56`), blue gradient backgrounds (`#3B82F6` → `#2563EB`), shadows, labels, tap callbacks, bottom navigation, statistics, authentication, Firebase config, and Firestore security rules.
- **Validation:** `dart format` clean, `flutter analyze --no-pub` **0 issues**, `flutter test --no-pub` **42/42 passed** (including new Phase 3.1 3D PNG asset & narrow/scaled-layout regression test), `flutter build apk --debug` succeeded and installed on physical Pixel 7 (`29011FDH200B9Z`) with `Chaudhary farm` intact.
- **Visual review deliverables:** `output/dashboard-icon-review/` (`quick-action-icons-preview.png`, `after-dashboard-preview.png`, `before-dashboard.png`, `REPORT.md`).
- **Unresolved visual blocker:** Exact original Figma font remains pending/provisional (not modified in Phase 3.1).

---

# Previous checkpoint: Phase 3 — Dashboard and Navigation (awaiting approval)

Updated 2026-12-28. This section supersedes older checkpoint statuses below.

## Phase 2 completion & Firestore rules deployment (completed)
- **Updated species-agnostic `firestore.rules` deployed:** Verified active project `cattlefarm-3132`, backed up prior rules (`tmp/firestore-rules-backup-pre-species-agnostic.rules`), re-ran all **6/6** Firestore emulator security tests, and deployed ONLY `firestore:rules` (`firebase deploy --only firestore:rules --project cattlefarm-3132`). Spark free plan, verified-email enforcement, atomic owner bootstrap, active-member tenant isolation, and deny-by-default rules preserved.
- **Live existing farm detection & backward compatibility verified on Pixel 7:** Launching the latest debug APK on Pixel 7 (`29011FDH200B9Z`) automatically restored the user's verified session and existing live farm (`Chaudhary farm`) directly into the Main Dashboard without forcing re-setup.

## Phase 3: Dashboard and Navigation (implemented — awaiting visual & functional approval)
- **Implemented:**
  - `MainDashboardScreen` (`lib/features/dashboard/presentation/main_dashboard_screen.dart`) faithful to `10 Main Dashboard.pdf`: dynamic date + active farm header with farm-context bottom sheet, notification button, dark-navy `Today's milk` hero card with 7-day chart (`0 L` / honest empty-state baseline for new farms), 3-column summary tiles (`Total animals`, `Lactating`, `Healthy` — never substituting `estimatedAnimalCount` for registered count), `Income / Expenses` card, 4 blue gradient Quick Action tiles (`Add milk`, `Add animal`, `Feed`, `Health`), `Alerts and upcoming` card, `Recent activity` card, pull-to-refresh, loading skeleton, and recoverable error/retry state.
  - Persistent 5-tab `AppNavigationShell` (`Home`, `Herd`, `Milk`, `Finance`, `More`) via GoRouter `StatefulShellRoute.indexedStack`, `MoreMenuScreen` (`S19 More Menu` with Sign out), and branded `ModulePlaceholderScreen` shells for future phases (`Herd` notes multi-species support: Cow, Buffalo, Goat, Sheep, Camel, Other).
  - `FirestoreDashboardRepository` reads the authorized `farms/{farmId}` document from Firestore and returns honest zero operational metrics without deploying additional security rules or faking production statistics.
- **Validation:** `dart format` clean, `flutter analyze --no-pub` **0 issues**, `flutter test --no-pub` **41/41 passed** (includes 4 new Phase 3 Dashboard/Navigation tests), Firestore Emulator security tests **6/6 passed**, `flutter build apk --debug` succeeded and installed on Pixel 7 (`build/app/outputs/flutter-apk/app-debug.apk`).
- **Visual comparison:** Clean side-by-side comparison generated at `output/auth-review/comparison-dashboard-preview.png` (and `output/auth-review/index.html`). Live Pixel 7 launch confirmed `Chaudhary farm` restoration into the Main Dashboard (a floating PiP video overlay was present during capture, so that frame was excluded from clean visual-acceptance comparisons).
- **Unresolved visual blocker:** Exact original Figma font remains pending; platform font stays explicitly provisional.
- **Next gate:** Awaiting explicit user visual and functional approval of Phase 3 before starting the next phase (no Animal, Milk, Feed, Finance, Reproduction, Health, or Weight modules implemented yet; no additional Firestore rules deployed).

---

# Previous checkpoint: Phase 2 Checkpoint 2 — Authentication & Farm Setup

Updated 2026-12-27. This section supersedes older checkpoint statuses below.

## Phase 2 Checkpoint 1 sign-off (completed)
- **Live Email/Password login:** User-confirmed successful on physical Pixel 7 (`29011FDH200B9Z`); navigated to Project Foundation.
- **Live Google Sign-In:** User-confirmed successful on physical Pixel 7; navigated to Project Foundation.
- **On-device Firebase runtime probe:** `integration_test/firebase_initialization_test.dart` passed on Pixel 7 (Firebase identity, Auth stream, Auth backend reachability, Firestore `permission-denied` under deny-all rules, Google Sign-In SDK). An earlier intermittent failure on the Auth HTTP probe was diagnosed as transient Wi-Fi latency/packet loss (`584–1106 ms` RTT, `33%` packet loss, link-local-only IPv6); workstation verification confirmed HTTP 200 with matching project number (`cattlefarm-3132`).
- **Clean Pixel 7 screenshots captured:** Welcome (`device-welcome.png`), Login (`device-login.png`), Flutter Splash (`device-splash-flutter.png`), and Android 12+ launch splash (`device-splash.png`), plus Figma-vs-Pixel 7 comparisons.

## Phase 2 Checkpoint 2 (updated — species-agnostic Farm Setup; awaiting modified rules deployment & Checkpoint 2 approval)
- **Live Farm Creation on Pixel 7:** **User-confirmed successful** after deploying the initial Phase 2 Checkpoint 2 `firestore.rules` to `cattlefarm-3132`. Existing farm record is preserved untouched.
- **Approved deviation from `08 Farm Setup.pdf` (completed):** Removed farm-level animal type selection (`Cows`, `Buffaloes`, `Both`, `Animals you keep` heading, pills, and mandatory requirement) from `FarmSetupScreen`, `Farm`, `CreateFarmInput`, `FirestoreFarmRepository`, `DashboardPlaceholderScreen`, and `firestore.rules`. A farm is no longer restricted to specific species.
- **Future multi-species requirement recorded (Phase 5 Animal Management):** Individual animal records will store species with default options `Cow`, `Buffalo`, `Goat`, `Sheep`, `Camel`, and `Other` (coexisting freely in the same farm, driving species-specific breeds/fields); actual animal counts will be derived from registered animal records while `estimatedAnimalCount` remains an optional initial estimate.
- **Backward compatibility preserved:** `Farm.fromMap` and updated `firestore.rules` cleanly support both existing farm records containing legacy `speciesKept` and new farms without `speciesKept`.
- **Modified `firestore.rules` (NOT yet deployed):** Updated locally so `speciesKept` is optional on farm creation while preserving all security invariants. Verified **6/6 tests passing** in the local Firestore Emulator (`firestore_rules_test/rules.test.mjs`). **Explicit user approval is required before deploying the modified `firestore.rules` to `cattlefarm-3132`.**
- **Automated validation:** `dart format` clean, `flutter analyze --no-pub` **0 issues**, `flutter test --no-pub` **37/37 passed** (including species-agnostic Farm Setup and legacy `speciesKept` backward-compatibility tests), `flutter build apk --debug` succeeded and installed on Pixel 7 (`build/app/outputs/flutter-apk/app-debug.apk`).
- **Updated visual comparison:** `output/auth-review/comparison-farm-setup-preview.png` (side-by-side original `08 Farm Setup.pdf` vs updated species-agnostic Farm Setup) plus `device-splash-loading.png`.
- **Unresolved visual blocker:** Exact original Figma font remains pending (all 89 local PDFs use unnamed Type 3 glyphs; connected Figma MCP account `umtsufian846@gmail.com` received file-access denial on `yP2ngTs3qiDffVouo1rXKL`). Platform font remains explicitly provisional.
- **Next gates (explicit user approval required):**
  1. Approve deploying the updated species-agnostic `firestore.rules` to `cattlefarm-3132` (required for creating new farms without `speciesKept` in live Firestore).
  2. Approve Phase 2 Checkpoint 2 before starting **Phase 3: Dashboard and Navigation**.

---

# Previous checkpoint: authentication UI correction and email verification

Updated 2026-12-27. This section supersedes the older checkpoint statuses below. The user explicitly authorized correction of Splash, Welcome, Login, email verification and auth routing. Implementation completed; **visual acceptance and live end-to-end authentication remain pending**.

- Original transparent mascot and 25 vector icons recovered; official Google mark added. Exact Figma font remains missing.
- Dedicated email verification flow and routing replace the Login blocker. Verified users retain the foundation placeholder with logout. No farm/database flow added.
- Analysis clean; 30 automated tests passed; debug APK built. Verification build installed and launched on Pixel 7; restored unverified session correctly gated.
- Live link completion, controlled resend, fresh email/password login, Google selection/cancellation/persistence, and clean device comparisons require user interaction. Device testing paused while other apps/floating video overlapped the app.
- Firebase configuration, Spark plan, deny-all rules and dependency versions preserved. Fresh read-only runtime rules probe is pending; earlier verified enforcement is historical evidence.
- Detailed evidence, modified files, differences and blockers: [review report](output/auth-review/REPORT.md). [Side-by-side software previews](output/auth-review/index.html). [Asset exports](output/auth-review/ASSET_EXPORT_CHECKLIST.md).
- APK: `build/app/outputs/flutter-apk/app-debug.apk`. Further Phase 2 screens remain blocked on personal approval.

---

## Historical status (superseded where inconsistent)

# Project status — Phase 2 authentication checkpoint 1

Updated 2026-12-27. Phase 1 foundation and Firebase configuration are approved. Phase 2 is authorized, but implementation is limited to the first review checkpoint: Splash, Welcome and Login. Analysis and automated tests pass and a debug APK builds. The Pixel 7 disconnected before this checkpoint's requested install/launch and integration test, so device review is **Blocked pending reconnection**. No registration, recovery, verification, farm setup or later-module UI has been implemented.

## Current completed work

| Task | Evidence and boundary |
| --- | --- |
| Android build repair | All 17 unit/widget tests passed during approved build repair. Final runtime-test source analysis is clean; normal `lib/main.dart` debug APK rebuilt after integration testing. Google Services 4.4.4, AGP 8.11.1, Kotlin 2.2.20 and Gradle 8.14 retained. See BUILD_REPAIR_REPORT.md. |
| ADB / normal application execution | Earlier Phase 1 launch was verified on Pixel 7. For Phase 2 checkpoint 1, Flutter and ADB no longer detected a connected device; latest debug APK has not been installed/launched for visual review. |
| Firebase initialization | Original on-device integration test passed. Runtime project and Firebase app IDs match constants, and the foundation reaches `firebase-ready`. |
| Identity | Project `cattlefarm-3132`; Android application ID `com.example.cattle_farm`. Remote Android registration is ACTIVE and matches local package/Firebase app ID. Correct JSON filename is present. |
| Firebase Authentication SDK and service | Auth object is bound to the expected app, native auth-state stream emits on-device. Auth project-config HTTP endpoint returned 200 with matching project number from both workstation and Pixel 7. No account creation/sign-in performed. |
| Live Auth provider settings | Email auth enabled (email/password plus optional email-link mode); Google enabled and its web client matches the JSON. Phone and anonymous providers disabled. |
| Google Sign-In SDK and config | Refreshed `android/app/google-services.json` matches project/package and contains an Android OAuth client whose package and certificate hash match the Gradle debug SHA-1; web OAuth client is also present. Google Sign-In initialized on Pixel 7. No real account sign-in was attempted. |
| Registered fingerprints | Firebase Console project settings showed both existing debug SHA-1 and SHA-256 registered for `com.example.cattle_farm`. `gradlew signingReport` independently matched both fingerprints. |
| Firestore SDK | Bound on Pixel 7 to the expected Firebase project and `(default)` database. |
| Firestore live configuration | Database exists: `(default)`, `asia-south1`, FIRESTORE_NATIVE, STANDARD, free-tier eligible. No custom composite indexes or field overrides. |
| Deployed Firestore rules and device enforcement | Rules remain blanket `allow read, write: if false;`. `flutter test integration_test/firebase_initialization_test.dart -d 29011FDH200B9Z` received `permission-denied` from a server-only read probe on Pixel 7. No rules deployed or modified. |
| Prior Phase 1 debug launch | Passed on Pixel 7. The Phase 2 checkpoint 1 debug build passed, but its launch is pending device reconnection (see Device acceptance). |
| Automated authentication tests | `flutter test` passed all 22 unit/widget tests, including startup/login navigation, email and Google action wiring, unverified/verified routing and password visibility. Repository/action behavior tests use fakes and do not prove live account authentication. |
| Email action-page choice | User approved Firebase-hosted email verification and password-reset action pages initially; custom deep-link handling is deferred. |
| Billing | Cloud Billing read confirms `billingEnabled: false`. No billing changes. |
| Existing foundation and design reference | Theme/shared controls, Riverpod, router shell, Firebase/auth repository and tests exist. Splash, Welcome and Login are now implemented for checkpoint 1; registration, recovery/verification, farm UI and other modules remain unimplemented. The 89 supplied Figma PDFs and inventories remain the design reference. |

## Phase 2 — checkpoint 1

| Work | Status / evidence |
|---|---|
| Design references | Screens 01–09 and both component sheets were reviewed against the existing inventory and PDF extraction/renders. Existing colors, text hierarchy, spacing and shared field/button patterns were reused; email replaces the mobile number in Login and a Google action is added as requested. |
| Splash, Welcome, Login | Implemented under `lib/features/auth/presentation/`. Splash routes based on Firebase/session readiness; signed-out users reach Welcome and can open Login. Signed-in verified users reach the temporary foundation placeholder; signed-in unverified users are kept at Login with a verification-required notice. Farm existence is not checked yet. |
| Firebase login actions | Email/password and Google buttons call existing Riverpod `AuthActions`/repository. Email validation, password visibility, pending/disabled submit state and allowlisted error display are wired. Credentials remain in device text fields and are not logged or requested in chat. |
| Design asset limitation | Original mascot illustration, standalone Google brand mark and licensed font are not available. No substitute art/font was introduced; the mascot area is intentionally blank, and Google is an outlined text action without a fabricated brand mark. This is a known visual-review gap, not a finished asset handoff. |
| Analysis and tests | `flutter analyze` passed with no issues. `flutter test` passed all 22 tests. `flutter build apk --debug` passed. |
| Device acceptance | Integration test and normal-app launch were attempted but could not start because Pixel 7 was disconnected and ADB listed no devices. No live credentials/accounts were used. Reconnect Pixel 7, then rerun the device integration test and install the normal app for review. |

## Current pending and blocked work

| Task | Status | Next action |
| --- | --- | --- |
| Live authentication | Pending | After device reconnection and user visual approval, test real email/password and Google login/cancellation directly on Pixel 7 with user-entered authorized test credentials. Registration, email verification, password reset and logout UI are later checkpoints; no credentials/accounts/emails were used in checkpoint 1. |
| Pixel 7 checkpoint review | Blocked by device disconnection | Reconnect the authorized Pixel 7, run `flutter test integration_test/firebase_initialization_test.dart -d <device-id>`, then install `lib/main.dart` and present Welcome/Login for user review. |
| Remaining Phase 2 screens and farm flow | Pending user approval | Do not implement registration, recovery, verification, farm setup, Firestore writes/rules or remaining Phase 2 work until the user approves this checkpoint. |
| OAuth consent / test-user eligibility | Pending | Confirm support email, audience/publishing state and test-user access where applicable in Google Auth Platform. These were not established by the APIs inspected. |
| Email-link option | Pending decision | Live `passwordRequired: false` allows both email/password and email-link sign-in. Email-link UI is outside current scope; confirm whether to retain this option. Firebase-hosted verification/reset pages are the approved initial choice. |
| Farm reads/writes and scoped authorization | Pending Phase 2 | Current deny-all rules intentionally block access. Implement and Emulator-test verified-email, ownership and membership rules; deploy only after separate approval. Never use open/test-mode rules. |
| Production signing | Pending before release | Release currently uses debug signing. Establish release/upload and Play app-signing identities; register their SHA fingerprints before shipping. Preserve current application ID unless separately approved. |
| Original design assets and adaptations | Blocked / pending | Original font/licensing, mascot/icon exports and editable Figma source remain unavailable per prior audit. Approve email/Google adaptations before UI work. |
| Previous credential-exposure remediation | Pending owner confirmation | Earlier audit recorded CLI credential exposure; confirm that session was revoked/refreshed. No credential values reproduced here. Current audit prints allowlisted results only. |
| Phase 2 checkpoint 1 gate | In progress | Build, analysis and automated tests pass; device launch/review is blocked by disconnection. Await Pixel 7 reconnection and explicit user approval before the next checkpoint. |

## Completed Console and configuration actions

The existing Android app's Firebase settings showed both debug fingerprints registered; both also match `gradlew signingReport`.

The user-provided refreshed `google-services .json` was validated without displaying its API key or client IDs, then copied to `android/app/google-services.json`. The destination's project ID is `cattlefarm-3132`; its Android OAuth client matches package `com.example.cattle_farm` and the debug SHA-1 from the signing report. The SHA-256 registration is independently visible in Firebase Console.

Keep Firestore deny-all rules until reviewed scoped rules are ready. No database creation, billing change, or rules deployment is needed.

SHA-1 is required for Android Google Sign-In mapping; SHA-256 does not replace it. Register SHA-256 for Android identity/App Check and later release needs as applicable. See [Firebase Google Sign-In setup](https://firebase.google.com/docs/auth/android/google-signin) and [email configuration semantics](https://docs.cloud.google.com/identity-platform/docs/reference/rest/v2/Config#Email).

## Current evidence

The current device integration run passed Firebase identity/Auth-state checks, Auth backend reachability, Firestore binding and server-side `permission-denied`, and Google SDK initialization. It deliberately did not authenticate an account or write Firestore data.

No Gradle/dependency versions, Firebase identity, billing, security rules or business data changed. Phase 2 work is limited to the three authorized screens; the rest of Phase 2 is not started. Live authentication and visual acceptance remain pending.

---

# Historical audit — 2026-12-26 (superseded by current status above)

Audit date: 2026-12-26. Workspace: `D:\Cattle farm`. Local audit and planning documents: **Completed**. Remote Firebase verification: **Blocked**. Application implementation: **Pending** approval.

## Verified baseline

| Task / area | Status | Evidence and consequence |
|---|---|---|
| Existing project inspection | Completed | Existing Flutter project retained; `lib/main.dart` is the Flutter counter demo and `test/widget_test.dart` tests that counter. |
| SDK availability | Completed | `flutter --version`: Flutter 3.41.4 stable, Dart 3.11.1, DevTools 2.54.1. SDK directory name mentions 3.38.6 but installed version is 3.41.4. |
| Prior Android run | Completed | User-reported; no fresh Android build/device run performed during this audit. |
| Firebase project/provider setup | Completed | User-reported Spark project, Android registration, Email/Password and Google providers; remote provider/billing state not independently verified. |
| Dependency inspection | Completed | Flutter, cupertino_icons 1.0.9, flutter_test and flutter_lints 6.0.0 only. Dart constraint `^3.11.1`. |
| Android configuration inspection | Completed | Kotlin DSL; AGP 8.11.1, Kotlin 2.2.20, Gradle 8.14, Java source/target 17. min/compile/target SDK values inherited from Flutter. Java on PATH is JDK 21; actual Gradle-selected runtime not independently tested. |
| Local Firebase JSON inspection | Completed | JSON exists as `android/app/google-services .json` (extra space). Project `cattlefarm-3132`; Android app ID `1:524695709969:android:776d3c127c114fc2acc4b0`; package `com.example.cattle_farm` matches Gradle. |
| Correct Firebase filename/integration | Pending | Required filename `google-services.json` absent. Google Services plugin absent from settings/app Gradle plugins. No firebase_core/firebase_auth, initialization or firebase_options.dart. Missing options file alone is not proof of failure; an explicit supported initialization path is needed. |
| Firebase services in Dart | Pending | No Riverpod, GoRouter, Firestore, Google Sign-In, local notifications or authentication screens/providers. |
| Android network permission | Pending | Main manifest lacks INTERNET; debug/profile manifests supply it for development. Verify merged release manifest after dependencies are integrated; ensure release network access. |
| Release identity/signing | Pending | Current application ID is `com.example.cattle_farm`; release uses debug signing. Confirm intended identity before changing registration; production signing not configured. |
| Debug fingerprints | Completed | Extracted from existing local Android debug certificate; see below. No key created or changed. |
| Registered Firebase fingerprints | Blocked | Read-only CLI request to list hashes returned HTTP 403 PERMISSION_DENIED. Cannot establish presence/absence of registered SHA-1 or SHA-256. |
| Google OAuth inspection | Completed | Local JSON has web client type 3, but no Android client type 1/certificate mapping. This is incomplete local evidence, not proof that the cloud client is absent. |
| Latest Firebase config/provider/OAuth console checks | Blocked | Need project-authorized read access or owner-provided current config/settings. Do not assume this file is the latest. |
| Firestore availability/rules/indexes/region | Blocked | No local firebase.json, .firebaserc, firestore.rules or firestore.indexes.json. Live state unavailable; absence locally does not establish absence remotely. |
| Local instruction files | Completed | No applicable AGENTS.md found in workspace or drive-root ancestry. |
| Source control inspection | Completed | `git status` reports this directory is not a Git repository. Version control setup is Pending approval; no repository was initialized. |
| Figma package discovery | Completed | Newly supplied `Figma/` contains 89 PDFs: filenames 01–66, S01–S21 and two component sheets. |
| Figma visual/content review | Completed | Text extracted and all 89 rendered pages visually inspected; both component sheets additionally inspected at full size. No screens were implemented. |
| Complete screen inventory | Completed | SCREEN_INVENTORY.md lists all 66 screens, 21 states and two component sheets, with phase mapping, observed behaviors and future design gaps. |
| Asset/component inventory | Completed | ASSET_INVENTORY.md records observed colors, reusable widgets, missing original asset exports/font identity, and source anomalies. Supplying missing production assets is Blocked. |
| Five requested documentation files | Completed | DEVELOPMENT_PLAN.md, SCREEN_INVENTORY.md, PROJECT_STATUS.md, DATABASE_SCHEMA.md and ASSET_INVENTORY.md created. |
| Database/security proposal | Completed | DATABASE_SCHEMA.md prepared; rules implementation, Emulator verification and deployment are Pending. |
| Phased roadmap | Completed | DEVELOPMENT_PLAN.md prepared for approval. |
| Flutter static analysis | Completed | `flutter analyze --no-pub`: no issues found, 106.2 seconds, 2026-12-26. Existing resolved dependencies reused; no package upgrade. |
| Existing test | Completed | `flutter test --no-pub`: 1 counter widget test passed. This does not validate any future farm or Firebase feature. |
| Android auth/integration/rules tests | Pending | Service packages and feature implementation not present. No production readiness claim. |

## Local signing fingerprints

Existing debug certificate alias: `androiddebugkey`.

```text
SHA-1:   6F:D9:EA:2A:25:32:8B:19:E9:2D:7F:2F:2C:E4:3B:22:24:78:98:C1
SHA-256: 4E:D9:F4:C9:4C:31:0E:54:F5:D2:C9:74:EB:11:EC:10:3A:85:E9:EA:29:30:06:C7:45:8C:D0:8F:D4:6C:9C:2F
```

**Blocked:** compare these with the registered Android app's Firebase project settings. Also verify release/upload and Google Play app-signing certificate identities before shipping. A local certificate fingerprint does not prove remote registration. JSON cannot establish SHA-256 registration or current OAuth consent/publishing status.

**Pending:** after access is available, confirm provider enablement, Android OAuth package+SHA mapping, web client, consent/support email and any test-user restrictions; compare fresh downloaded config to the existing app. Google Sign-In requires correct signing configuration and an updated config: [Firebase Android Google sign-in](https://firebase.google.com/docs/auth/android/google-signin), [Flutter federated authentication](https://firebase.google.com/docs/auth/flutter/federated-auth).

## Audit tooling and limitations

The initial sandboxed Flutter command produced no output; checks succeeded when run with SDK-cache access. Firebase CLI metadata reads also required access to its local config store; the cloud fingerprint request then failed with authorization error. No Firebase settings were modified.

The `firebase login:list --json` diagnostic unexpectedly included credential material in tool output. Those values are not copied into any documentation. **Pending remediation:** revoke/refresh that CLI session through Firebase/Google account controls and reauthenticate before further CLI use. Treat the diagnostic transcript as sensitive.

PDF inspection tooling was isolated under `tmp/`; it was not a Flutter dependency. Text extraction used pypdf and rendering used PDFium because Poppler was unavailable. A slower renderer package also finished installing but was not used for the review. The stalled initial Flutter command was stopped after successful replacement checks completed. Temporary package installations were removed after review; reference renders and extraction metadata remain under `tmp/pdfs/`. Generated analysis/build caches are audit artifacts. Only the five requested root Markdown documents are intended project deliverables. The existing app code, manifests, Gradle configuration and Firebase JSON remain unchanged. Hash checks confirmed pubspec.yaml, pubspec.lock, main.dart and both inspected Gradle plugin files stayed unchanged through documentation creation. The audit-created Firebase debug log was removed to avoid retaining sensitive diagnostics.

## Design audit findings

**Completed:** confirmed all 89 supplied files/pages, main-screen navigation, mobile-auth adaptation points, extensive animal/milk/feed coverage, and partial finance/reproduction/health coverage. **Pending:** approve new designs for full future modules and missing states. **Blocked:** original font identification and standalone brand/icon/photo assets until supplied or recovered with approval. **Pending:** clarify S21 black-row rendering, component-sheet overlap, stale sample totals, partial payment input and posted-record correction flows. See the two inventories for the complete evidence and task lists.

## Next gate

**Pending:** review and approve the proposed architecture, email-flow adaptations and phase 1 scope. **Blocked:** remote configuration verification until appropriate project access/current settings are available. Future module designs and missing original assets must be approved/supplied before their implementation. No implementation or deployment has begun.
