import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cattle_farm/app/app.dart';
import 'package:cattle_farm/app/routes/app_router.dart';
import 'package:cattle_farm/core/errors/app_failure.dart';
import 'package:cattle_farm/core/services/firebase_providers.dart';
import 'package:cattle_farm/features/auth/application/auth_providers.dart';
import 'package:cattle_farm/features/auth/domain/auth_repository.dart';
import 'package:cattle_farm/features/auth/domain/auth_user.dart';
import 'package:cattle_farm/features/dashboard/application/dashboard_providers.dart';
import 'package:cattle_farm/features/dashboard/domain/dashboard_repository.dart';
import 'package:cattle_farm/features/dashboard/domain/dashboard_summary.dart';
import 'package:cattle_farm/features/farms/application/farm_providers.dart';
import 'package:cattle_farm/features/farms/domain/farm.dart';
import 'package:cattle_farm/features/farms/domain/farm_repository.dart';

class _FakeApp extends Fake implements FirebaseApp {}

class _FakeDashboardRepo implements DashboardRepository {
  @override
  Future<DashboardSummary> fetchSummary(Farm farm) async =>
      DashboardSummary(farm: farm);
}

class _FakeAuthRepo extends Fake implements AuthRepository {
  _FakeAuthRepo({this.initialUser});
  AuthUser? initialUser;
  final events = StreamController<AuthUser?>.broadcast();
  String? registeredEmail;
  String? registeredName;
  String? resetEmail;
  String? resetCode;
  String? resetPassword;

  @override
  Stream<AuthUser?> sessionChanges() async* {
    yield initialUser;
    yield* events.stream;
  }

  @override
  Future<void> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    registeredEmail = email.trim();
    registeredName = displayName.trim();
    initialUser = AuthUser(
      uid: 'new-user',
      email: registeredEmail,
      displayName: registeredName,
      emailVerified: false,
    );
    events.add(initialUser);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    resetEmail = email.trim();
  }

  @override
  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  }) async {
    resetCode = code;
    resetPassword = newPassword;
  }

  @override
  Future<void> signOut() async {
    initialUser = null;
    events.add(null);
  }
}

class _FakeFarmRepo extends Fake implements FarmRepository {
  _FakeFarmRepo({List<Farm>? farms, this.fetchError})
    : farms = List<Farm>.from(farms ?? const <Farm>[]);

  final List<Farm> farms;
  Object? fetchError;
  CreateFarmInput? lastCreated;

  @override
  Future<List<Farm>> fetchUserFarms(String uid) async {
    if (fetchError != null) throw fetchError!;
    return List<Farm>.unmodifiable(farms);
  }

  @override
  Future<Farm> createFarm({
    required String uid,
    required CreateFarmInput input,
  }) async {
    lastCreated = input;
    final created = Farm(
      id: input.farmId,
      name: input.name.trim(),
      ownerUid: uid,
      ownerName: input.ownerName.trim(),
      cityDistrict: input.cityDistrict.trim(),
      estimatedAnimalCount: input.estimatedAnimalCount,
      milkDisplayUnit: input.milkDisplayUnit,
      currency: input.currency,
      timezone: input.timezone,
    );
    farms.add(created);
    return created;
  }
}

