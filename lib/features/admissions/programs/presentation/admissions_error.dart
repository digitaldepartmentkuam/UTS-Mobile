import '../../../../core/network/api_handler.dart';

String admissionsError(Object error, String language, String fallback) {
  final code = switch (error) {
    ApiTransportException e => e.details.code,
    ApiEnvelopeException e => e.details.code,
    _ => null,
  };
  final messages = switch (code) {
    'not_for_app' => [
      'Этот раздел пока недоступен мобильному приложению.',
      'Бұл бөлім мобильді қолданбада әзірге қолжетімсіз.',
      'This section is not yet available to the mobile app.',
    ],
    'active_year_not_configured' || 'reference_unavailable' => [
      'Каталог временно недоступен. Попробуйте позже.',
      'Каталог уақытша қолжетімсіз. Кейінірек қайталаңыз.',
      'The catalog is temporarily unavailable. Try again later.',
    ],
    'unknown_academic_year' => [
      'Выбранный учебный год не найден.',
      'Таңдалған оқу жылы табылмады.',
      'The selected academic year was not found.',
    ],
    'not_found' => [
      'Программа недоступна для выбранного года.',
      'Бағдарлама таңдалған жыл үшін қолжетімсіз.',
      'The program is unavailable for the selected year.',
    ],
    'rate_limited' => [
      'Слишком много запросов. Повторите позже.',
      'Сұраулар тым көп. Кейінірек қайталаңыз.',
      'Too many requests. Try again later.',
    ],
    _ => null,
  };
  return messages == null ? fallback : messages[switch (language) {
    'kk' => 1, 'en' => 2, _ => 0,
  }];
}
