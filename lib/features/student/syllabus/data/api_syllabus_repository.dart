import 'package:flutter_application_1/features/student/syllabus/data/syllabus_json.dart';
import 'package:flutter_application_1/features/student/syllabus/data/syllabus_dto.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/network/api_handler.dart';
import '../../../../core/network/session_coordinator.dart';
import '../domain/syllabus_failure.dart';
import '../domain/syllabus_models.dart';
import '../domain/syllabus_repository.dart';

/// Protected ApiHandler-репозиторий силлабусов.
///
/// Все запросы идут через общий Dio с `protectedSessionOptions`, поэтому HTTP 401
/// обрабатывается централизованным потоком завершения сессии.
class ApiSyllabusRepository implements SyllabusRepository {
  const ApiSyllabusRepository(this._handler);

  final ApiHandler _handler;

  @override
  Future<List<SyllabusListItem>> listSyllabi() => _guard('list', () async {
    final envelope = await _handler.getData<List<SyllabusListItem>>(
      '/api/syllabus/student/list',
      decode: (data) {
        final items = data is List ? data : jsonMap(data)?['items'];
        if (items is! List) {
          throw const FormatException('Syllabus list has no items');
        }
        final parsed = SyllabusListItemDto.parseAll(items);
        if (parsed.length != items.length) {
          debugPrint(
            'SYLLABUS list: skipped ${items.length - parsed.length} item(s) without subjectID_Enc',
          );
        }
        return parsed;
      },
      options: protectedSessionOptions,
    );
    return envelope.data;
  });

  @override
  Future<StudentSyllabusList> listPlan({int? semester}) =>
      _guard('plan', () async {
        final envelope = await _handler.getData<StudentSyllabusList>(
          '/api/syllabus/student/list',
          queryParameters: semester == null ? null : {'semester': semester},
          decode: (data) {
            final map = jsonMap(data);
            if (map == null) {
              throw const FormatException('Study plan is not an object');
            }
            return StudentSyllabusListDto.fromJson(map);
          },
          options: protectedSessionOptions,
        );
        return envelope.data;
      });

  @override
  Future<SyllabusDetails> getSyllabus(String syllabusIdEnc) {
    final id = syllabusIdEnc.trim();
    if (id.isEmpty) {
      return Future<SyllabusDetails>.error(
        const SyllabusFailure(SyllabusFailureKind.notFound),
      );
    }
    return _guard('view', () async {
      final envelope = await _handler.getData<SyllabusDetails>(
        // Идентификатор в сегменте пути: encodeComponent кодирует пробелы как %20 (а не как `+`).
        '/api/syllabus/student/view/${Uri.encodeComponent(id)}',
        decode: (data) {
          final map = jsonMap(data);
          if (map == null) {
            throw const FormatException('Syllabus data is not an object');
          }
          return SyllabusDetailsDto.fromJson(map);
        },
        options: protectedSessionOptions,
      );
      return envelope.data;
    });
  }

  /// Преобразует сетевые и разборочные ошибки в `SyllabusFailure` и пишет технические
  /// детали в Debug Console (без тела ответа, токенов и cookie).
  Future<T> _guard<T>(String operation, Future<T> Function() request) async {
    try {
      return await request();
    } on ApiEnvelopeException catch (error) {
      final status = error.statusCode;
      throw _log(
        operation,
        SyllabusFailure(
          _kindForStatus(status) ?? SyllabusFailureKind.rejected,
          statusCode: status,
          requestId: error.requestId,
          serverMessage: error.message,
        ),
      );
    } on ApiTransportException catch (error) {
      throw _log(
        operation,
        _transportFailure(error),
        detail:
            'transport=${error.kind.name} '
            'dio=${error.source?.type.name} '
            'cause=${error.source?.error?.runtimeType}',
      );
    } catch (error, stackTrace) {
      debugPrint('SYLLABUS $operation: unexpected ${error.runtimeType}');
      debugPrintStack(stackTrace: stackTrace, label: 'SYLLABUS $operation');
      throw _log(operation, const SyllabusFailure(SyllabusFailureKind.unknown));
    }
  }

  SyllabusFailure _transportFailure(ApiTransportException error) {
    final status = error.statusCode;
    final kind = switch (error.kind) {
      ApiTransportFailureKind.http =>
        _kindForStatus(status) ?? SyllabusFailureKind.rejected,
      ApiTransportFailureKind.timeout => SyllabusFailureKind.timeout,
      ApiTransportFailureKind.connection ||
      ApiTransportFailureKind.tls => SyllabusFailureKind.network,
      ApiTransportFailureKind.cancelled => SyllabusFailureKind.cancelled,
      ApiTransportFailureKind.invalidResponse =>
        SyllabusFailureKind.invalidResponse,
      ApiTransportFailureKind.unknown => SyllabusFailureKind.unknown,
    };
    return SyllabusFailure(
      kind,
      statusCode: status,
      serverMessage: error.message,
    );
  }

  SyllabusFailureKind? _kindForStatus(int? status) => switch (status) {
    401 => SyllabusFailureKind.unauthorized,
    403 => SyllabusFailureKind.forbidden,
    404 => SyllabusFailureKind.notFound,
    final int code when code >= 500 => SyllabusFailureKind.server,
    _ => null,
  };

  SyllabusFailure _log(
    String operation,
    SyllabusFailure failure, {
    String? detail,
  }) {
    debugPrint(
      'SYLLABUS $operation failed: kind=${failure.kind.name} '
      'status=${failure.statusCode} requestId=${failure.requestId}'
      '${detail == null ? '' : ' $detail'}',
    );
    return failure;
  }
}
