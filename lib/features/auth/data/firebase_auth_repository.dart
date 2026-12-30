import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/validation/auth_validators.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';
import 'google_auth_client.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    required FirebaseAuth auth,
    required GoogleAuthClient google,
  }) : _auth = auth,
       _google = google;
  final FirebaseAuth _auth;
  final GoogleAuthClient _google;
  bool _googleCleanupNeeded = false;

  void _validate(String? message) {
    if (message != null) throw AppFailure(FailureKind.validation, message);
  }

  Future<void> _safe(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  User _requireUser() {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AppFailure(
        FailureKind.invalidCredentials,
        'Please sign in again.',
      );
    }
    return user;
  }

  @override
  Stream<AuthUser?> sessionChanges() async* {
    try {
      // Native Firebase persists the session. userChanges includes reload/token
      // refresh and profile changes; no passwords/tokens go to preferences.
      await for (final user in _auth.userChanges()) {
        yield user == null
            ? null
            : AuthUser(
                uid: user.uid,
                email: user.email,
                displayName: user.displayName,
                emailVerified: user.emailVerified,
              );
      }
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  @override
  Future<void> register({
    required String email,
    required String password,
    required String displayName,
  }) => _safe(() async {
    _validate(AuthValidators.email(email));
    _validate(AuthValidators.password(password, registration: true));
    _validate(AuthValidators.displayName(displayName));
    final result = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = result.user;
    if (user == null) {
      throw const AppFailure(
        FailureKind.unknown,
        'Account creation could not be confirmed.',
      );
    }
    try {
      await user.updateDisplayName(displayName.trim());
      await user.sendEmailVerification();
    } catch (_) {
      // Creation succeeded. Never retry account creation or imply rollback.
      throw const AppFailure(
        FailureKind.verificationDelivery,
        'Your account was created, but setup could not finish. Sign in to check your profile and resend the verification email.',
      );
    }
  });

  @override
  Future<void> signIn({required String email, required String password}) =>
      _safe(() async {
        _validate(AuthValidators.email(email));
        _validate(AuthValidators.password(password));
        await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      });

  @override
  Future<void> signInWithGoogle() => _safe(() async {
    final credential = await _google.authenticate();
    _googleCleanupNeeded = true;
    await _auth.signInWithCredential(credential);
  });

  @override
  Future<void> sendVerificationEmail() => _safe(() async {
    final user = _requireUser();
    if (!user.emailVerified) await user.sendEmailVerification();
  });

  @override
  Future<void> refreshVerification() => _safe(() async {
    await _requireUser().reload();
    // Refresh server authorization claims after email verification.
    await _requireUser().getIdToken(true);
  });

  @override
  Future<void> sendPasswordResetEmail(String email) => _safe(() async {
    _validate(AuthValidators.email(email));
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      // Consistent outcome whether an account exists, including older projects.
      if (error.code != 'user-not-found') rethrow;
    }
  });

  @override
  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  }) => _safe(() async {
    final trimmedCode = code.trim();
    if (trimmedCode.isEmpty) {
      throw const AppFailure(
        FailureKind.validation,
        'This password reset link has expired or is invalid. Request a new reset email.',
      );
    }
    _validate(AuthValidators.password(newPassword, registration: true));
    await _auth.confirmPasswordReset(
      code: trimmedCode,
      newPassword: newPassword,
    );
  });

  @override
  Future<void> signOut() => _safe(() async {
    // Clear the Firebase session first even if provider cleanup later fails.
    final hadGoogleSession =
        _auth.currentUser?.providerData.any(
          (info) => info.providerId == 'google.com',
        ) ??
        false;
    _googleCleanupNeeded = _googleCleanupNeeded || hadGoogleSession;
    await _auth.signOut();
    if (_googleCleanupNeeded) {
      try {
        await _google.signOut();
        _googleCleanupNeeded = false;
      } catch (_) {
        throw const AppFailure(
          FailureKind.providerLogout,
          'You are signed out of the app, but Google session cleanup needs another attempt.',
        );
      }
    }
    // Phase 1 creates no farm caches/listeners/reminders. Add their cleanup
    // before enabling farm data and account switching in Phase 2.
  });
}
