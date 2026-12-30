import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cattle_farm/app/app.dart';
import 'package:cattle_farm/core/services/firebase_initializer.dart';
import 'package:cattle_farm/core/services/firebase_providers.dart';
import 'package:cattle_farm/features/auth/application/auth_providers.dart';

class TestApp extends Fake implements FirebaseApp {}

class RetryInitializer implements FirebaseInitializer {
  int attempts = 0;
  @override
  Future<FirebaseApp> initialize() async {
    attempts++;
    if (attempts == 1) throw StateError('private diagnostic');
    return TestApp();
  }
}

void main() {
  testWidgets('startup error is safe and retry reaches initialized state', (
    tester,
  ) async {
    final initializer = RetryInitializer();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseInitializerProvider.overrideWithValue(initializer),
          authSessionProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const CattleFarmApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('private diagnostic'), findsNothing);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byKey(const Key('firebase-ready')), findsNothing);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(initializer.attempts, 2);
    expect(find.text('Run your dairy farm with clarity'), findsOneWidget);
  });
  testWidgets('bootstrap loading is distinct from successful initialization', (
    tester,
  ) async {
    final pending = Completer<FirebaseApp>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseInitializationProvider.overrideWith((ref) => pending.future),
          authSessionProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const CattleFarmApp(),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byKey(const Key('splash-screen')), findsOneWidget);
    pending.complete(TestApp());
    await tester.pumpAndSettle();
    expect(find.text('Run your dairy farm with clarity'), findsOneWidget);
  });
  for (final width in [320.0, 600.0]) {
    testWidgets('foundation fits width $width with large text', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseInitializationProvider.overrideWith(
              (ref) async => TestApp(),
            ),
            authSessionProvider.overrideWith((ref) => Stream.value(null)),
          ],
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });
  }
}
