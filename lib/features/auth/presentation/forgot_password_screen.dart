import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/validation/auth_validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../application/auth_providers.dart';
import 'auth_layout.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _canSubmit = false;
  bool _sent = false;
  String? _mailError;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _updateSubmitEnabled() {
    final enabled = AuthValidators.email(_emailController.text) == null;
    if (enabled != _canSubmit) setState(() => _canSubmit = enabled);
  }

  Future<void> _sendResetLink() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await ref
        .read(authActionsProvider.notifier)
        .sendPasswordResetEmail(_emailController.text);
    if (ok && mounted) {
      setState(() {
        _sent = true;
        _mailError = null;
      });
    }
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
              : 'Open your email app or webmail to find the password reset link.',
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
              'Open your email app or webmail to find the password reset link.',
        );
      }
    }
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final actions = ref.watch(authActionsProvider);
    final isLoading = actions.isLoading;
    final authError = actions.hasError
        ? AppFailure.from(actions.error!).message
        : null;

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
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            AuthBackButton(
                              onPressed: isLoading ? null : _goBack,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Forgot password',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        Center(
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(27),
                            ),
                            child: const Icon(
                              Icons.lock_outline_rounded,
                              color: AppColors.surface,
                              size: 32,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Enter your registered email address. We will send you a password reset link.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 24),
                        Form(
                          key: _formKey,
                          child: AppTextField(
                            label: 'Email address',
                            controller: _emailController,
                            validator: AuthValidators.email,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            enabled: !isLoading,
                            onChanged: (_) => _updateSubmitEnabled(),
                            onFieldSubmitted: (_) => _sendResetLink(),
                          ),
                        ),
                        if (_sent) ...[
                          const SizedBox(height: AppSpacing.lg),
                          const AuthNotice(
                            'If an account exists for that email, a password reset link has been sent. Check your inbox and spam folder.',
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppButton(
                            label: 'Open email app',
                            variant: AppButtonVariant.secondary,
                            onPressed: isLoading ? null : _openEmail,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextButton(
                            onPressed: isLoading
                                ? null
                                : () => context.push(AppRoutes.resetPassword),
                            child: const Text('How password reset works'),
                          ),
                        ],
                        if (_mailError != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          AuthNotice(_mailError!),
                        ],
                        if (authError != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          AuthNotice(authError, error: true),
                        ],
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                  const Spacer(),
                  AuthFooter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppButton(
                          label: _sent
                              ? 'Send reset link again'
                              : 'Send reset link',
                          isLoading: isLoading,
                          onPressed: _canSubmit && !isLoading
                              ? _sendResetLink
                              : null,
                        ),
                        if (_sent) ...[
                          const SizedBox(height: 8),
                          AppButton(
                            label: 'Back to log in',
                            variant: AppButtonVariant.secondary,
                            onPressed: isLoading
                                ? null
                                : () => context.go(AppRoutes.login),
                          ),
                        ],
                      ],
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
