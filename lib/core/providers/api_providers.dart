import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';

/// Владеет монотонным поколением пользовательской сессии приложения.
final sessionCoordinatorProvider = Provider<SessionCoordinator>((ref) {
  final coordinator = SessionCoordinator();
  ref.onDispose(coordinator.dispose);
  return coordinator;
});

/// Создаёт единственный [ApiClient] для текущего поколения сессии.
final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(
    coordinator: ref.watch(sessionCoordinatorProvider),
  );
  ref.onDispose(client.dispose);
  return client;
});

/// Предоставляет настроенный Dio для endpoint-ов со специальной семантикой.
final dioProvider = Provider<Dio>((ref) {
  return ref.watch(apiClientProvider).dio;
});

/// Предоставляет общий envelope/transport handler поверх того же Dio.
final apiHandlerProvider = Provider<ApiHandler>((ref) {
  return ApiHandler(ref.watch(dioProvider));
});
