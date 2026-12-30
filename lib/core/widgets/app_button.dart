import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum AppButtonVariant { primary, secondary, destructive }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.variant = AppButtonVariant.primary,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final AppButtonVariant variant;
  @override
  Widget build(BuildContext context) {
    final content = isLoading
        ? Semantics(
            label: '$label in progress',
            liveRegion: true,
            child: const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        : Text(label, textAlign: TextAlign.center);
    return SizedBox(
      width: double.infinity,
      child: variant == AppButtonVariant.secondary
          ? OutlinedButton(
              onPressed: isLoading ? null : onPressed,
              child: content,
            )
          : FilledButton(
              style: variant == AppButtonVariant.destructive
                  ? FilledButton.styleFrom(
                      backgroundColor: AppColors.destructiveAction,
                    )
                  : null,
              onPressed: isLoading ? null : onPressed,
              child: content,
            ),
    );
  }
}
