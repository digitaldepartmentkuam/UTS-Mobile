import 'package:flutter_application_1/features/admissions/calendar/domain/admission_calendar_repository.dart';
import 'package:flutter_application_1/features/admissions/calendar/domain/admission_event.dart';

class MockAdmissionCalendarRepository implements AdmissionCalendarRepository {
  MockAdmissionCalendarRepository({DateTime? now})
    : _now = now ?? DateTime.now();

  final DateTime _now;

  @override
  Future<List<AdmissionEvent>> getEvents({required String languageCode}) async {
    final month = DateTime(_now.year, _now.month);
    final nextMonth = DateTime(_now.year, _now.month + 1);
    final laterMonth = DateTime(_now.year, _now.month + 2);
    final text = _localizedText[languageCode] ?? _localizedText['ru']!;

    return [
      AdmissionEvent(
        id: 'documents',
        title: text[0],
        description: text[1],
        startDate: DateTime(month.year, month.month, 8),
        endDate: DateTime(month.year, month.month, 18),
        type: AdmissionEventType.documentSubmission,
        location: text[2],
      ),
      AdmissionEvent(
        id: 'consultation',
        title: text[3],
        description: text[4],
        startDate: DateTime(month.year, month.month, 21),
        endDate: DateTime(month.year, month.month, 21),
        type: AdmissionEventType.consultation,
        location: text[5],
      ),
      AdmissionEvent(
        id: 'exam',
        title: text[6],
        description: text[7],
        startDate: DateTime(nextMonth.year, nextMonth.month, 5),
        endDate: DateTime(nextMonth.year, nextMonth.month, 7),
        type: AdmissionEventType.entranceExam,
        location: text[5],
      ),
      AdmissionEvent(
        id: 'results',
        title: text[8],
        description: text[9],
        startDate: DateTime(laterMonth.year, laterMonth.month, 12),
        endDate: DateTime(laterMonth.year, laterMonth.month, 12),
        type: AdmissionEventType.resultsPublication,
      ),
    ];
  }
}

const _localizedText = <String, List<String>>{
  'ru': [
    'Демонстрационный приём документов',
    'Тестовый период подачи документов для демонстрации календаря.',
    'Приёмная комиссия',
    'Демонстрационная консультация',
    'Знакомство с форматом вступительных испытаний.',
    'Главный корпус',
    'Демонстрационные вступительные испытания',
    'Тестовое многодневное событие. Даты не являются официальными.',
    'Демонстрационная публикация результатов',
    'Пример события публикации результатов.',
  ],
  'kk': [
    'Құжаттарды қабылдаудың демонстрациялық кезеңі',
    'Күнтізбені көрсетуге арналған құжат тапсырудың сынақ кезеңі.',
    'Қабылдау комиссиясы',
    'Демонстрациялық кеңес',
    'Қабылдау емтихандарының форматымен танысу.',
    'Бас ғимарат',
    'Демонстрациялық қабылдау емтихандары',
    'Сынақ көпкүндік іс-шара. Күндер ресми емес.',
    'Нәтижелерді демонстрациялық жариялау',
    'Нәтижелерді жариялау оқиғасының үлгісі.',
  ],
  'en': [
    'Demo document submission',
    'A test submission period used to demonstrate the calendar.',
    'Admissions office',
    'Demo consultation',
    'An introduction to the entrance assessment format.',
    'Main building',
    'Demo entrance assessments',
    'A test multi-day event. These dates are not official.',
    'Demo results publication',
    'An example results publication event.',
  ],
};
