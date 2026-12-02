import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';

import '../domain/mobile_session.dart';
import '../domain/auth_failure.dart';
import 'auth_controller.dart';

final mobileSessionsProvider = FutureProvider.autoDispose<List<MobileSession>>(
  (ref) => ref.watch(authRepositoryProvider).getMobileSessions(),
);

class MobileSessionActions {
  MobileSessionActions(this.ref);
  final Ref ref;
  DateTime? _retryAt;
  int? _retryGeneration;

  Future<void> _guard(Future<void> Function() action) async {
    final generation = ref.read(sessionCoordinatorProvider).generation;
    if (_retryGeneration == generation &&
        _retryAt?.isAfter(DateTime.now().toUtc()) == true) {
      throw AuthFailure(
        AuthFailureType.rateLimited,
        retryAfter:
            (_retryAt!.difference(DateTime.now().toUtc()).inMilliseconds / 1000)
                .ceil(),
      );
    }
    try {
      await action();
    } on AuthFailure catch (failure) {
      if (failure.retryAfter != null &&
          ref.mounted &&
          ref.read(sessionCoordinatorProvider).isCurrent(generation)) {
        _retryGeneration = generation;
        _retryAt = DateTime.now().toUtc().add(
          Duration(seconds: failure.retryAfter!),
        );
      }
      rethrow;
    }
  }

  Future<void> revoke(String id, {bool isCurrent = false}) async {
    final coordinator = ref.read(sessionCoordinatorProvider);
    final generation = coordinator.generation;
    await _guard(
      () => ref.read(authRepositoryProvider).revokeMobileSession(id),
    );
    if (!coordinator.isCurrent(generation)) return;
    if (isCurrent) {
      await ref.read(authStateProvider.notifier).endLocalSession(generation);
      return;
    }
    ref.invalidate(mobileSessionsProvider);
  }

  Future<void> logoutOthers(String password) async {
    final coordinator = ref.read(sessionCoordinatorProvider);
    final generation = coordinator.generation;
    await _guard(() => ref.read(authRepositoryProvider).logoutOthers(password));
    if (!coordinator.isCurrent(generation)) return;
    ref.invalidate(mobileSessionsProvider);
  }

  Future<void> logoutAll(String password) async {
    final coordinator = ref.read(sessionCoordinatorProvider);
    final generation = coordinator.generation;
    await _guard(() => ref.read(authRepositoryProvider).logoutAll(password));
    if (!coordinator.isCurrent(generation)) return;
    await ref.read(authStateProvider.notifier).endLocalSession(generation);
  }
}

final mobileSessionActionsProvider = Provider(MobileSessionActions.new);
