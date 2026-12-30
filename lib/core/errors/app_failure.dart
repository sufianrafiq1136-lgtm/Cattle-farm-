import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

enum FailureKind {
  validation,
  cancelled,
  network,
  invalidCredentials,
  tooManyRequests,
  permissionDenied,
  configuration,
  verificationDelivery,
  providerLogout,
  unknown,
}

/// Only allowlisted messages reach UI. Never expose SDK exception details.
class AppFailure implements Exception {
  const AppFailure(this.kind, this.message);
  final FailureKind kind;
  final String message;

  static AppFailure from(Object error) {
    if (error is AppFailure) return error;
    if (error is GoogleSignInException) {
      return switch (error.code) {
        GoogleSignInExceptionCode.canceled => const AppFailure(
          FailureKind.cancelled,
          'Google sign-in was cancelled.',
        ),
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError =>
          const AppFailure(
            FailureKind.configuration,
            'Google sign-in configuration needs to be checked.',
          ),
        _ => const AppFailure(
          FailureKind.unknown,
          'Google sign-in could not be completed. Please try again.',
        ),
      };
    }
    if (error is FirebaseException) {
      return switch (error.code) {
        'network-request-failed' || 'unavailable' => const AppFailure(
          FailureKind.network,
          'Check your connection and try again.',
        ),
        'expired-action-code' || 'invalid-action-code' => const AppFailure(
          FailureKind.validation,
          'This verification link has expired or is invalid. Request a new verification email and use the newest link.',
        ),
        'user-token-expired' || 'requires-recent-login' => const AppFailure(
          FailureKind.invalidCredentials,
          'Your session has expired. Sign out and sign in again.',
        ),
        'invalid-email' => const AppFailure(
          FailureKind.validation,
          'Enter a valid email address.',
        ),
        'weak-password' => const AppFailure(
          FailureKind.validation,
          'Choose a stronger password.',
        ),
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' ||
        'user-disabled' => const AppFailure(
          FailureKind.invalidCredentials,
          'Unable to sign in with these details.',
        ),
        'email-already-in-use' ||
        'account-exists-with-different-credential' => const AppFailure(
          FailureKind.invalidCredentials,
          'Unable to create this account. Try signing in or resetting your password.',
        ),
        'too-many-requests' || 'quota-exceeded' => const AppFailure(
          FailureKind.tooManyRequests,
          'Too many attempts. Please try again later.',
        ),
        'permission-denied' || 'unauthenticated' => const AppFailure(
          FailureKind.permissionDenied,
          'You do not have access to this data.',
        ),
        'operation-not-allowed' ||
        'invalid-api-key' ||
        'app-not-authorized' => const AppFailure(
          FailureKind.configuration,
          'This service needs configuration before it can be used.',
        ),
        _ => const AppFailure(
          FailureKind.unknown,
          'The request could not be completed. Please try again.',
        ),
      };
    }
    return const AppFailure(
      FailureKind.unknown,
      'Something went wrong. Please try again.',
    );
  }

  @override
  String toString() => 'AppFailure(${kind.name})';
}
