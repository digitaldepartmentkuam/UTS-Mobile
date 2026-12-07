import 'dart:async';

import 'package:dio/dio.dart';

import '../../../../core/network/api_handler.dart';
import '../../../../core/network/network_limits.dart';
import '../domain/admission_event.dart';

class AdmissionCalendarFailure implements Exception {
  const AdmissionCalendarFailure(this.code, {this.retryAt});
  final String code;
  final DateTime? retryAt;
}

DateTime admissionDate(Object? value) {
  if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    throw const FormatException('Expected date only');
  }
  final parts = value.split('-').map(int.parse).toList();
  final date = DateTime(parts[0], parts[1], parts[2]);
  if (date.year != parts[0] || date.month != parts[1] || date.day != parts[2]) {
    throw const FormatException('Invalid date');
  }
  return date;
}

AdmissionEvent decodeAdmissionEvent(Object? value) {
  if (value is! Map) throw const FormatException('Expected event');
  String text(String key) {
    final result = value[key];
    if (result is! String || result.trim().isEmpty) throw FormatException(key);
    return result;
  }

  final color = text('color');
  if (!RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(color)) {
    throw const FormatException('Invalid color');
  }
  final start = admissionDate(value['startDate']);
  final end = admissionDate(value['endDate']);
  if (end.isBefore(start)) throw const FormatException('Reversed period');
  final description = value['description'];
  if (description != null && description is! String) {
    throw const FormatException('Invalid description');
  }
  return AdmissionEvent(
    id: text('id_Enc'),
    academicYearId: text('academicYearID_Enc'),
    title: text('title'),
    description: description as String? ?? '',
    startDate: start,
    endDate: end,
    type: AdmissionEventType.other,
    color: 0xFF000000 | int.parse(color.substring(1), radix: 16),
  );
}

class ApiAdmissionCalendarRepository {
  ApiAdmissionCalendarRepository(
    this.handler, {
    this.deadline = NetworkLimits.publicOperationTimeout,
  });
  final ApiHandler handler;
  final Duration deadline;

  Future<List<AdmissionEvent>> events(String? year) async {
    final cancel = CancelToken();
    try {
      final response = await handler
          .request<Object?>(
            '/api/admissions/public/calendar',
            method: 'GET',
            queryParameters: {'academicYearIdEnc': ?year},
            options: Options(),
            cancelToken: cancel,
          )
          .timeout(
            deadline,
            onTimeout: () {
              cancel.cancel('Calendar deadline exceeded');
              throw const AdmissionCalendarFailure('timeout');
            },
          );
      final body = response.data;
      if (body is! Map || body['success'] != true || body['data'] is! List) {
        throw const FormatException('Invalid calendar envelope');
      }
      final events = (body['data'] as List).map(decodeAdmissionEvent).toList();
      if (year != null && events.any((event) => event.academicYearId != year)) {
        throw const FormatException('Wrong academic year');
      }
      return events;
    } on ApiTransportException catch (error) {
      final delay = error.details.retryAfter;
      throw AdmissionCalendarFailure(
        error.details.code ?? 'network',
        retryAt: delay == null
            ? null
            : DateTime.now().toUtc().add(Duration(seconds: delay)),
      );
    } on FormatException {
      throw const AdmissionCalendarFailure('malformed');
    }
  }
}
