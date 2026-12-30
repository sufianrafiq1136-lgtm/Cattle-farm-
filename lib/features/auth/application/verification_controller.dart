import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_failure.dart';
import 'auth_providers.dart';

final verificationControllerProvider =
    NotifierProvider<VerificationController, VerificationState>(
      VerificationController.new,
    );

class VerificationState {
  const VerificationState({
    this.busy = false,
    this.sent = false,
    this.nextSendAt,
    this.message,
    this.error = false,
  });
  final bool busy;
  final bool sent;
  final DateTime? nextSendAt;
  final String? message;
  final bool error;
  int remaining(DateTime now) {
    final ms = nextSendAt?.difference(now).inMilliseconds ?? 0;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }
}

class VerificationController extends Notifier<VerificationState> {
  // Kept across navigation for this app session; keyed by user, never by token.
  final Map<String, DateTime> _deadlines = {};
  final Set<String> _sent = {};
  @override
  VerificationState build() {
    final uid = ref.watch(
      authSessionProvider.select((session) => session.asData?.value?.uid),
    );
    return VerificationState(
      nextSendAt: _deadlines[uid],
      sent: _sent.contains(uid),
    );
  }

  Future<void> send() async {
    final uid = ref.read(authSessionProvider).asData?.value?.uid;
    if (uid == null || state.busy || state.remaining(DateTime.now()) > 0) {
      return;
    }
    final deadline = DateTime.now().add(const Duration(seconds: 60));
    _deadlines[uid] = deadline;
    state = VerificationState(
      busy: true,
      sent: _sent.contains(uid),
      nextSendAt: deadline,
    );
    try {
      final repo = await ref.read(authRepositoryProvider.future);
      await repo.sendVerificationEmail();
      _sent.add(uid);
      if (!_isCurrent(uid)) return;
      state = VerificationState(
        sent: true,
        nextSendAt: deadline,
        message: 'Verification email sent. Check your inbox and spam folder.',
      );
    } catch (error) {
      if (!_isCurrent(uid)) return;
      state = VerificationState(
        sent: _sent.contains(uid),
        nextSendAt: deadline,
        error: true,
        message: AppFailure.from(error).message,
      );
    }
  }

  bool _isCurrent(String uid) =>
      ref.mounted && ref.read(authSessionProvider).asData?.value?.uid == uid;
  Future<void> refresh({bool automatic = false}) async {
    final uid = ref.read(authSessionProvider).asData?.value?.uid;
    if (uid == null || state.busy) return;
    final old = state;
    state = VerificationState(
      busy: true,
      sent: old.sent,
      nextSendAt: old.nextSendAt,
    );
    try {
      final repo = await ref.read(authRepositoryProvider.future);
      await repo.refreshVerification();
      if (!_isCurrent(uid)) return;
      state = VerificationState(
        sent: old.sent,
        nextSendAt: old.nextSendAt,
        message: automatic
            ? null
            : 'If you have opened the link, verification will update here. Otherwise, check your inbox or request a new link.',
      );
    } catch (error) {
      if (!_isCurrent(uid)) return;
      state = VerificationState(
        sent: old.sent,
        nextSendAt: old.nextSendAt,
        error: true,
        message: AppFailure.from(error).message,
      );
    }
  }
}
