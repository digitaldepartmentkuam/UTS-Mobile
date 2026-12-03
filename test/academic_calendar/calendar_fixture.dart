import 'dart:convert';
import 'dart:io';

import 'package:flutter_application_1/features/student/academic_calendar/data/academic_calendar_dto.dart';
import 'package:flutter_application_1/features/student/academic_calendar/domain/academic_calendar.dart';

Map<String, dynamic> calendarEnvelope() => jsonDecode(
  File('test/academic_calendar/fixtures/calendar.json').readAsStringSync(),
) as Map<String, dynamic>;
Map<String, dynamic> typesEnvelope() => jsonDecode(
  File('test/academic_calendar/fixtures/types.json').readAsStringSync(),
) as Map<String, dynamic>;
AcademicCalendar sampleCalendar() =>
    decodeAcademicCalendar(calendarEnvelope()['data']);
AcademicCalendar modifiedCalendar(void Function(Map<String, dynamic>) modify) {
  final data = calendarEnvelope()['data'] as Map<String, dynamic>;
  modify(data);
  return decodeAcademicCalendar(data);
}

List<AcademicPeriodType> sampleTypes() =>
    calendarRows(typesEnvelope()['data'], decodeCalendarType);
