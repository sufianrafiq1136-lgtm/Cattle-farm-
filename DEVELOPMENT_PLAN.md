# Active delivery gate - Phase 3.1: Dashboard Quick Action Icon Enhancement

Updated 2026-12-28. Completed targeted replacement of the four Dashboard Quick Action icons with coordinated `64 × 64` custom white vector SVGs (`assets/icons/quick_actions/{add_milk,add_animal,feed_stock,veterinary_health}.svg`) rendered via `flutter_svg: ^2.0.17` (resolved `2.3.4`).

- **Validation:** `flutter analyze` **0 issues**, `flutter test` **42/42 passed**, debug APK built and verified live on physical Pixel 7 (`29011FDH200B9Z`) with `Chaudhary farm` preserved. Before-and-after Pixel 7 captures and report live in `output/dashboard-icon-review/`.
- **Boundary:** No Dashboard redesign, no Firestore rule changes, and no Animal/Milk/Feed/Finance/Health/Weight modules implemented. Awaiting explicit user visual approval before starting the next phase.

---

# Previous gate - Phase 3: Dashboard and Navigation

Updated 2026-12-28. Phase 2 is complete (updated species-agnostic `firestore.rules` tested **6/6** and deployed to `cattlefarm-3132`; existing live farm restoration verified on Pixel 7). Phase 3 Dashboard and Navigation is implemented and awaiting user visual and functional approval.

- **Implemented:** `MainDashboardScreen` (`10 Main Dashboard`), 5-tab `AppNavigationShell` (`Home`, `Herd`, `Milk`, `Finance`, `More`), `MoreMenuScreen` (`S19 More Menu` with Sign out), future module shells (`ModulePlaceholderScreen`), and real Firestore-backed `FirestoreDashboardRepository` (honest zero metrics and empty states for newly created farms; never displays `estimatedAnimalCount` as registered animal count; zero fake production statistics).
- **Validation:** `flutter analyze` **0 issues**, `flutter test` **41/41 passed**, Firestore Emulator security rules **6/6 passed**, debug APK built and installed on Pixel 7.
- **Boundary:** No Animal, Milk, Feed, Finance, Reproduction, Health, or Weight Management modules implemented; no additional Firestore security rules deployed. Awaiting explicit user approval before starting the next phase.

---

# Historical gate - Phase 2 Checkpoint 2 (Authentication & Species-Agnostic Farm Setup)

Updated 2026-12-28. Phase 2 Checkpoint 1 live Email/Password and Google Sign-In and live Farm Creation on Pixel 7 are user-confirmed successful.

- **Approved design deviation (Farm Setup):** Farm-level animal species restriction (`Cows`/`Buffaloes`/`Both`) has been removed from Farm Setup, domain models, repository, and local `firestore.rules` while preserving full backward compatibility with existing farm records containing `speciesKept`.
- **Future Animal Management (Phase 5) requirement:** Individual animal records must support multi-species coexistence within the same farm with default species options **Cow, Buffalo, Goat, Sheep, Camel, Other**; species-specific breeds and fields are determined by the selected animal species, and actual animal counts are derived from registered animal records (`estimatedAnimalCount` on farms is an optional onboarding estimate only).
- **Automated & emulator checks:** `flutter analyze` clean (0 issues), `flutter test` **37/37 passed**, local Firestore Emulator security rules **6/6 passed**, debug APK rebuilt and installed on Pixel 7.
- **Blocked / awaiting explicit approval:** (1) Approval to deploy the updated species-agnostic `firestore.rules` to `cattlefarm-3132`; (2) Exact original Figma font family/files; (3) Explicit approval of Phase 2 Checkpoint 2 before starting **Phase 3: Dashboard and Navigation**.

---

# Historical gate - authentication correction

Updated 2026-12-27. The latest user handover authorizes Splash/Welcome/Login correction, email verification, auth-aware routing and live authentication testing. These instructions supersede prior scope exclusions below.

Implementation and automated checks are complete (30 tests, clean analysis, debug build). Remaining work is controlled device acceptance: clean captures and comparisons, hosted verification-link completion/resend, fresh email/password login, Google selection/cancel/persistence/logout/switching, and a read-only Firebase/rules runtime probe. Obtain the exact original font/export confirmations. See [current report](output/auth-review/REPORT.md).

