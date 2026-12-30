import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cattle_farm/core/errors/app_failure.dart';
import 'package:cattle_farm/features/auth/application/auth_providers.dart';
import 'package:cattle_farm/features/auth/domain/auth_repository.dart';

class BlockingRepository extends Fake implements AuthRepository {
  final completion = Completer<void>();
  int calls = 0;
  @override
  Future<void> signIn({required String email, required String password}) {
    calls++;
    return completion.future;
  }
}

void main() {
  test(
    'duplicate submits are rejected and pending state is retained',
    () async {
      final repository = BlockingRepository();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWith((ref) async => repository),
        ],
      );
      addTearDown(container.dispose);
      final actions = container.read(authActionsProvider.notifier);
      final first = actions.signIn(
        email: 'test@example.test',
        password: 'password',
      );
      expect(container.read(authActionsProvider).isLoading, isTrue);
      expect(
        await actions.signIn(email: 'test@example.test', password: 'password'),
        isFalse,
      );
      await Future<void>.delayed(Duration.zero);
      expect(repository.calls, 1);
      repository.completion.complete();
      expect(await first, isTrue);
      expect(container.read(authActionsProvider).hasError, isFalse);
    },
  );
  test(
    'provider exposes safe failure and exits loading after failure',
    () async {
      final repository = BlockingRepository();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWith((ref) async => repository),
        ],
      );
      addTearDown(container.dispose);
      final request = container
          .read(authActionsProvider.notifier)
          .signIn(email: 'test@example.test', password: 'password');
      await Future<void>.delayed(Duration.zero);
      repository.completion.completeError(StateError('private diagnostic'));
      expect(await request, isFalse);
      final state = container.read(authActionsProvider);
      expect(state.isLoading, isFalse);
      expect(state.error, isA<AppFailure>());
      expect(state.error.toString(), isNot(contains('private diagnostic')));
    },
  );
}
