import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/errors/app_failure.dart';

abstract interface class GoogleAuthClient {
  Future<AuthCredential> authenticate();
  Future<void> signOut();
}

class NativeGoogleAuthClient implements GoogleAuthClient {
  NativeGoogleAuthClient(this._google);
  final GoogleSignIn _google;
  Future<void>? _initialization;

  Future<void> _initialize() async {
    try {
      // Android obtains the web client ID from generated native resources.
      await (_initialization ??= _google.initialize());
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  @override
  Future<AuthCredential> authenticate() async {
    await _initialize();
    if (!_google.supportsAuthenticate()) {
      throw const AppFailure(
        FailureKind.configuration,
        'Google sign-in is not supported on this platform.',
      );
    }
    final account = await _google.authenticate();
    final token = account.authentication.idToken;
    if (token == null || token.isEmpty) {
      throw const AppFailure(
        FailureKind.configuration,
        'Google sign-in could not provide a valid credential.',
      );
    }
    // Credential stays inside the data layer and is never persisted or logged.
    return GoogleAuthProvider.credential(idToken: token);
  }

  @override
  Future<void> signOut() async {
    await _initialize();
    await _google.signOut();
  }
}
