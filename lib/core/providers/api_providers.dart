import '../../features/auth/data/api_auth_repository.dart';
import '../../features/auth/domain/auth_repository.dart';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/maintenance_http.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/core/network/token_store.dart';
import 'package:flutter_application_1/core/security/device_identity_service.dart';
import 'package:flutter_application_1/core/security/mobile_device_info_service.dart';

import '../config/app_config_repository.dart';

final maintenanceHttpProvider = Provider<MaintenanceHttp>((ref) {
  final http = MaintenanceHttp();
  ref.onDispose(http.dispose);
  return http;
});

/// Владеет монотонным поколением пользовательской сессии приложения.
final sessionCoordinatorProvider = Provider<SessionCoordinator>((ref) {
  final coordinator = SessionCoordinator();
  ref.onDispose(coordinator.dispose);
  return coordinator;
});

final tokenStoreProvider = Provider<TokenStore>((ref) {
  return SecureTokenStore();
});

final deviceIdentityProvider = Provider<DeviceIdentityService>((ref) {
  return SecureDeviceIdentityService();
});

final mobileDeviceInfoProvider = Provider<MobileDeviceInfoService>((ref) {
  return PlatformMobileDeviceInfoService();
});

/// Создаёт единственный [ApiClient] для текущего поколения сессии.
final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(
    coordinator: ref.watch(sessionCoordinatorProvider),
    tokenStore: ref.watch(tokenStoreProvider),
    maintenanceHttp: ref.watch(maintenanceHttpProvider),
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

final appConfigRepositoryProvider = Provider<AppConfigRepository>((ref) {
  return AppConfigRepository(ref.watch(apiHandlerProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return ApiAuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(deviceIdentityProvider),
    ref.watch(mobileDeviceInfoProvider),
    ref.watch(apiHandlerProvider),
  );
});
