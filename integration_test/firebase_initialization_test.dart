import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cattle_farm/app/app.dart';
import 'package:cattle_farm/core/config/app_constants.dart';
import 'package:cattle_farm/core/services/firebase_providers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android Firebase initialization and authentication startup', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final app = await container.read(firebaseInitializationProvider.future);
    // Boolean assertions avoid dumping Firebase options on a failed test.
    expect(app.options.projectId == AppConstants.firebaseProjectId, isTrue);
    expect(app.options.appId == AppConstants.firebaseAndroidAppId, isTrue);
    final auth = await container.read(firebaseAuthProvider.future);
    expect(auth.app.options.appId == app.options.appId, isTrue);
    await auth.authStateChanges().first.timeout(const Duration(seconds: 20));
    debugPrint(
      'Runtime: Firebase identity and native Auth state stream verified.',
    );
    debugPrint(
      'Runtime: authenticated=${auth.currentUser != null}; emailVerified=${auth.currentUser?.emailVerified ?? false}; passwordProvider=${auth.currentUser?.providerData.any((p) => p.providerId == 'password') ?? false}; googleProvider=${auth.currentUser?.providerData.any((p) => p.providerId == 'google.com') ?? false}.',
    );
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final request = await http.getUrl(
        Uri.https('identitytoolkit.googleapis.com', '/v1/projects', {
          'key': app.options.apiKey,
        }),
      );
      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );
      expect(response.statusCode == HttpStatus.ok, isTrue);
      final body =
          jsonDecode(
                await response
                    .transform(utf8.decoder)
                    .join()
                    .timeout(const Duration(seconds: 20)),
              )
              as Map<String, dynamic>;
      expect(
        body['projectId'].toString() == app.options.messagingSenderId,
        isTrue,
      );
    } catch (_) {
      // Never expose a URL containing the API key or a raw service response.
      fail(
        'Firebase Auth configuration could not be verified from this device.',
      );
    } finally {
      http.close(force: true);
    }
    debugPrint(
      'Phase 1: Firebase Auth backend reachable from device; project matches.',
    );
    final firestore = await container.read(firestoreProvider.future);
    expect(firestore.app.options.projectId == app.options.projectId, isTrue);
    expect(firestore.databaseId == '(default)', isTrue);
    var firestoreReadDenied = false;
    try {
      // Isolated read-only probe: no business data is requested or written.
      await firestore
          .collection('phase1RuntimeChecks')
          .doc('read_only_probe')
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 20));
    } on FirebaseException catch (error) {
      const safeCodes = {
        'permission-denied',
        'unavailable',
        'invalid-argument',
        'unauthenticated',
        'failed-precondition',
        'not-found',
      };
      debugPrint(
        'Phase 1: Firestore probe result: ${safeCodes.contains(error.code) ? error.code : 'other-error'}.',
      );
      firestoreReadDenied = error.code == 'permission-denied';
    } catch (_) {
      fail('Firestore server verification did not complete.');
    }
    expect(
      firestoreReadDenied,
      isTrue,
      reason: 'The Phase 1 server rules must deny the isolated probe read.',
    );
    debugPrint(
      'Phase 1: Firestore server denied probe read as required by deployed rules.',
    );
    await GoogleSignIn.instance.initialize();
    expect(GoogleSignIn.instance.supportsAuthenticate(), isTrue);
    debugPrint(
      'Phase 1: Google Sign-In SDK initialized; account authentication not attempted.',
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const CattleFarmApp(),
      ),
    );
    await tester.pumpAndSettle();
    if (auth.currentUser == null) {
      expect(find.text('Run your dairy farm with clarity'), findsOneWidget);
      await tester.ensureVisible(find.text('Get started'));
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
    } else if (auth.currentUser!.emailVerified) {
      final hasSetup = find.text('Set up your farm').evaluate().isNotEmpty;
      final hasDashboard = find.text("Today's milk").evaluate().isNotEmpty;
      final hasPermissionRetry = find.text('Try again').evaluate().isNotEmpty;
      expect(hasSetup || hasDashboard || hasPermissionRetry, isTrue);
    } else {
      expect(find.text('Verify your email'), findsOneWidget);
    }
    // No account creation, sign-in, emails, or Firestore writes.
  });
}
