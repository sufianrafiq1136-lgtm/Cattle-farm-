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

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, this.actionCode});

  /// Firebase out-of-band reset code, when opened from a validated action link.
  /// When absent, the screen guides users to complete reset on the Firebase-hosted
  /// email link page without simulating an insecure local reset.
  final String? actionCode;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _passwordVisible = false;
  bool _confirmVisible = false;
  bool _canSubmit = false;
  bool _completed = false;
  String? _mailError;

  bool get _hasActionCode => (widget.actionCode?.trim().isNotEmpty ?? false);

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _updateSubmitEnabled() {
    final enabled =
        AuthValidators.password(_passwordController.text, registration: true) ==
            null &&
        AuthValidators.confirmPassword(
              _confirmController.text,
              _passwordController.text,
            ) ==
            null;
    if (enabled != _canSubmit) setState(() => _canSubmit = enabled);
  }

  Future<void> _savePassword() async {
    if (!_hasActionCode || !_formKey.currentState!.validate()) return;
    final ok = await ref
        .read(authActionsProvider.notifier)
        .confirmPasswordReset(
          code: widget.actionCode!,
          newPassword: _passwordController.text,
        );
    if (ok && mounted) {
      setState(() => _completed = true);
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
              : 'Open your email app or webmail to open the password reset link.',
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
              'Open your email app or webmail to open the password reset link.',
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
                                'Reset password',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        if (_completed) ...[
                          const AuthNotice(
                            'Your password has been updated. You can now log in with your new password.',
                          ),
                        ] else if (_hasActionCode) ...[
                          Text(
                            'Choose a new password for your account.',
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 20),
                          Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AppTextField(
                                  label: 'New password',
                                  controller: _passwordController,
                                  validator: (value) => AuthValidators.password(
                                    value,
                                    registration: true,
                                  ),
                                  obscureText: !_passwordVisible,
                                  autofillHints: const [
                                    AutofillHints.newPassword,
                                  ],
                                  enabled: !isLoading,
                                  onChanged: (_) => _updateSubmitEnabled(),
                                  onFieldSubmitted: (_) =>
                                      FocusScope.of(context).nextFocus(),
                                  suffixIcon: IconButton(
                                    tooltip: _passwordVisible
                                        ? 'Hide password'
                                        : 'Show password',
                                    onPressed: () => setState(
                                      () =>
                                          _passwordVisible = !_passwordVisible,
                                    ),
                                    icon: Icon(
                                      _passwordVisible
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                AppTextField(
                                  label: 'Confirm new password',
                                  controller: _confirmController,
                                  validator: (value) =>
                                      AuthValidators.confirmPassword(
                                        value,
                                        _passwordController.text,
                                      ),
                                  obscureText: !_confirmVisible,
                                  autofillHints: const [
                                    AutofillHints.newPassword,
                                  ],
                                  enabled: !isLoading,
                                  onChanged: (_) => _updateSubmitEnabled(),
                                  onFieldSubmitted: (_) => _savePassword(),
                                  suffixIcon: IconButton(
                                    tooltip: _confirmVisible
                                        ? 'Hide confirm password'
                                        : 'Show confirm password',
                                    onPressed: () => setState(
                                      () => _confirmVisible = !_confirmVisible,
                                    ),
                                    icon: Icon(
                                      _confirmVisible
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.informationSurface,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Use at least 8 characters with one number.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ] else ...[
                          Text(
                            'Open the password reset link sent to your email to choose a new password securely on the hosted reset page.',
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.informationSurface,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Use at least 8 characters with one number when setting your new password.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          AppButton(
                            label: 'Open email app',
                            variant: AppButtonVariant.secondary,
                            onPressed: isLoading ? null : _openEmail,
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
                    child: _completed || !_hasActionCode
                        ? AppButton(
                            label: 'Back to log in',
                            onPressed: isLoading
                                ? null
                                : () => context.go(AppRoutes.login),
                          )
                        : AppButton(
                            label: 'Save new password',
                            isLoading: isLoading,
                            onPressed: _canSubmit && !isLoading
                                ? _savePassword
                                : null,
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
