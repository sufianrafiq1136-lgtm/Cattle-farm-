import 'auth_user.dart';

abstract interface class AuthRepository {
  Stream<AuthUser?> sessionChanges();
  Future<void> register({
    required String email,
    required String password,
    required String displayName,
  });
  Future<void> signIn({required String email, required String password});
  Future<void> signInWithGoogle();
  Future<void> sendVerificationEmail();
  Future<void> refreshVerification();
  Future<void> sendPasswordResetEmail(String email);
  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  });
  Future<void> signOut();
}
