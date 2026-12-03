enum CalendarFailureKind {
  invalidRequest,
  unauthorized,
  unavailable,
  unassigned,
  groupUnresolved,
  rateLimited,
  server,
  offline,
  timeout,
  malformed,
  cancelled,
  unknown,
}

class AcademicCalendarFailure implements Exception {
  const AcademicCalendarFailure(this.kind);
  final CalendarFailureKind kind;
}
