import '../../../../core/network/api_handler.dart';
import '../../../../core/network/session_coordinator.dart';
import '../domain/academic_calendar.dart';
import '../domain/academic_calendar_failure.dart';
import '../domain/academic_calendar_repository.dart';
import 'academic_calendar_dto.dart';

class ApiAcademicCalendarRepository implements AcademicCalendarRepository {
  const ApiAcademicCalendarRepository(this._handler);
  final ApiHandler _handler;

  Future<T> _get<T>(
    String path,
    T Function(Object?) decode, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final response = await _handler.request<Object?>(
        path,
        method: 'GET',
        queryParameters: query,
        options: protectedSessionOptions,
      );
      final body = calendarObject(response.data);
      if (body['success'] is! bool ||
          body['status'] is! int ||
          body['message'] is! String) {
        throw const FormatException('Invalid envelope');
      }
      final status = body['status'] as int;
      if (body['success'] != true || status < 200 || status >= 300) {
        throw AcademicCalendarFailure(
          _status(status, calendar: path.endsWith('/me/full')),
        );
      }
      return decode(body['data']);
    } on ApiTransportException catch (error) {
      throw AcademicCalendarFailure(switch (error.kind) {
        ApiTransportFailureKind.timeout => CalendarFailureKind.timeout,
        ApiTransportFailureKind.connection => CalendarFailureKind.offline,
        ApiTransportFailureKind.invalidResponse =>
          CalendarFailureKind.malformed,
        ApiTransportFailureKind.cancelled => CalendarFailureKind.cancelled,
        ApiTransportFailureKind.http => _status(
          error.statusCode,
          calendar: path.endsWith('/me/full'),
        ),
        _ => CalendarFailureKind.unknown,
      });
    } on FormatException {
      throw const AcademicCalendarFailure(CalendarFailureKind.malformed);
    } on TypeError {
      throw const AcademicCalendarFailure(CalendarFailureKind.malformed);
    }
  }

  CalendarFailureKind _status(int? status, {required bool calendar}) =>
      switch (status) {
        400 => CalendarFailureKind.invalidRequest,
        401 => CalendarFailureKind.unauthorized,
        403 => CalendarFailureKind.unavailable,
        404 when calendar => CalendarFailureKind.unassigned,
        409 => CalendarFailureKind.groupUnresolved,
        429 => CalendarFailureKind.rateLimited,
        int code when code >= 500 => CalendarFailureKind.server,
        _ => CalendarFailureKind.unknown,
      };

  @override
  Future<List<CalendarYear>> years() => _get(
    '/api/academicyear/all',
    (data) => calendarRows(data, decodeCalendarYear),
  );
  @override
  Future<List<AcademicPeriodType>> types() => _get(
    '/api/timetable/academic-calendar/period-types/options',
    (data) => calendarRows(data, decodeCalendarType),
  );
  @override
  Future<AcademicCalendar> calendar(String academicYearIdEnc) =>
      _get('/api/timetable/academic-calendar/me/full', (data) {
        final calendar = decodeAcademicCalendar(data);
        if (calendar.yearId != academicYearIdEnc) {
          throw const FormatException('Wrong academic year');
        }
        return calendar;
      }, query: {'academicYearIdEnc': academicYearIdEnc});
}
