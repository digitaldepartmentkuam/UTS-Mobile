import 'schedule_models.dart';

/// Display adapter only. Wave identifiers are never attendance session IDs.
class ExamSession extends TimetableSession {
  ExamSession._(Map<String, dynamic> row)
    : form = row['form'] as Map<String, dynamic>?,
      changed = row['changedAt'] != null,
      examiners = <String>{
        if (row['primaryExaminer'] case final String name) name,
        ...(row['additionalExaminers'] as List).cast<String>(),
      }.join(', '),
      super(
        idEnc: 'exam:${row['waveID_Enc'] as String}',
        date: DateTime.parse('${row['date']}T00:00:00Z'),
        slot: LessonSlot(
          number: null,
          startTime: row['start'] as String,
          endTime: row['end'] as String,
        ),
        subjectName: row['subject'] as String?,
        roomName: (row['rooms'] as List)
            .map(
              (room) => [
                room['room'],
                room['building'],
              ].whereType<String>().join(', '),
            )
            .join(' · '),
        state: switch (row['status']) {
          'Cancelled' => TimetableSessionState.cancelled,
          'Published' => TimetableSessionState.scheduled,
          _ => throw const FormatException('Invalid exam status'),
        },
        dayOfWeek: null,
        weekNo: null,
        subjectIdEnc: '',
        lessonType: LessonType.unknown,
        roomIdEnc: null,
        topic: null,
        teachers: const [],
        groups: const [],
        publishStatus: null,
        cancelReason: null,
        note: null,
        hasAttendance: false,
      );

  factory ExamSession.fromJson(Map<String, dynamic> row) => ExamSession._(row);

  final Map<String, dynamic>? form;
  final bool changed;
  final String examiners;
  String? formName(String locale) {
    final key = switch (locale) {
      'kk' => 'nameKz',
      'en' => 'nameEn',
      _ => 'name',
    };
    final translated = form?[key] as String?;
    return translated?.trim().isNotEmpty == true
        ? translated
        : form?['name'] as String?;
  }
}