Do not implement registration, recovery, farm setup or later modules until the user personally approves visual quality and authentication functionality. Firebase-hosted verification pages remain the chosen flow. Keep Spark, existing dependencies/configuration and deny-all Firestore rules.

---

## Historical roadmap and proposals

# Development plan

Updated 2026-12-27. Phase 1 foundation/Firebase configuration are approved and Phase 2 is authorized. The active checkpoint is limited to Splash, Welcome and Login. Its Flutter analysis, automated tests and debug build pass; Pixel 7 review is blocked until the device reconnects. Do not proceed to remaining Phase 2 screens or farm setup until the user reviews and approves this checkpoint. Existing working Gradle versions and dependencies are retained.

## Current gate and requested next scope

Phase 2 is **Authentication and Farm Setup**, combining the authentication and farm-setup work previously separated in the original roadmap. The user authorized implementation, with a mandatory review gate after Splash, Welcome and Login before the remaining screens or farm flow.

Current checkpoint: reconnect Pixel 7, run the updated Firebase/login integration test, install the normal app, and allow visual review and user-entered authentication testing. Live auth remains unverified. Remaining checkpoints include registration/verification/recovery, auth-aware routing and farm setup. Firestore rules stay deny-all; any scoped rules require emulator validation and separate deployment approval. No new Firebase project, billing upgrade, dependency upgrade or open Firestore rules are required.

Design inputs are supplied screens 01–09 (startup, welcome, login, registration, recovery/verification/reset, setup and farm selection) and both component sheets. Checkpoint 1 implements only Splash, Welcome and Login. Firebase-hosted email verification/reset pages are the approved initial choice; custom deep-link handling can be considered later. Original font, mascot and Google brand assets remain visual-fidelity dependencies; no substitute was silently added.

Current Firestore is a STANDARD native `(default)` database in `asia-south1`, with deny-all rules and no custom indexes. Later farm setup must include atomic farm/owner creation, idempotent retry, membership checks and scoped rules tested in Emulator before any separately approved deployment. Existing mock tests do not prove these future data flows.

## Status vocabulary

- **Completed**: inspected, delivered, or explicitly reported completed; evidence distinguishes these cases.
- **Pending**: planned work not started.
- **In Progress**: work started but not finished.
- **Blocked**: cannot complete without the stated prerequisite.

## Proposed architecture — Pending approval

Retain this Flutter project, Android application registration, and current application ID until the registered production identity is confirmed. Use feature-based folders with presentation, application, domain, and data responsibilities. Start with only the layers a feature actually needs; avoid generic base repositories and code generation without a demonstrated benefit.

```text
lib/
  main.dart                      Firebase initialization and bootstrap
  app/                           App widget, router, startup/session gate
  core/
    theme/                       Verified design tokens and ThemeExtensions
    widgets/                     Shared design components
    errors/                      Typed failures and user-facing error mapping
    validation/                  Shared input validation
    services/                    Clock and local notification adapters
  features/
    auth/ farms/ dashboard/ animals/ milk/ feed/
    finance/ reproduction/ health/ weight/ notifications/ reports/ settings/
      presentation/              Screens and feature widgets
      application/               Riverpod controllers and use cases
      domain/                    Typed models and business rules
      data/                      Firebase repository implementations
```

Riverpod owns dependency injection and asynchronous state. Repositories accept the active farm ID explicitly. GoRouter redirects from a single session/farm gate; no widget should independently decide whether a user has completed setup. Dispose farm-specific listeners and providers on farm changes or logout. Never trust route parameters as authorization.

## Dependency plan — Pending

Current locked service packages are firebase_core 4.15.2, firebase_auth 6.7.1, cloud_firestore 6.10.2, flutter_riverpod 3.3.2, go_router 17.5.0 and google_sign_in 7.2.0, plus the integration_test SDK. Existing Flutter/cupertino/test/lint packages remain. These versions built successfully with the retained Gradle toolchain; do not change them without a demonstrated requirement. The following table remains a scope reference, not an instruction to reinstall installed packages.

