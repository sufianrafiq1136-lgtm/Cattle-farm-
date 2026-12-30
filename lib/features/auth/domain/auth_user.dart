/// Minimal session data. Tokens and SDK credentials never enter application state.
class AuthUser {
  const AuthUser({
    required this.uid,
    required this.emailVerified,
    this.email,
    this.displayName,
  });
  final String uid;
  final bool emailVerified;
  final String? email;
  final String? displayName;
}
