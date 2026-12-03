import 'academic_calendar.dart';

abstract interface class AcademicCalendarRepository {
  Future<List<CalendarYear>> years();
  Future<List<AcademicPeriodType>> types();
  Future<AcademicCalendar> calendar(String academicYearIdEnc);
}
