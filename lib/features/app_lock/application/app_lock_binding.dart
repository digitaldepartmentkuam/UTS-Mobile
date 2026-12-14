import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../../auth/application/auth_controller.dart';
import 'app_lock_controller.dart';

/// One inspection per process/container. Disabled protection preserves Welcome.
final appLockStartupProvider = FutureProvider<bool>((ref) async {
  final protected = await ref
      .read(appLockControllerProvider.notifier)
      .inspectStartup();
  if (!ref.mounted) return false;
  if (protected) await ref.read(authStateProvider.notifier).checkSession();
  return protected;
}, retry: (_, _) => null);

final appLockLoginRequestedProvider =
    NotifierProvider<AppLockLoginRequest, bool>(AppLockLoginRequest.new);

class AppLockLoginRequest extends Notifier<bool> {
  @override
  bool build() => false;
  void request() {
    state = true;
  }
}

/// Bind to the confirmed server session lifecycle, not to request ciphertext.
/// Neither studentID_Enc nor editable username is a stable local storage key.
final appLockBindingProvider = FutureProvider<void>((ref) async {
  final status = ref.watch(authStateProvider.select((state) => state.status));
  if (status != AuthStatus.authenticated) return;
  final generation = ref.read(sessionCoordinatorProvider).generation;
  final passwordLogin = ref.read(authStateProvider).fromPasswordLogin;
  final controller = ref.read(appLockControllerProvider.notifier);
  final account = await controller.bindSession(passwordLogin: passwordLogin);
  if (!ref.mounted ||
      !ref.read(sessionCoordinatorProvider).isCurrent(generation) ||
      ref.read(authStateProvider).status != AuthStatus.authenticated) {
    return;
  }
  if (account == null) return;
  await controller.attach(account, generation, passwordLogin: passwordLogin);
}, retry: (_, _) => null);
