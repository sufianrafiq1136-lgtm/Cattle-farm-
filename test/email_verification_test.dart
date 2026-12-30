import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cattle_farm/app/app.dart';
import 'package:cattle_farm/app/routes/app_router.dart';
import 'package:cattle_farm/core/errors/app_failure.dart';
import 'package:cattle_farm/core/services/firebase_providers.dart';
import 'package:cattle_farm/features/auth/application/auth_providers.dart';
import 'package:cattle_farm/features/auth/application/verification_controller.dart';
import 'package:cattle_farm/features/auth/domain/auth_repository.dart';
import 'package:cattle_farm/features/auth/domain/auth_user.dart';
import 'package:cattle_farm/features/farms/application/farm_providers.dart';
import 'package:cattle_farm/features/farms/domain/farm.dart';

class _App extends Fake implements FirebaseApp {}

class _Repository extends Fake implements AuthRepository {
  AuthUser? user = const AuthUser(uid: 'test', emailVerified: false);
  final events = StreamController<AuthUser?>.broadcast();
  int sends = 0;
  int reloads = 0;
  bool verifyOnReload = false;
  Object? sendError;
  Object? reloadError;
  Completer<void>? sendCompletion;
  @override
  Stream<AuthUser?> sessionChanges() async* {
    yield user;
    yield* events.stream;
  }

  @override
  Future<void> sendVerificationEmail() async {
    sends++;
    if (sendCompletion != null) await sendCompletion!.future;
    if (sendError != null) throw sendError!;
  }

  @override
  Future<void> refreshVerification() async {
    reloads++;
    if (reloadError != null) throw reloadError!;
    if (verifyOnReload) {
      user = const AuthUser(uid: 'test', emailVerified: true);
      events.add(user);
    }
  }

  @override
  Future<void> signOut() async {
    user = null;
    events.add(null);
  }
}

void main() {
  late _Repository repo;
  late ProviderContainer container;
  setUp(() {
    repo = _Repository();
    container = ProviderContainer(
      overrides: [
        firebaseInitializationProvider.overrideWith((ref) async => _App()),
        authRepositoryProvider.overrideWith((ref) async => repo),
        userFarmsProvider.overrideWith((ref) async => const <Farm>[]),
      ],
    );
  });
  tearDown(() async {
    container.dispose();
    await repo.events.close();
  });

  test(
    'send rejects duplicates, reports success, and enforces cooldown',
    () async {
      container.listen(authSessionProvider, (_, _) {});
      await container.read(authSessionProvider.future);
      repo.sendCompletion = Completer<void>();
      final controller = container.read(
        verificationControllerProvider.notifier,
      );
      final pending = controller.send();
      await controller.send();
      await Future<void>.delayed(Duration.zero);
      expect(repo.sends, 1);
      expect(container.read(verificationControllerProvider).busy, isTrue);
      repo.sendCompletion!.complete();
      await pending;
      await controller.send();
      expect(repo.sends, 1);
      final state = container.read(verificationControllerProvider);
      expect(state.sent, isTrue);
      expect(state.remaining(DateTime.now()), greaterThan(0));
      expect(
        state.remaining(DateTime.now().add(const Duration(seconds: 61))),
        0,
      );
    },
  );
  test(
    'network failure retains cooldown and never claims email was sent',
    () async {
      container.listen(authSessionProvider, (_, _) {});
      await container.read(authSessionProvider.future);
      repo.sendError = const AppFailure(
        FailureKind.network,
        'Check your connection and try again.',
      );
      await container.read(verificationControllerProvider.notifier).send();
      final state = container.read(verificationControllerProvider);
      expect(state.error, isTrue);
      expect(state.sent, isFalse);
      expect(state.busy, isFalse);
      expect(state.remaining(DateTime.now()), greaterThan(0));
    },
  );
  test('refresh failure remains unverified and shows a safe message', () async {
    container.listen(authSessionProvider, (_, _) {});
    await container.read(authSessionProvider.future);
    repo.reloadError = StateError('private details');
    await container.read(verificationControllerProvider.notifier).refresh();
    expect(container.read(authSessionProvider).value?.emailVerified, isFalse);
    expect(container.read(verificationControllerProvider).error, isTrue);
    expect(
      container.read(verificationControllerProvider).message,
      isNot(contains('private')),
    );
  });
  test('expired and invalid action codes have actionable safe errors', () {
    for (final code in ['expired-action-code', 'invalid-action-code']) {
      expect(
        AppFailure.from(FirebaseException(plugin: 'auth', code: code)).message,
        contains('Request a new verification email'),
      );
    }
  });
  testWidgets(
    'unverified deep link stays gated; refresh continues and logout clears route',
    (tester) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go('/dashboard');
      await tester.pumpAndSettle();
      expect(find.text('Verify your email'), findsOneWidget);
      expect(find.text('Set up your farm'), findsNothing);
      repo.verifyOnReload = true;
      await tester.ensureVisible(find.text('I have verified my email'));
      await tester.tap(find.text('I have verified my email'));
      await tester.pumpAndSettle();
      expect(find.text('Set up your farm'), findsOneWidget);
      await tester.ensureVisible(find.text('Sign out'));
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(find.text('Run your dairy farm with clarity'), findsOneWidget);
      container.read(appRouterProvider).go('/dashboard');
      await tester.pumpAndSettle();
      expect(find.text('Set up your farm'), findsNothing);
    },
  );
  testWidgets('send feedback is shown and mail fallback is safe', (
    tester,
  ) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const CattleFarmApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send verification email'));
    await tester.pumpAndSettle();
    expect(repo.sends, 1);
    expect(find.textContaining('Verification email sent.'), findsOneWidget);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('cattle_farm/email'),
          (call) async => false,
        );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('cattle_farm/email'),
            null,
          ),
    );
    await tester.tap(find.text('Open email app'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Open your email app or webmail'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('returning from email refreshes and continues automatically', (
    tester,
  ) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const CattleFarmApp(),
      ),
    );
    await tester.pumpAndSettle();
    repo.verifyOnReload = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(repo.reloads, 1);
    expect(find.text('Set up your farm'), findsOneWidget);
  });
  testWidgets(
    'verification remains usable at narrow width and double text scale',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Change account / Sign out'));
      await tester.tap(find.text('Change account / Sign out'));
      await tester.pumpAndSettle();
      expect(find.text('Run your dairy farm with clarity'), findsOneWidget);
    },
  );
}
