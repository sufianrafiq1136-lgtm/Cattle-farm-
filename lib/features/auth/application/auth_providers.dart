import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/firebase_providers.dart';
import '../data/firebase_auth_repository.dart';
import '../data/google_auth_client.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

final googleAuthClientProvider = Provider<GoogleAuthClient>(
  (ref) => NativeGoogleAuthClient(GoogleSignIn.instance),
);
final authRepositoryProvider = FutureProvider<AuthRepository>((ref) async {
  final auth = await ref.watch(firebaseAuthProvider.future);
  return FirebaseAuthRepository(
    auth: auth,
    google: ref.watch(googleAuthClientProvider),
  );
});
final authSessionProvider = StreamProvider<AuthUser?>((ref) async* {
  final repository = await ref.watch(authRepositoryProvider.future);
  yield* repository.sessionChanges();
});

final authActionsProvider = AsyncNotifierProvider<AuthActions, void>(
  AuthActions.new,
);

class AuthActions extends AsyncNotifier<void> {
  @override
  void build() {}

  Future<bool> _run(Future<void> Function(AuthRepository) action) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    try {
      await action(await ref.read(authRepositoryProvider.future));
      if (ref.mounted) state = const AsyncData(null);
      return true;
    } catch (error, stack) {
      if (ref.mounted) state = AsyncError(AppFailure.from(error), stack);
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String displayName,
  }) => _run(
    (repo) => repo.register(
      email: email,
      password: password,
      displayName: displayName,
    ),
  );
  Future<bool> signIn({required String email, required String password}) =>
      _run((repo) => repo.signIn(email: email, password: password));
  Future<bool> signInWithGoogle() => _run((repo) => repo.signInWithGoogle());
  Future<bool> sendVerificationEmail() =>
      _run((repo) => repo.sendVerificationEmail());
  Future<bool> refreshVerification() =>
      _run((repo) => repo.refreshVerification());
  Future<bool> sendPasswordResetEmail(String email) =>
      _run((repo) => repo.sendPasswordResetEmail(email));
  Future<bool> confirmPasswordReset({
    required String code,
    required String newPassword,
  }) => _run(
    (repo) => repo.confirmPasswordReset(code: code, newPassword: newPassword),
  );
  Future<bool> signOut() => _run((repo) => repo.signOut());
}
