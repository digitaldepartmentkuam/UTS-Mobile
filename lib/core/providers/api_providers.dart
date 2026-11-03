import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';

final sessionCoordinatorProvider = Provider<SessionCoordinator>((ref) {
  final coordinator = SessionCoordinator();
  ref.onDispose(coordinator.dispose);
  return coordinator;
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(
    coordinator: ref.watch(sessionCoordinatorProvider),
  );
  ref.onDispose(client.dispose);
  return client;
});

final dioProvider = Provider<Dio>((ref) {
  return ref.watch(apiClientProvider).dio;
});
