import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cattle_farm/app/app.dart';
import 'package:cattle_farm/core/services/firebase_providers.dart';
import 'package:cattle_farm/features/auth/application/auth_providers.dart';
import 'package:cattle_farm/features/auth/domain/auth_repository.dart';
import 'package:cattle_farm/features/auth/domain/auth_user.dart';
import 'package:cattle_farm/features/farms/application/farm_providers.dart';
import 'package:cattle_farm/features/farms/domain/farm.dart';

class _TestApp extends Fake implements FirebaseApp {}

class _RecordingAuthRepository extends Fake implements AuthRepository {
  String? email;
  String? password;
  int googleSignInCalls = 0;

  @override
  Stream<AuthUser?> sessionChanges() => Stream.value(null);

  @override
  Future<void> signIn({required String email, required String password}) async {
    this.email = email;
    this.password = password;
  }

  @override
  Future<void> signInWithGoogle() async {
    googleSignInCalls++;
  }
}

void main() {
  testWidgets(
    'signed-out startup reaches welcome and login submits validated email credentials',
    (tester) async {
      final repository = _RecordingAuthRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseInitializationProvider.overrideWith(
              (ref) async => _TestApp(),
            ),
            authSessionProvider.overrideWith((ref) => Stream.value(null)),
            authRepositoryProvider.overrideWith((ref) async => repository),
          ],
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Run your dairy farm with clarity'), findsOneWidget);
      await tester.ensureVisible(find.text('Get started'));
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'farmer@example.test');
      await tester.enterText(fields.at(1), 'password');
      await tester.pump();
      final loginButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Log in'),
      );
      expect(loginButton.onPressed, isNotNull);

      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await tester.pumpAndSettle();
      expect(repository.email, 'farmer@example.test');
      expect(repository.password, 'password');
    },
  );

  testWidgets('Google action calls the existing authentication repository', (
    tester,
  ) async {
    final repository = _RecordingAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseInitializationProvider.overrideWith(
            (ref) async => _TestApp(),
          ),
          authSessionProvider.overrideWith((ref) => Stream.value(null)),
          authRepositoryProvider.overrideWith((ref) async => repository),
        ],
        child: const CattleFarmApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Get started'));
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(repository.googleSignInCalls, 1);
  });

  testWidgets('unverified restored session reaches verification', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseInitializationProvider.overrideWith(
            (ref) async => _TestApp(),
          ),
          authSessionProvider.overrideWith(
            (ref) => Stream.value(
              const AuthUser(
                uid: 'unverified-user',
                email: 'farmer@example.test',
                emailVerified: false,
              ),
            ),
          ),
        ],
        child: const CattleFarmApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Verify your email'), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);
  });

  testWidgets('verified signed-in user without a farm reaches farm setup', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseInitializationProvider.overrideWith(
            (ref) async => _TestApp(),
          ),
          authSessionProvider.overrideWith(
            (ref) => Stream.value(
              const AuthUser(
                uid: 'verified-user',
                email: 'farmer@example.test',
                emailVerified: true,
              ),
            ),
          ),
          userFarmsProvider.overrideWith((ref) async => const <Farm>[]),
        ],
        child: const CattleFarmApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Set up your farm'), findsOneWidget);
  });

  testWidgets('password visibility toggle reveals entered password', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseInitializationProvider.overrideWith(
            (ref) async => _TestApp(),
          ),
          authSessionProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const CattleFarmApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Get started'));
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'farmer@example.test',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password');
    final passwordField = find.byType(TextFormField).at(1);
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: passwordField,
              matching: find.byType(EditableText),
            ),
          )
          .obscureText,
      isTrue,
    );
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: passwordField,
              matching: find.byType(EditableText),
            ),
          )
          .obscureText,
      isFalse,
    );
  });
}
