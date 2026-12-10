enum AdmissionEventType {
  documentSubmission,
  entranceExam,
  consultation,
  resultsPublication,
  other,
}

class AdmissionEvent {
  AdmissionEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.startDate,
    required this.endDate,
    required this.type,
    this.location,
    this.academicYearId,
    this.color = 0xFF1677FF,
  }) : assert(!endDate.isBefore(startDate));

  final String id;
  final String? academicYearId;
  final int color;
  final String title;
  final String description;
  final DateTime startDate;
  final DateTime endDate;
  final AdmissionEventType type;
  final String? location;

  bool occursOn(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }
}
