import 'package:flutter/foundation.dart';

import '../../../../core/network/api_handler.dart';
import '../../../../core/network/session_coordinator.dart';
import '../../grade_journal/domain/grade_journal_models.dart';
import '../domain/attestation_models.dart';
import '../domain/grades_failure.dart';
import '../domain/grades_repository.dart';
import 'grades_dto.dart';

/// Protected ApiHandler-репозиторий оценок студента.
///
/// Идентификаторы содержат `+`, `/` и `=`, поэтому передаются только через
/// `queryParameters`. HTTP 401 обрабатывает общий поток завершения сессии.
class ApiGradesRepository implements GradesRepository {
  const ApiGradesRepository(this._handler);

  final ApiHandler _handler;

  @override
  Future<AttestationOverview> fetchAttestation({String? termIdEnc}) {
    final term = _id(termIdEnc);
    return _guard('attestation', () async {
      final envelope = await _handler.getData<AttestationOverview>(
        '/api/grades/student',
        queryParameters: term == null ? null : {'termIdEnc': term},
        decode: parseAttestation,
        options: protectedSessionOptions,
      );
      final overview = envelope.data;
      // Ответ другого семестра нельзя показать под выбранным.
      if (term != null &&
          overview.termIdEnc != null &&
          overview.termIdEnc != term) {
        throw const FormatException('Unexpected term');
      }
      return overview;
    });
  }

  @override
  Future<GradeJournal> fetchJournal({
    required String subjectIdEnc,
    String? termIdEnc,
  }) {
    final subject = _id(subjectIdEnc);
    if (subject == null) {
      return Future.error(const GradesFailure(GradesFailureKind.notFound));
    }
    final term = _id(termIdEnc);
    return _guard('journal', () async {
      final envelope = await _handler.getData<GradeJournal>(
        '/api/grades/student/subject',
        queryParameters: {'subjectIdEnc': subject, 'termIdEnc': ?term},
        decode: parseJournal,
        options: protectedSessionOptions,
      );
      return envelope.data;
    });
  }

  String? _id(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  Future<T> _guard<T>(String operation, Future<T> Function() request) async {
    try {
      return await request();
    } on GradesFailure {
      rethrow;
    } on ApiEnvelopeException catch (error) {
      throw _log(operation, _failure(error.statusCode, error.details.code));
    } on ApiTransportException catch (error) {
      final failure = switch (error.kind) {
        ApiTransportFailureKind.http => _failure(
          error.statusCode,
          error.details.code,
        ),
        ApiTransportFailureKind.timeout => const GradesFailure(
          GradesFailureKind.timeout,
        ),
        ApiTransportFailureKind.connection || ApiTransportFailureKind.tls =>
          const GradesFailure(GradesFailureKind.network),
        ApiTransportFailureKind.invalidResponse => const GradesFailure(
          GradesFailureKind.invalidResponse,
        ),
        ApiTransportFailureKind.cancelled || ApiTransportFailureKind.unknown =>
          const GradesFailure(GradesFailureKind.unknown),
      };
      throw _log(operation, failure);
    } on FormatException {
      throw _log(
        operation,
        const GradesFailure(GradesFailureKind.invalidResponse),
      );
    }
  }

  GradesFailure _failure(int? status, String? code) => GradesFailure(
    GradesFailure.classify(status, code),
    statusCode: status,
    code: code,
  );

  GradesFailure _log(String operation, GradesFailure failure) {
    debugPrint('GRADES $operation failed: $failure');
    return failure;
  }
}
