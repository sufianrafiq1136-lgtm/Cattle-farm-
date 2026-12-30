import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cattle_farm/core/errors/app_failure.dart';
import 'package:cattle_farm/features/auth/data/firebase_auth_repository.dart';
import 'package:cattle_farm/features/auth/data/google_auth_client.dart';

class TestGoogleUserInfo extends Fake implements UserInfo {
  @override
  String get providerId => 'google.com';
}

class TestUser extends Fake implements User {
  bool verified = false;
  bool verificationFails = false;
  bool refreshed = false;
  bool forceRefreshed = false;
  int verificationCount = 0;
  String? name;
  bool google = false;
  @override
  String get uid => 'test-user';
  @override
  String? get email => 'test@example.test';
  @override
  String? get displayName => name;
  @override
  bool get emailVerified => verified;
  @override
  List<UserInfo> get providerData => google ? [TestGoogleUserInfo()] : [];
  @override
  Future<void> updateDisplayName(String? value) async {
    name = value;
  }

  @override
  Future<void> sendEmailVerification([ActionCodeSettings? settings]) async {
    verificationCount++;
    if (verificationFails) {
      throw FirebaseAuthException(code: 'network-request-failed');
    }
  }

  @override
  Future<void> reload() async {
    refreshed = true;
    verified = true;
  }

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async {
    forceRefreshed = forceRefresh;
    return null;
  }
}

class TestCredential extends Fake implements UserCredential {
  TestCredential(this.value);
  final User value;
  @override
  User? get user => value;
}

class TestAuth extends Fake implements FirebaseAuth {
  TestUser? user;
  String? receivedEmail;
  String? receivedPassword;
  int registrations = 0;
  int signIns = 0;
  bool signedOut = false;
  Object? resetError;
  final changes = StreamController<User?>.broadcast();
  @override
  User? get currentUser => user;
  @override
  Stream<User?> userChanges() async* {
    yield user;
    yield* changes.stream;
  }

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    registrations++;
    receivedEmail = email;
    receivedPassword = password;
    return TestCredential(user ??= TestUser());
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    signIns++;
    receivedEmail = email;
    receivedPassword = password;
    return TestCredential(user ??= TestUser());
  }

  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) async {
    signIns++;
    return TestCredential(user ??= TestUser());
  }

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    receivedEmail = email;
    if (resetError != null) throw resetError!;
  }

  @override
  Future<void> signOut() async {
    signedOut = true;
    user = null;
    changes.add(null);
  }
}

class TestGoogle implements GoogleAuthClient {
  int cleanupCalls = 0;
  bool cleanupFails = false;
  @override
  Future<AuthCredential> authenticate() async =>
      GoogleAuthProvider.credential();
  @override
  Future<void> signOut() async {
    cleanupCalls++;
    if (cleanupFails) throw StateError('private diagnostic');
  }
}

void main() {
  late TestAuth auth;
  late TestGoogle google;
  late FirebaseAuthRepository repository;
  setUp(() {
    auth = TestAuth();
    google = TestGoogle();
    repository = FirebaseAuthRepository(auth: auth, google: google);
  });
  tearDown(() => auth.changes.close());

  test('registration validates before SDK access', () async {
    await expectLater(
      repository.register(
        email: 'invalid',
        password: 'password1',
        displayName: 'Name',
      ),
      throwsA(
        isA<AppFailure>().having((e) => e.kind, 'kind', FailureKind.validation),
      ),
    );
    expect(auth.registrations, 0);
  });
  test(
    'registration trims identity, preserves password and sends verification',
    () async {
      await repository.register(
        email: ' test@example.test ',
        password: ' password1 ',
        displayName: ' Farmer ',
      );
      expect(auth.receivedEmail, 'test@example.test');
      expect(auth.receivedPassword, ' password1 ');
      expect(auth.user!.name, 'Farmer');
      expect(auth.user!.verificationCount, 1);
    },
  );
  test(
    'verification delivery failure reports account already created',
    () async {
      auth.user = TestUser()..verificationFails = true;
      await expectLater(
        repository.register(
          email: 'test@example.test',
          password: 'password1',
          displayName: 'Farmer',
        ),
        throwsA(
          isA<AppFailure>().having(
            (e) => e.kind,
            'kind',
            FailureKind.verificationDelivery,
          ),
        ),
      );
      expect(auth.registrations, 1);
      expect(auth.currentUser, isNotNull);
    },
  );
  test('login does not enforce new registration password policy', () async {
    await repository.signIn(email: 'test@example.test', password: 'old');
    expect(auth.signIns, 1);
  });
  test(
    'verification refresh reloads user and refreshes authorization token',
    () async {
      auth.user = TestUser();
      await repository.refreshVerification();
      expect(auth.user!.refreshed, isTrue);
      expect(auth.user!.forceRefreshed, isTrue);
    },
  );
  test('verification requires a signed-in user', () async {
    await expectLater(
      repository.sendVerificationEmail(),
      throwsA(isA<AppFailure>()),
    );
  });
  test(
    'password reset masks account existence but not network failures',
    () async {
      auth.resetError = FirebaseAuthException(code: 'user-not-found');
      await repository.sendPasswordResetEmail('test@example.test');
      auth.resetError = FirebaseAuthException(code: 'network-request-failed');
      await expectLater(
        repository.sendPasswordResetEmail('test@example.test'),
        throwsA(
          isA<AppFailure>().having((e) => e.kind, 'kind', FailureKind.network),
        ),
      );
    },
  );
  test(
    'restored session includes verification state without SDK credentials',
    () async {
      auth.user = TestUser()..verified = true;
      final user = await repository.sessionChanges().first;
      expect(user!.uid, 'test-user');
      expect(user.emailVerified, isTrue);
    },
  );
  test(
    'Firebase logout succeeds even when Google cleanup fails, then retries cleanup',
    () async {
      auth.user = TestUser()..google = true;
      google.cleanupFails = true;
      await expectLater(repository.signOut(), throwsA(isA<AppFailure>()));
      expect(auth.signedOut, isTrue);
      expect(auth.currentUser, isNull);
      google.cleanupFails = false;
      await repository.signOut();
      expect(google.cleanupCalls, 2);
    },
  );
  test(
    'email-only logout does not require working Google configuration',
    () async {
      auth.user = TestUser();
      google.cleanupFails = true;
      await repository.signOut();
      expect(auth.currentUser, isNull);
      expect(google.cleanupCalls, 0);
    },
  );
  test('SDK diagnostic text is never included in safe failures', () {
    final failure = AppFailure.from(
      FirebaseAuthException(code: 'unknown', message: 'private diagnostic'),
    );
    expect(failure.message, isNot(contains('private diagnostic')));
    expect(failure.toString(), isNot(contains('private diagnostic')));
  });
}
