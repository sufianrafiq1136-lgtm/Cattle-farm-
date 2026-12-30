import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';

/// PDF geometry is in logical points. System insets remain device-owned.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.child,
    this.dark = false,
    this.safeBottom = true,
  });
  final Widget child;
  final bool dark;
  final bool safeBottom;
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
        .copyWith(
          systemNavigationBarColor: Colors.transparent,
          statusBarColor: Colors.transparent,
          systemNavigationBarContrastEnforced: false,
        ),
    child: Scaffold(
      backgroundColor: dark ? AppColors.textPrimary : AppColors.background,
      body: SafeArea(
        bottom: safeBottom,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class CowMascot extends StatelessWidget {
  const CowMascot({super.key, required this.width, this.mark = false});
  final double width;
  final bool mark;
  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      'assets/branding/cow-mascot.png',
      width: mark ? width * 1.204 : width,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
    if (!mark) return image;
    return Container(
      width: width,
      height: width,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(width * .38),
      ),
      child: OverflowBox(maxWidth: width * 1.204, child: image),
    );
  }
}

class AuthNotice extends StatelessWidget {
  const AuthNotice(this.message, {super.key, this.error = false});
  final String message;
  final bool error;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: error ? const Color(0xFFFEF2F2) : AppColors.informationSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: error ? AppColors.danger : AppColors.textSecondary,
        ),
      ),
    ),
  );
}

class AuthBackButton extends StatelessWidget {
  const AuthBackButton({super.key, required this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 44,
    height: 44,
    child: Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onPressed,
        child: const Tooltip(
          message: 'Back',
          child: Center(
            child: Icon(
              Icons.chevron_left_rounded,
              color: AppColors.primary,
              size: 26,
            ),
          ),
        ),
      ),
    ),
  );
}

class AuthFooter extends StatelessWidget {
  const AuthFooter({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.surface,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: child,
      ),
    ),
  );
}