void main() {
  testWidgets(
    'registration validates password match and routes new user to email verification',
    (tester) async {
      final authRepo = _FakeAuthRepo();
      addTearDown(authRepo.events.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseInitializationProvider.overrideWith(
              (ref) async => _FakeApp(),
            ),
            authRepositoryProvider.overrideWith((ref) async => authRepo),
          ],
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Get started'));
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Create an account'));
      await tester.tap(find.text('Create an account'));
      await tester.pumpAndSettle();

      expect(find.text('Create account'), findsWidgets);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Ahmed Khan');
      await tester.enterText(fields.at(1), 'ahmed@example.test');
      await tester.enterText(fields.at(2), 'FarmPass1');
      await tester.enterText(fields.at(3), 'Mismatch1');
      await tester.pump();
      expect(find.text('Passwords do not match.'), findsOneWidget);

      await tester.enterText(fields.at(3), 'FarmPass1');
      await tester.pump();
      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'Create account'),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pumpAndSettle();

      expect(authRepo.registeredEmail, 'ahmed@example.test');
      expect(authRepo.registeredName, 'Ahmed Khan');
      expect(find.text('Verify your email'), findsOneWidget);
    },
  );

  testWidgets(
    'forgot password sends neutral reset confirmation and opens reset guidance',
    (tester) async {
      final authRepo = _FakeAuthRepo();
      addTearDown(authRepo.events.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseInitializationProvider.overrideWith(
              (ref) async => _FakeApp(),
            ),
            authRepositoryProvider.overrideWith((ref) async => authRepo),
          ],
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Get started'));
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Forgot password?'));
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();

      expect(find.text('Forgot password'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).first,
        'farmer@example.test',
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Send reset link'));
      await tester.pumpAndSettle();

      expect(authRepo.resetEmail, 'farmer@example.test');
      expect(
        find.textContaining('If an account exists for that email'),
        findsOneWidget,
      );

      await tester.tap(find.text('How password reset works'));
      await tester.pumpAndSettle();
      expect(find.text('Reset password'), findsOneWidget);
    },
  );

  testWidgets('reset password with oobCode confirms new password', (
    tester,
  ) async {
    final authRepo = _FakeAuthRepo();
    addTearDown(authRepo.events.close);
    final container = ProviderContainer(
      overrides: [
        firebaseInitializationProvider.overrideWith((ref) async => _FakeApp()),
        authRepositoryProvider.overrideWith((ref) async => authRepo),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const CattleFarmApp(),
      ),
    );
    await tester.pumpAndSettle();

    container.read(appRouterProvider).go('/reset-password?oobCode=valid-code');
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'NewPass123');
    await tester.enterText(fields.at(1), 'NewPass123');
    await tester.pump();

    await tester.tap(find.widgetWithText(FilledButton, 'Save new password'));
    await tester.pumpAndSettle();

    expect(authRepo.resetCode, 'valid-code');
    expect(authRepo.resetPassword, 'NewPass123');
    expect(
      find.textContaining('Your password has been updated.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'verified user without farm creates farm and routes to dashboard placeholder',
    (tester) async {
      final authRepo = _FakeAuthRepo(
        initialUser: const AuthUser(
          uid: 'verified-1',
          email: 'owner@example.test',
          displayName: 'Ahmed Khan',
          emailVerified: true,
        ),
      );
      final farmRepo = _FakeFarmRepo();
      addTearDown(authRepo.events.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseInitializationProvider.overrideWith(
              (ref) async => _FakeApp(),
            ),
            authRepositoryProvider.overrideWith((ref) async => authRepo),
            farmRepositoryProvider.overrideWith((ref) async => farmRepo),
            dashboardRepositoryProvider.overrideWith(
              (ref) async => _FakeDashboardRepo(),
            ),
          ],
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Set up your farm'), findsOneWidget);
      expect(find.text('Animals you keep'), findsNothing);
      expect(find.text('Cows'), findsNothing);
      expect(find.text('Buffaloes'), findsNothing);
      expect(find.text('Both'), findsNothing);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Green Valley Farm');
      // Owner name is pre-filled from displayName.
      await tester.enterText(fields.at(2), 'Rawalpindi');
      await tester.enterText(fields.at(3), '86');
      await tester.pump();

      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'Create farm'),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Create farm'));
      await tester.pumpAndSettle();

      expect(farmRepo.lastCreated?.name, 'Green Valley Farm');
      expect(farmRepo.lastCreated?.estimatedAnimalCount, 86);
      expect(find.text("Today's milk"), findsOneWidget);
      expect(find.text('Green Valley Farm'), findsOneWidget);
      // Estimated animal count must never be shown as actual registered count.
      expect(find.text('86'), findsNothing);
    },
  );

  testWidgets(
    'verified user with existing farm goes to dashboard placeholder and sign out returns to welcome',
    (tester) async {
      final authRepo = _FakeAuthRepo(
        initialUser: const AuthUser(
          uid: 'verified-2',
          email: 'owner@example.test',
          emailVerified: true,
        ),
      );
      final farmRepo = _FakeFarmRepo(
        farms: const [
          Farm(
            id: 'farm-existing',
            name: 'Chakwal Dairy',
            ownerUid: 'verified-2',
            ownerName: 'Ahmed Khan',
            cityDistrict: 'Chakwal',
            milkDisplayUnit: 'Litres',
            currency: 'PKR',
            timezone: 'Asia/Karachi',
          ),
        ],
      );
      addTearDown(authRepo.events.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseInitializationProvider.overrideWith(
              (ref) async => _FakeApp(),
            ),
            authRepositoryProvider.overrideWith((ref) async => authRepo),
            farmRepositoryProvider.overrideWith((ref) async => farmRepo),
            dashboardRepositoryProvider.overrideWith(
              (ref) async => _FakeDashboardRepo(),
            ),
          ],
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Today's milk"), findsOneWidget);
      expect(find.text('Chakwal Dairy'), findsOneWidget);

      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(find.text('Run your dairy farm with clarity'), findsOneWidget);
    },
  );

  testWidgets(
    'farm lookup failure stays on recoverable splash instead of assuming no farm',
    (tester) async {
      final authRepo = _FakeAuthRepo(
        initialUser: const AuthUser(
          uid: 'verified-3',
          email: 'owner@example.test',
          emailVerified: true,
        ),
      );
      final farmRepo = _FakeFarmRepo(
        fetchError: const AppFailure(
          FailureKind.permissionDenied,
          'You do not have access to this data.',
        ),
      );
      addTearDown(authRepo.events.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseInitializationProvider.overrideWith(
              (ref) async => _FakeApp(),
            ),
            authRepositoryProvider.overrideWith((ref) async => authRepo),
            farmRepositoryProvider.overrideWith((ref) async => farmRepo),
          ],
          child: const CattleFarmApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('splash-screen')), findsOneWidget);
      expect(find.text('Set up your farm'), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);
    },
  );

  test(
    'Farm.fromMap preserves backward compatibility with legacy speciesKept records',
    () {
      final legacy = Farm.fromMap('farm-legacy', const {
        'name': 'Existing Farm',
        'ownerUid': 'owner-1',
        'ownerName': 'Ahmed Khan',
        'cityDistrict': 'Rawalpindi',
        'speciesKept': 'both',
        'estimatedAnimalCount': 42,
        'milkDisplayUnit': 'Litres',
        'currency': 'PKR',
        'timezone': 'Asia/Karachi',
        'status': 'active',
      });
      expect(legacy.name, 'Existing Farm');
      expect(legacy.estimatedAnimalCount, 42);

      final modern = Farm.fromMap('farm-modern', const {
        'name': 'Multi-Species Farm',
        'ownerUid': 'owner-1',
        'ownerName': 'Ahmed Khan',
        'cityDistrict': 'Lahore',
        'milkDisplayUnit': 'Litres',
        'currency': 'PKR',
        'timezone': 'Asia/Karachi',
        'status': 'active',
      });
      expect(modern.name, 'Multi-Species Farm');
      expect(modern.estimatedAnimalCount, isNull);
    },
  );
}
