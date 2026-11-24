import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/mobile_session.dart';
import 'auth_controller.dart';

final mobileSessionsProvider = FutureProvider.autoDispose<List<MobileSession>>(
  (ref) => ref.watch(authRepositoryProvider).getMobileSessions(),
);

class MobileSessionActions {
  const MobileSessionActions(this.ref);
  final Ref ref;

  Future<void> revoke(String id) async {
    await ref.read(authRepositoryProvider).revokeMobileSession(id);
    ref.invalidate(mobileSessionsProvider);
  }

  Future<void> logoutOthers(String password) async {
    await ref.read(authRepositoryProvider).logoutOthers(password);
    ref.invalidate(mobileSessionsProvider);
  }

  Future<void> logoutAll(String password) async {
    await ref.read(authRepositoryProvider).logoutAll(password);
    await ref.read(authStateProvider.notifier).logout();
  }
}

final mobileSessionActionsProvider = Provider(MobileSessionActions.new);
