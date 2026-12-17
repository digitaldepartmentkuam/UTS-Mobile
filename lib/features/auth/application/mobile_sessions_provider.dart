import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/api_providers.dart';
import '../domain/mobile_session.dart';

final mobileSessionsProvider = FutureProvider.autoDispose<List<MobileSession>>(
  (ref) => ref.watch(authRepositoryProvider).getMobileSessions(),
);
