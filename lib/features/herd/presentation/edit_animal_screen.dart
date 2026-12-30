import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../application/herd_providers.dart';
import 'add_animal_screen.dart';

class EditAnimalScreen extends ConsumerWidget {
  const EditAnimalScreen({super.key, required this.animalId});
  final String animalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final animalAsync = ref.watch(animalByIdProvider(animalId));
    return animalAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AppCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    error is AppFailure
                        ? error.message
                        : 'Could not load animal for editing.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Try again',
                    onPressed: () =>
                        ref.invalidate(animalByIdProvider(animalId)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      data: (animal) {
        if (animal == null) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: AppButton(
                label: 'Back to Herd',
                onPressed: () => context.go(AppRoutes.herd),
              ),
            ),
          );
        }
        return AddAnimalScreen(editingAnimal: animal);
      },
    );
  }
}
