import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../application/auth_providers.dart';
import '../application/verification_controller.dart';
import 'auth_layout.dart';

class EmailVerificationScreen extends ConsumerStatefulWidget {
  const EmailVerificationScreen({super.key});
  @override
  ConsumerState<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState
    extends ConsumerState<EmailVerificationScreen>
    with WidgetsBindingObserver {
  Timer? _clock;
  bool _foreground = true;
  String? _mailError;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _foreground) setState(() {});
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) {
      ref
          .read(verificationControllerProvider.notifier)
          .refresh(automatic: true);
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _openEmail() async {
    try {
      final opened = await const MethodChannel(
        'cattle_farm/email',
      ).invokeMethod<bool>('openInbox');
      if (mounted) {
        setState(
          () => _mailError = opened == true
              ? null
              : 'Open your email app or webmail to find the verification link.',
        );
      }
    } on PlatformException catch (_) {
      if (mounted) {
        setState(
          () => _mailError =
              'Could not open email. Please open your email app or webmail manually.',
        );
      }
    } on MissingPluginException catch (_) {
      if (mounted) {
        setState(
          () => _mailError =
              'Open your email app or webmail to find the verification link.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(verificationControllerProvider);
    final actions = ref.watch(authActionsProvider);
    final remaining = state.remaining(DateTime.now());
    final busy = state.busy || actions.isLoading;
    return AuthLayout(
      safeBottom: false,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Verify your email',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Open the verification link in the email for your signed-in account.',
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 24),
                        const Center(child: CowMascot(width: 100, mark: true)),
                        const SizedBox(height: 24),
                        if (state.message != null)
                          AuthNotice(state.message!, error: state.error),
                        if (_mailError != null) AuthNotice(_mailError!),
                        if (actions.hasError)
                          AuthNotice(
                            AppFailure.from(actions.error!).message,
                            error: true,
                          ),
                        const SizedBox(height: 16),
                        AppButton(
                          label: remaining > 0
                              ? 'Resend in ${remaining}s'
                              : state.sent
                              ? 'Resend verification email'
                              : 'Send verification email',
                          variant: AppButtonVariant.secondary,
                          isLoading: state.busy,
                          onPressed: busy || remaining > 0
                              ? null
                              : () => ref
                                    .read(
                                      verificationControllerProvider.notifier,
                                    )
                                    .send(),
                        ),
                        const SizedBox(height: 12),
                        AppButton(
                          label: 'Open email app',
                          variant: AppButtonVariant.secondary,
                          onPressed: busy ? null : _openEmail,
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Link expired or invalid? Request a new email after the countdown and use the newest link. Verification is completed securely on the email link page.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Container(
                    color: AppColors.surface,
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppButton(
                              label: 'I have verified my email',
                              isLoading: state.busy,
                              onPressed: busy
                                  ? null
                                  : () => ref
                                        .read(
                                          verificationControllerProvider
                                              .notifier,
                                        )
                                        .refresh(),
                            ),
                            const SizedBox(height: 4),
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => ref
                                        .read(authActionsProvider.notifier)
                                        .signOut(),
                              child: const Text('Change account / Sign out'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
