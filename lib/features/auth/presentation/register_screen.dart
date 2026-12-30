import 'package:flutter/material.dart';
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

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _passwordVisible = false;
  bool _confirmVisible = false;
  bool _canSubmit = false;
  bool _confirmMismatch = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _updateSubmitEnabled() {
    final mismatch =
        _confirmController.text.isNotEmpty &&
        _confirmController.text != _passwordController.text;
    final enabled =
        AuthValidators.displayName(_nameController.text) == null &&
        AuthValidators.email(_emailController.text) == null &&
        AuthValidators.password(_passwordController.text, registration: true) ==
            null &&
        AuthValidators.confirmPassword(
              _confirmController.text,
              _passwordController.text,
            ) ==
            null;
    if (enabled != _canSubmit || mismatch != _confirmMismatch) {
      setState(() {
        _canSubmit = enabled;
        _confirmMismatch = mismatch;
      });
    }
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    await ref
        .read(authActionsProvider.notifier)
        .register(
          email: _emailController.text,
          password: _passwordController.text,
          displayName: _nameController.text,
        );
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
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            AuthBackButton(
                              onPressed: isLoading ? null : _goBack,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Create account',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'It takes about a minute',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w400,
                                          color: AppColors.textSecondary,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Form(
                          key: _formKey,
                          autovalidateMode: _confirmMismatch
                              ? AutovalidateMode.always
                              : AutovalidateMode.disabled,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppTextField(
                                label: 'Full name',
                                controller: _nameController,
                                validator: AuthValidators.displayName,
                                keyboardType: TextInputType.name,
                                autofillHints: const [AutofillHints.name],
                                enabled: !isLoading,
                                onChanged: (_) => _updateSubmitEnabled(),
                                onFieldSubmitted: (_) =>
                                    FocusScope.of(context).nextFocus(),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              AppTextField(
                                label: 'Email address',
                                controller: _emailController,
                                validator: AuthValidators.email,
                                keyboardType: TextInputType.emailAddress,
                                autofillHints: const [AutofillHints.email],
                                enabled: !isLoading,
                                onChanged: (_) => _updateSubmitEnabled(),
                                onFieldSubmitted: (_) =>
                                    FocusScope.of(context).nextFocus(),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              AppTextField(
                                label: 'Password',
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
                                    () => _passwordVisible = !_passwordVisible,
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
                                label: 'Confirm password',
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
                                onFieldSubmitted: (_) => _register(),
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
                    child: AppButton(
                      label: 'Create account',
                      isLoading: isLoading,
                      onPressed: _canSubmit && !isLoading ? _register : null,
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