| Phase | Proposed packages | Rationale / gate |
|---|---|---|
| Foundation | flutter_riverpod, go_router | Requested state and navigation stack; select compatible stable versions and commit lockfile |
| Authentication | firebase_core, firebase_auth, google_sign_in | Initialize existing Firebase project and implement email/Google auth |
| Farm setup | cloud_firestore | Farm-scoped persistent data |
| Design assets | flutter_svg only if required by supplied exports | Do not introduce an icon library to substitute missing original assets |
| Reminders | flutter_local_notifications, timezone; device timezone adapter if needed | Local scheduling and timezone/DST handling |
| Testing | integration_test SDK; Firebase Emulator rules test tooling | Real authorization, navigation and business invariant tests |

Do not add Firebase Storage, Cloud Functions, SMS authentication, analytics, large charting libraries, or a second local database by default. Confirm SDK/platform requirements for each selected package at its phase. Current Google Sign-In documentation uses the 7.x initialization/authentication model; do not paste older 6.x samples. See [package documentation](https://pub.dev/packages/google_sign_in). Local notification Android requirements must be checked against the selected version: [package documentation](https://pub.dev/packages/flutter_local_notifications).

## Authentication and routing — Pending

1. Startup waits for Firebase initialization and the first auth event. Show recoverable initialization failures.
2. Signed-out users reach welcome/login. Support Google cancellation, provider errors, offline failure, email registration/login, password visibility, and duplicate submissions.
3. Email/password registration sends a verification email. Replace SMS OTP entry with an email verification status screen retaining approved layout tokens; provide resend cooldown, change-email/restart path, and sign out. Do not simulate email verification using a six-digit SMS field.
4. On return/resume or explicit refresh, reload the user and refresh the ID token before evaluating `email_verified`. An authenticated but unverified user cannot access farm records under proposed rules.
5. Forgot password sends an email and displays a neutral confirmation regardless of account existence. Use Firebase's hosted password-reset action initially; an in-app reset screen requires validated action-code handling and an approved link flow.
6. A verified user loads their private profile and validates the selected farm membership. No membership leads to first-time setup; one existing farm leads to dashboard; multiple farms use the designed selection screen. Missing network/cache is an error or offline state, never evidence that a farm does not exist.
7. Farm creation and owner membership commit atomically with a stable request/farm ID. Retry cannot create duplicate farms. Report success only after server acknowledgement.
8. Firebase manages persistent native sessions. Do not store passwords or tokens manually. Handle disabled/deleted users, expired credentials, permission revocation, and provider linking only after reauthentication.
9. Logout clears app state, listeners, farm-scoped reminders, and sensitive local caches according to an explicit shared-device policy; sign out Firebase and the Google session where applicable. Pending writes must be resolved before changing accounts; do not let a prior user's queued writes appear under a new session.

[Firebase user management](https://firebase.google.com/docs/auth/flutter/manage-users) and [Google sign-in prerequisites](https://firebase.google.com/docs/auth/flutter/federated-auth) support the authentication integration. Rules, not routing alone, protect data.

## Ordered delivery phases

Phase 1 foundation code and build repair exist; runtime verification is in progress toward sign-off. Later implementation remains **Pending approval**. The table below retains the original module breakdown for traceability to SCREEN_INVENTORY.md; its original phases 2 and 3 will form the user's combined Phase 2 Authentication and Farm Setup plan. Renumber later modules when that plan is approved.

| # | Phase | Scope and acceptance gate |
|---|---|---|
| 1 | Foundation and design system | Theme, shared controls, Riverpod/router shell, Firebase initialization and debug build exist. 17 unit/widget tests and analysis passed; app/startup test executed on Pixel 7. Complete SHA/configuration gate and outstanding asset acceptance checks before sign-off. |
| 2 | Authentication (part of combined next phase) | Native JSON/plugin integration and initialization are verified. After approval, implement email/Google UI, verification, recovery, routing and persistent-session behavior using supplied designs and approved adaptations. Validate Google sign-in after SHA registration. |
| 3 | Farm setup and management | Atomic setup, selection, profile, timezone/currency, membership authorization. Test retry, multiple farms, denied users and cross-farm requests in Emulator. New management screens need approved design extensions. |
| 4 | Dashboard and navigation | Main dashboard, overview, quick actions, search and notification shell. Bind actual scoped data with loading/empty/error states; bound listeners and search reads. |
| 5 | Animals and herds | Lists/cards, filters, columns, create/edit/profile, histories, purchases and sales. Validate unique tags, status transitions and same-farm references. Basic health/weight forms can be wired here; full modules remain later. |
| 6 | Milk production, inventory and sales | Daily/session records, per-animal yield, editing, reports and sales. Test unit conversion, duplicate sessions, withdrawal exclusions, concurrent stock posting, reversals and totals. |
| 7 | Feed inventory, purchases and consumption | Item CRUD, purchases, stock adjustment, rations, feeding sessions, consumption and reports. Validate nonnegative stock, ration composition, concurrent deductions and linked finance postings. |
| 8 | Finance | Ledger, categories, income/expenses, receivables/payments and reports. Designs beyond animal history required. Integer money, immutable postings and reversal trails; no duplicated sale income. |
| 9 | Reproduction | Breeding/service, pregnancy, expected calving, outcomes and reminders. Designs beyond animal history required; validate event ordering and species-specific configurable expectations. |
| 10 | Animal health | Illness, treatments, vaccinations, withdrawal periods and follow-up. Designs beyond history/status required; validate treatment dates and milk eligibility. |
| 11 | Weight | Complete history/add form integration, trends and growth calculations. Dedicated advanced analytics designs require review. Validate units, dates and plausible configurable limits. |
| 12 | Notifications and reminders | Local scheduling, read state, permission denial, rescheduling, reboot, timezone changes and farm/account changes. No promise of remote delivery while the app never syncs. |
| 13 | Reports and settings | Existing milk/feed reports plus approved cross-module report/settings designs; date filters, bounded exports, profile/preferences and retention policy. Reconcile report totals against source records. |
| 14 | Testing and deployment | Full security rules suite, device integration, accessibility, performance/quota budget, release signing, backup/recovery policy and Play preparation. Deployment remains a separately reviewed action. |

Every phase must run `flutter analyze` and relevant tests, and document exact outcomes before moving on. Test business invariants and behavior, not just widget presence. Include loading, empty, success, error, pending-sync and permission-denied outcomes where applicable. Run golden comparisons only after original assets/fonts are available.

## Spark and operational constraints — Pending enforcement

Use one eligible Firestore database. Current published free limits include 1 GiB storage, 50,000 reads/day, 20,000 writes/day and 20,000 deletes/day; quotas are project-wide, not per farm. Set a conservative application budget and monitor usage. Exceeding Spark capacity means reduced availability, not automatic permission to enable billing. See [Firestore quotas](https://firebase.google.com/docs/firestore/quotas).

Do not depend on Cloud Storage: current [Firebase Storage billing requirements](https://firebase.google.com/docs/storage/faqs-storage-changes-announced-sept-2024) require Blaze. Animal images/receipts need an approved local-only limitation or a separately reviewed storage decision; do not put binary images in Firestore. No Cloud Functions or paid scheduled jobs.

Use pagination, date windows, explicit projections in app models, and only visible-screen listeners. Avoid reading every animal to build every dashboard card. Aggregates must be bounded and rules-validated when written by clients; no trusted server is available. Offline reads use Firestore's cache, but inventory/finance transactions need a network connection. Offline drafts must never be presented as committed stock or money. See [offline persistence](https://firebase.google.com/docs/firestore/manage-data/enable-offline) and [transactions](https://firebase.google.com/docs/firestore/manage-data/transactions).

## Approval decisions — Pending

- Phase 1 build repair is approved. Approve the combined Phase 2 implementation plan, email-flow adaptations and database ownership/role proposal after the Phase 1 gate is satisfied; no Phase 2 implementation is authorized yet.
- Confirm whether the existing `com.example.cattle_farm` registration is the intended shipping identity; do not rename it without approval.
- Approve email verification/reset adaptations and obtain missing original asset/font exports.
- Confirm owner-only initial release versus multi-user role management, accounting currency/valuation, and offline draft/shared-device policy before the dependent module.

See PROJECT_STATUS.md for concrete blockers, SCREEN_INVENTORY.md for design coverage, DATABASE_SCHEMA.md for authorization and record proposals, and ASSET_INVENTORY.md for visual dependencies.
