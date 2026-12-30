# Phase 1 Android build repair

Verified on 2026-12-27 in `D:\Cattle farm`.

## Diagnosis and fixes

The reported Google Services 4.4.4 resolution failure was cleared by running Gradle online with access to its existing user cache and `--refresh-dependencies`. Google's Maven repository returned HTTP 200 for both the 4.4.4 implementation POM and plugin-marker POM (4.4.2 was also accessible). Gradle subsequently resolved 4.4.4 and completed `:app:processDebugGoogleServices` successfully.

The original failure's precise network/cache trigger cannot be proven from the supplied error alone. Before refresh, the implementation cache contained 4.3.15 and 4.4.2, but not 4.4.4. There was no evidence of a bad plugin version, repository declaration, Gradle offline setting, configured Gradle proxy, or corrupt downloaded artifact. Initial diagnostics inside the agent sandbox were blocked from network/cache access; approved execution outside that sandbox worked. Those sandbox failures are distinct from the user's historical failure.

All three plugin-management repositories were already correctly declared: `google()`, `mavenCentral()`, and `gradlePluginPortal()`. The app already applied `com.google.gms.google-services`. No change to those files or plugin versions was necessary.

Two additional build blockers were addressed:

- `pubspec.yaml` omitted packages imported by the existing Phase 1 source and integration test. Added Firebase Core/Auth/Firestore, Riverpod, GoRouter, Google Sign-In, and the SDK integration-test dependency. The initial Firebase 5/7 selection required Kotlin metadata newer than the existing compiler, so the final dependency set uses the compatible Firebase 4/6 family. No existing Gradle, AGP, Kotlin, or Google Services version was downgraded or upgraded.
- Kotlin incremental compilation failed because plugin sources were on `C:` and the project was on `D:`. `android/gradle.properties` now sets `kotlin.incremental=false`, with an explanatory comment. Full Kotlin compilation succeeds; the tradeoff is slower Kotlin rebuilds.

The existing repository test used an unavailable `UserInfo` constructor. Its provider-data fixture now uses a typed `Fake` implementing `UserInfo`, preserving the test's behavior without relying on SDK internals.

## Modified source/configuration files

- `pubspec.yaml`
- `pubspec.lock`
- `android/gradle.properties`
- `test/auth_repository_test.dart`
- This report

Flutter also regenerated package/plugin registrations and build metadata. Diagnostic log: `gradle-diagnostic.log`. Original dependency manifests and verification hashes are under `tmp/build-repair/`.

## Results

| Check | Result |
| --- | --- |
| Gradle dependency refresh and Google Services processing | Passed |
| `flutter clean` | Passed |
| `flutter pub get` | Passed |
| Final `flutter analyze` | No issues |
| Final `flutter test` | All 17 tests passed |
| `flutter build apk --debug` | Passed |
| APK | `build/app/outputs/flutter-apk/app-debug.apk` |
| APK size | 157,328,643 bytes |
| Native Firebase resources | Generated successfully; project/app IDs match existing JSON |
| Pixel 7 integration test and launch | Subsequent Phase 1 runtime verification: startup test passed and normal app launched on Pixel 7; see PROJECT_STATUS.md for remaining service/configuration checks |
| Firebase runtime initialization | Subsequently verified on Pixel 7; runtime identity matches existing constants |

Final locked main packages: firebase_core 4.15.2, firebase_auth 6.7.1, cloud_firestore 6.10.2, flutter_riverpod 3.3.2, go_router 17.5.0, google_sign_in 7.2.0.

At build-repair completion the Pixel 7 was disconnected, so launch/runtime checks were initially blocked. During the subsequent runtime-verification task it reconnected, the startup integration test passed, and the normal application launched successfully. PROJECT_STATUS.md contains the current results and remaining blockers.

The JSON has the exact filename `android/app/google-services.json`; its Android package matches `com.example.cattle_farm`. Hash checks confirm the original JSON, Firebase constants, three inspected Gradle Kotlin DSL files, and wrapper properties remain unchanged. The generated native resource IDs also match the JSON. No Firebase credential values are included in this report.

No authentication UI development, Figma edits, Firebase project changes, application-ID changes, or billing changes were performed. Native resource generation is not proof of successful runtime initialization, authentication, or Firestore access.
