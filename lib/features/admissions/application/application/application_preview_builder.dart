import 'package:flutter_application_1/features/admissions/application/domain/application_preview_data.dart';

/// UI-independent representation of the Russian application document.
class ApplicationPreviewDocument {
  const ApplicationPreviewDocument({
    required this.recipientLines,
    required this.applicantLines,
    required this.title,
    required this.bodyParagraphs,
    required this.detailLines,
    required this.formattedDate,
    required this.signatureLabel,
    required this.plainText,
    required this.requiresContinuation,
  });

  final List<String> recipientLines;
  final List<String> applicantLines;
  final String title;
  final List<String> bodyParagraphs;
  final List<String> detailLines;
  final String formattedDate;
  final String signatureLabel;
  final String plainText;
  final bool requiresContinuation;
}

class ApplicationPreviewBuilder {
  const ApplicationPreviewBuilder._();

  static ApplicationPreviewDocument buildDocument(ApplicationPreviewData data) {
    final formattedDate = formatDate(data.applicationDate);
    final recipientLines = <String>[
      'Ректору ${data.university}',
      data.rectorFullName,
    ];
    final applicantLines = <String>[
      'от ${data.fullName}',
      'Адрес: ${data.address}',
      'Телефон: ${data.phone}',
      if (data.email.trim().isNotEmpty) 'Email: ${data.email}',
    ];
    final bodyParagraphs = <String>[
      'Прошу рассмотреть мои документы для предварительной проверки при поступлении в ${data.university}.',
    ];
    final detailLines = <String>[
      'Уровень образования: ${data.educationLevel}.',
      'Образовательная программа: ${data.programCode} — ${data.programName}.',
      'Форма обучения: ${data.studyMode}.',
      'Основание обучения: ${data.fundingType}.',
    ];
    final sections = <String>[
      ...recipientLines,
      '',
      ...applicantLines,
      '',
      'ЗАЯВЛЕНИЕ',
      '',
      ...bodyParagraphs,
      '',
      ...detailLines,
      '',
      'Дата: $formattedDate',
      'Подпись: __________________',
    ];
    final values = <String>[
      data.university,
      data.rectorFullName,
      data.fullName,
      data.address,
      data.phone,
      data.email,
      data.programName,
      data.programCode,
    ];

    return ApplicationPreviewDocument(
      recipientLines: List.unmodifiable(recipientLines),
      applicantLines: List.unmodifiable(applicantLines),
      title: 'ЗАЯВЛЕНИЕ',
      bodyParagraphs: List.unmodifiable(bodyParagraphs),
      detailLines: List.unmodifiable(detailLines),
      formattedDate: formattedDate,
      signatureLabel: 'Подпись: __________________',
      plainText: sections.join('\n'),
      requiresContinuation:
          values.any((value) => value.length > 90) ||
          values.fold<int>(0, (sum, value) => sum + value.length) > 520,
    );
  }

  static String build(ApplicationPreviewData data) =>
      buildDocument(data).plainText;

  static String formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.'
      '${date.month.toString().padLeft(2, '0')}.'
      '${date.year}';
}
