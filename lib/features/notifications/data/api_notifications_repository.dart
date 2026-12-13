import '../../../core/network/api_handler.dart';
import '../../../core/network/session_coordinator.dart';
import '../domain/notification_models.dart';
import '../domain/notifications_repository.dart';

/// Protected [ApiHandler]-репозиторий входящих и настроек уведомлений.
///
/// Использует те же endpoint-ы, что и сайт (`/api/notifications/**`), поэтому
/// настройки и правила доставки общие. Не создаёт собственный Dio.
class ApiNotificationsRepository implements NotificationsRepository {
  const ApiNotificationsRepository(this._handler);
  final ApiHandler _handler;

  static const _base = '/api/notifications';

  @override
  Future<InboxPage> list({
    NotificationScope scope = NotificationScope.all,
    NotificationCategory? category,
    int page = 1,
    int pageSize = 30,
    required String lang,
  }) => _guard(() async {
    final envelope = await _handler.getData<InboxPage>(
      _base,
      queryParameters: {
        'scope': scope.wire,
        'category': ?category?.id,
        'page': page,
        'pageSize': pageSize,
        'lang': lang,
      },
      options: protectedSessionOptions,
      decode: (data) => InboxPage.fromJson(_map(data)),
    );
    return envelope.data;
  });

  @override
  Future<InboxCount> count() => _guard(() async {
    final envelope = await _handler.getData<InboxCount>(
      '$_base/count',
      options: protectedSessionOptions,
      decode: (data) => InboxCount.fromJson(_map(data)),
    );
    return envelope.data;
  });

  @override
  Future<void> markRead(List<String> idsEnc) => _guard(() async {
    if (idsEnc.isEmpty) return;
    await _handler.postData<Object?>(
      '$_base/read',
      data: {'ids': idsEnc},
      options: protectedSessionOptions,
      decode: (data) => data,
      allowNullData: true,
    );
  });

  @override
  Future<void> markAllRead({NotificationCategory? category}) =>
      _guard(() async {
        await _handler.postData<Object?>(
          '$_base/read-all',
          data: {'category': category?.id},
          options: protectedSessionOptions,
          decode: (data) => data,
          allowNullData: true,
        );
      });

  @override
  Future<void> confirm(String idEnc) => _guard(() async {
    await _handler.postData<Object?>(
      '$_base/confirm',
      data: {'idEnc': idEnc},
      options: protectedSessionOptions,
      decode: (data) => data,
      allowNullData: true,
    );
  });

  @override
  Future<NotificationPrefs> getPrefs() => _guard(() async {
    final envelope = await _handler.getData<NotificationPrefs>(
      '$_base/prefs',
      options: protectedSessionOptions,
      decode: (data) => NotificationPrefs.fromJson(_map(data)),
    );
    return envelope.data;
  });

  @override
  Future<NotificationPrefs> savePrefs({
    Set<int>? muted,
    PushMode? pushMode,
    bool? quietEnabled,
    int? quietFrom,
    int? quietTo,
  }) => _guard(() async {
    final envelope = await _handler.postData<NotificationPrefs>(
      '$_base/prefs',
      data: {
        'muted': ?muted?.toList(),
        'pushMode': ?pushMode?.id,
        'quietEnabled': ?quietEnabled,
        'quietFrom': ?quietFrom,
        'quietTo': ?quietTo,
      },
      options: protectedSessionOptions,
      decode: (data) => NotificationPrefs.fromJson(_map(data)),
    );
    return envelope.data;
  });

  @override
  Future<void> registerDevice({
    required String token,
    required String platform,
    required String deviceKey,
    required int version,
    required String locale,
    String? appVersion,
  }) => _guard(() async {
    await _handler.postData<Object?>(
      '$_base/push/device',
      data: {
        'token': token,
        'platform': platform,
        'deviceKey': deviceKey,
        'version': version,
        'locale': locale,
        'appVersion': ?appVersion,
      },
      options: protectedSessionOptions,
      decode: (data) => data,
      allowNullData: true,
    );
  });

  @override
  Future<void> removeDevice(
    String token, {
    required String deviceKey,
    required int version,
  }) => _guard(() async {
    await _handler.postData<Object?>(
      '$_base/push/device/remove',
      data: {'token': token, 'deviceKey': deviceKey, 'version': version},
      options: protectedSessionOptions,
      decode: (data) => data,
      allowNullData: true,
    );
  });

  @override
  Future<bool> sendTestPush() async {
    try {
      await _handler.postData<Object?>(
        '$_base/push/device/test',
        options: protectedSessionOptions,
        decode: (data) => data,
        allowNullData: true,
      );
      return true;
    } on ApiEnvelopeException {
      // The server answered «no device accepted the push».
      return false;
    } on ApiTransportException catch (error) {
      final status = error.statusCode;
      if (status != null &&
          status >= 400 &&
          status < 500 &&
          status != 401 &&
          status != 403) {
        return false;
      }
      throw _failure(error);
    }
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on ApiTransportException catch (error) {
      throw _failure(error);
    } on ApiEnvelopeException catch (error) {
      throw NotificationsFailure(
        kind: NotificationsFailureKind.invalid,
        statusCode: error.statusCode,
      );
    } on FormatException {
      throw const NotificationsFailure(kind: NotificationsFailureKind.invalid);
    }
  }

  NotificationsFailure _failure(ApiTransportException error) {
    final status = error.statusCode;
    return NotificationsFailure(
      statusCode: status,
      kind: switch (error.kind) {
        ApiTransportFailureKind.invalidResponse =>
          NotificationsFailureKind.invalid,
        _ => switch (status) {
          401 => NotificationsFailureKind.unauthorized,
          403 => NotificationsFailureKind.forbidden,
          _ => NotificationsFailureKind.network,
        },
      },
    );
  }

  static Map<String, dynamic> _map(Object? data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const FormatException('Expected an object');
  }
}
